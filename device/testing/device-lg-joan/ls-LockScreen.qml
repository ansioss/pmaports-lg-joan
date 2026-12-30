// SPDX-FileCopyrightText: 2019 Nicolas Fella <nicolas.fella@gmx.de>
// SPDX-FileCopyrightText: 2021-2024 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: GPL-2.0-or-later

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.notificationmanager as Notifications
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.plasma.private.mobileshell.state as MobileShellState
import org.kde.plasma.private.mobileshell.dpmsplugin as DPMS
import org.kde.plasma.private.volume as PlasmaVolume
import org.kde.plasma.private.sessions 2.0 as Sessions
import org.kde.plasma.components 3.0 as PC3
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings

import org.kde.kirigami as Kirigami

/**
 * Lockscreen component that is loaded after the device is locked.
 *
 * Special attention must be paid to ensuring the GUI loads as fast as possible.
 */
Item {
    id: root

    readonly property var lockScreenState: LockScreenState {}
    readonly property var notifModel: Notifications.WatchedNotificationsModel {}

    // Only show widescreen mode for short height devices (ex. phone landscape)
    readonly property bool isWidescreen: root.height < Kirigami.Units.gridUnit * 25 && (root.height < root.width * 0.75)
    property bool notificationsShown: false

    property var passwordBar: flickable.passwordBar

    Component.onCompleted: {
        forceActiveFocus();
    }

    // Listen for printable keyboard events, ignoring hardware volume/power keys
    Keys.onPressed: (event) => {
        if (lockPowerMenu.shown ||
            event.key === Qt.Key_F24 ||
            event.key === Qt.Key_Escape ||
            event.key === Qt.Key_VolumeUp ||
            event.key === Qt.Key_VolumeDown ||
            event.key === Qt.Key_VolumeMute ||
            event.key === Qt.Key_PowerOff ||
            event.key === Qt.Key_PowerDown ||
            event.key === Qt.Key_Sleep ||
            !event.text || event.text.length === 0) {
            return;
        }
        root.lockScreenState.isKeyboardMode = true;
        flickable.goToOpenPosition();
        passwordBar.textField.forceActiveFocus();

        passwordBar.keyPress(event.text);
    }

    Connections {
        target: MobileShellState.ShellDBusClient

        function onOpenLockScreenKeypadRequested() {
            flickable.goToOpenPosition();
        }
    }

    // Wallpaper blur
    Loader {
        id: wallpaperLoader
        anchors.fill: parent
        active: false
        asynchronous: true

        // This take a while to load, don't pause initial lockscreen loading for it
        Timer {
            running: !root.lockScreenState.canBeUnlocked && flickable.openFactor > 0.05
            interval: 16
            repeat: false
            onTriggered: wallpaperLoader.active = true
        }

        sourceComponent: WallpaperBlur {
            source: wallpaper
            opacity: flickable.openFactor
        }
    }

    Connections {
        target: root.lockScreenState

        // Ensure keypad is opened when password is updated (ex. keyboard)
        function onPasswordChanged() {
            if (root.lockScreenState.password !== "") {
                flickable.goToOpenPosition();
            }
        }
    }

    // when screen turns off, reset state
    DPMS.DPMSUtil {
        id: dpms

        onDpmsTurnedOff: (screen) => {
            if (screen.name === Screen.name) {
                flickable.goToClosePosition();
                lockScreenState.resetPassword();
            }
        }
    }

    // Container for lockscreen contents
    Item {
        id: lockscreenContainer
        anchors.fill: parent

        FlickContainer {
            id: flickable
            anchors.fill: parent
            property var passwordBar: keypadLoader.item ? keypadLoader.item.passwordBar : dummyPasswordBar

            // Speed up animation when passwordless
            animationDuration: root.lockScreenState.canBeUnlocked ? 135 : 210

            // Distance to swipe to fully open keypad
            keypadHeight: root.lockScreenState.canBeUnlocked ? Kirigami.Units.gridUnit * 11 : Kirigami.Units.gridUnit * 20

            Component.onCompleted: {
                // Go to closed position when loaded
                flickable.position = 0;
                flickable.goToClosePosition();
            }

            // Unlock lockscreen if it's already unlocked and keypad is opened
            onOpened: {
                if (root.lockScreenState.canBeUnlocked) {
                    Qt.quit();
                }
            }

            // Unlock lockscreen if it's already unlocked and keypad is open
            Connections {
                target: root.lockScreenState
                function onCanBeUnlockedChanged() {
                    if (root.lockScreenState.canBeUnlocked && flickable.openFactor > 0.8) {
                        Qt.quit();
                    }
                }
            }

            // Clear entered password after closing keypad
            onOpenFactorChanged: {
                if (flickable.openFactor < 0.1 && !flickable.movingUp) {
                    root.passwordBar.clear();
                }
            }

            // scroll up icon
            BottomIconIndicator {
                id: scrollUpIconLoader
                lockScreenState: root.lockScreenState
                opacity: Math.max(0, 1 - flickable.openFactor * 2)

                anchors.bottom: parent.bottom
                anchors.bottomMargin: Kirigami.Units.gridUnit + flickable.position * 0.1
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Rectangle {
                id: keypadScrim
                anchors.fill: parent
                visible: opacity > 0
                opacity: flickable.openFactor
                color: Qt.rgba(0, 0, 0, 0.5)
            }

            MouseArea {
                // Disable "double tap to lock" to avoid accidental locking
                // when the keypad is open, and the user is typing their password.
                enabled: flickable.openFactor < 0.1
                anchors.fill: parent

                onDoubleClicked: (mouse) => {
                    if (ShellSettings.KWinSettings.doubleTapWakeup) {
                        deviceLock.triggerLock();
                    }
                }

                MobileShell.DeviceLock {
                    id: deviceLock
                }
            }

            QtObject {
                id: dummyPasswordBar
                function clear() {}
                function keyPress(t) {}
                property QtObject textField: QtObject {
                    function forceActiveFocus() {}
                }
            }

            Timer {
                id: deferredKeypadTimer
                interval: 80
                running: true
                repeat: false
            }

            Loader {
                id: keypadLoader
                anchors.fill: parent
                asynchronous: true
                active: !root.lockScreenState.canBeUnlocked && (flickable.openFactor > 0.02 || root.lockScreenState.isKeyboardMode)
                visible: active && status === Loader.Ready
                opacity: (flickable.openFactor - 0.5) * 2
                transform: Translate { y: (flickable.keypadHeight - flickable.position) * 0.1 }

                sourceComponent: Keypad {
                    openProgress: flickable.openFactor
                    lockScreenState: root.lockScreenState
                }
            }
        }

        LockScreenContent {
            id: lockScreenContent

            isVertical: !root.isWidescreen
            opacity: Math.max(0, 1 - flickable.openFactor * 2)
            transform: [
                Scale {
                    origin.x: lockScreenContent.width / 2
                    origin.y: lockScreenContent.height / 2
                    yScale: 1 - (flickable.openFactor * 2) * 0.1
                    xScale: 1 - (flickable.openFactor * 2) * 0.1
                }
            ]

            lockScreenState: root.lockScreenState
            notificationsModel: root.notifModel
            onNotificationsShownChanged: root.notificationsShown = notificationsShown
            onPasswordRequested: flickable.goToOpenPosition()

            scrollLock: flickable.openFactor > 0.2
            z: scrollLock ? -1 : 0

            anchors.fill: parent
        }

        // Native LockScreen Volume OSD Pill (plasmashell LayerOverlay is hidden by KWin while locked)
        Rectangle {
            id: lockVolumeOsd
            readonly property var sink: PlasmaVolume.PreferredDevice.sink
            readonly property int maxPct: MobileShell.AudioInfo.maxVolumePercent > 0 ? MobileShell.AudioInfo.maxVolumePercent : 100
            readonly property int normalVol: PlasmaVolume.PulseAudio.NormalVolume > 0 ? PlasmaVolume.PulseAudio.NormalVolume : 65536
            readonly property int maxVol: Math.round(normalVol * maxPct / 100)
            readonly property int volPct: sink ? Math.round(sink.volume / normalVol * 100) : 0
            readonly property bool isMuted: !sink || sink.muted || volPct === 0
            property bool shown: false
            property bool ready: false

            function triggerOsd() {
                if (!ready) {
                    return;
                }
                shown = true;
                if (!lockVolSlider.pressed) {
                    lockVolHideTimer.restart();
                }
            }

            z: 50
            width: Math.min(Kirigami.Units.gridUnit * 17, parent.width - Kirigami.Units.gridUnit * 2)
            height: Kirigami.Units.gridUnit * 2.8
            radius: height / 2
            anchors.horizontalCenter: parent.horizontalCenter
            y: shown ? (Kirigami.Units.gridUnit * 1.4) : -(height + Kirigami.Units.gridUnit)
            opacity: shown ? 1.0 : 0.0
            visible: opacity > 0.01
            color: Qt.rgba(0.11, 0.12, 0.15, 0.94)
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.16)

            Behavior on y {
                NumberAnimation { duration: 190; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
            }

            Timer {
                interval: 220
                running: true
                repeat: false
                onTriggered: lockVolumeOsd.ready = true
            }

            Timer {
                id: lockVolHideTimer
                interval: 2000
                repeat: false
                onTriggered: lockVolumeOsd.shown = false
            }

            Connections {
                target: MobileShellState.VolumeOSDListener
                ignoreUnknownSignals: true
                function onShowOSD() {
                    lockVolumeOsd.triggerOsd();
                }
            }

            Connections {
                target: lockVolumeOsd.sink
                ignoreUnknownSignals: true
                function onVolumeChanged() {
                    lockVolumeOsd.triggerOsd();
                }
                function onMutedChanged() {
                    lockVolumeOsd.triggerOsd();
                }
            }

            Connections {
                target: dpms
                function onDpmsTurnedOff(screen) {
                    if (screen.name === Screen.name) {
                        lockVolHideTimer.stop();
                        lockVolumeOsd.shown = false;
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Kirigami.Units.smallSpacing * 2.5
                anchors.rightMargin: Kirigami.Units.smallSpacing * 3
                spacing: Kirigami.Units.smallSpacing * 1.5

                PC3.ToolButton {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                    Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    display: AbstractButton.IconOnly
                    icon.name: lockVolumeOsd.isMuted ? "audio-volume-muted" : MobileShell.AudioInfo.icon
                    icon.color: "white"
                    onClicked: {
                        if (lockVolumeOsd.sink) {
                            lockVolumeOsd.sink.muted = !lockVolumeOsd.sink.muted;
                            lockVolHideTimer.restart();
                        }
                    }
                }

                PC3.Slider {
                    id: lockVolSlider
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    from: PlasmaVolume.PulseAudio.MinimalVolume
                    to: lockVolumeOsd.maxVol
                    value: lockVolumeOsd.sink ? lockVolumeOsd.sink.volume : 0
                    onMoved: {
                        if (lockVolumeOsd.sink) {
                            lockVolumeOsd.sink.volume = Math.round(value);
                            lockVolumeOsd.sink.muted = (value <= 0);
                        }
                    }
                    onPressedChanged: {
                        if (pressed) {
                            lockVolHideTimer.stop();
                        } else {
                            value = Qt.binding(() => lockVolumeOsd.sink ? lockVolumeOsd.sink.volume : 0);
                            lockVolHideTimer.restart();
                        }
                    }
                }

                PC3.Label {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 2.3
                    horizontalAlignment: Text.AlignRight
                    text: lockVolumeOsd.isMuted ? "0%" : (lockVolumeOsd.volPct + "%")
                    color: "white"
                    font.bold: true
                    font.pixelSize: Kirigami.Theme.smallFont.pixelSize * 1.05
                }
            }
        }

        // Native LockScreen Power Menu (ksmserver-logout-greeter LayerOverlay is hidden while locked)
        Sessions.SessionManagement {
            id: lockSessionMgmt
        }

        Shortcut {
            sequence: "F24"
            context: Qt.ApplicationShortcut
            onActivated: lockPowerMenu.shown = !lockPowerMenu.shown
        }

        Shortcut {
            sequence: "Escape"
            context: Qt.ApplicationShortcut
            enabled: lockPowerMenu.shown
            onActivated: lockPowerMenu.shown = false
        }

        Rectangle {
            id: lockPowerMenu
            property bool shown: false

            z: 90
            anchors.fill: parent
            color: Qt.rgba(0.04, 0.05, 0.07, 0.88)
            opacity: shown ? 1.0 : 0.0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }

            Connections {
                target: dpms
                function onDpmsTurnedOff(screen) {
                    if (screen.name === Screen.name) {
                        lockPowerMenu.shown = false;
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: lockPowerMenu.shown
                onClicked: lockPowerMenu.shown = false
            }

            Rectangle {
                width: Math.min(Kirigami.Units.gridUnit * 16.5, parent.width - Kirigami.Units.gridUnit * 2.5)
                height: powerCol.implicitHeight + Kirigami.Units.gridUnit * 2.2
                anchors.centerIn: parent
                radius: Kirigami.Units.gridUnit * 1.1
                color: Qt.rgba(0.12, 0.13, 0.17, 0.97)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.14)

                MouseArea {
                    anchors.fill: parent
                }

                ColumnLayout {
                    id: powerCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Kirigami.Units.gridUnit * 1.1
                    anchors.rightMargin: Kirigami.Units.gridUnit * 1.1
                    spacing: Kirigami.Units.smallSpacing * 2

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 3.1
                        radius: Kirigami.Units.gridUnit * 0.75
                        color: rebootTap.pressed ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.09)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Kirigami.Units.gridUnit * 0.9
                            anchors.rightMargin: Kirigami.Units.gridUnit * 0.9
                            spacing: Kirigami.Units.gridUnit * 0.8

                            Kirigami.Icon {
                                source: "system-reboot"
                                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                color: "white"
                                isMask: true
                            }
                            PC3.Label {
                                Layout.fillWidth: true
                                text: "Neu starten"
                                color: "white"
                                font.bold: true
                                font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.08
                            }
                        }

                        MouseArea {
                            id: rebootTap
                            anchors.fill: parent
                            onClicked: {
                                lockPowerMenu.shown = false;
                                lockSessionMgmt.requestReboot(Sessions.SessionManagement.ConfirmationMode.Skip);
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 3.1
                        radius: Kirigami.Units.gridUnit * 0.75
                        color: poweroffTap.pressed ? Qt.rgba(0.88, 0.24, 0.24, 0.42) : Qt.rgba(0.88, 0.24, 0.24, 0.22)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Kirigami.Units.gridUnit * 0.9
                            anchors.rightMargin: Kirigami.Units.gridUnit * 0.9
                            spacing: Kirigami.Units.gridUnit * 0.8

                            Kirigami.Icon {
                                source: "system-shutdown"
                                Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                                Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                                color: "#ff8a8a"
                                isMask: true
                            }
                            PC3.Label {
                                Layout.fillWidth: true
                                text: "Ausschalten"
                                color: "#ffd6d6"
                                font.bold: true
                                font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.08
                            }
                        }

                        MouseArea {
                            id: poweroffTap
                            anchors.fill: parent
                            onClicked: {
                                lockPowerMenu.shown = false;
                                lockSessionMgmt.requestShutdown(Sessions.SessionManagement.ConfirmationMode.Skip);
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 2.7
                        radius: Kirigami.Units.gridUnit * 0.75
                        color: cancelTap.pressed ? Qt.rgba(1, 1, 1, 0.14) : "transparent"

                        PC3.Label {
                            anchors.centerIn: parent
                            text: "Abbrechen"
                            color: Qt.rgba(1, 1, 1, 0.78)
                            font.pixelSize: Kirigami.Theme.defaultFont.pixelSize
                        }

                        MouseArea {
                            id: cancelTap
                            anchors.fill: parent
                            onClicked: lockPowerMenu.shown = false
                        }
                    }
                }
            }
        }
    }
}
