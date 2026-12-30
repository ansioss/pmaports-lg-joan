// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import QtQuick.Effects

import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mobileshell as MobileShell
import org.kde.plasma.private.mobileshell.dpmsplugin as DPMS
import org.kde.plasma.private.mpris as Mpris

Item {
    id: root
    property bool screenOn: true
    Mpris.Mpris2Model { id: mprisModel }
    visible: cardRepeater.count > 0
    implicitHeight: visible ? Kirigami.Units.gridUnit * 7.6 : 0

    // Pause all 60 fps QML/Canvas animations and 1 Hz D-Bus polling when the
    // OLED panel is turned off via DPMS so screen-off Hi-Fi playback uses 0% GPU.
    DPMS.DPMSUtil {
        onDpmsTurnedOff: root.screenOn = false
        onDpmsTurnedOn: root.screenOn = true
    }



    QQC2.SwipeView {
        id: swipeView
        anchors.fill: parent
        clip: true

        Repeater {
            id: cardRepeater
            model: mprisModel

            delegate: Item {
                id: card
                width: swipeView.width
                height: swipeView.height

                readonly property bool isPlaying: model.playbackStatus === Mpris.PlaybackStatus.Playing
                readonly property bool hasCover: albumImg.status === Image.Ready
                readonly property bool hasSeek: model.canSeek && model.length > 30000000
                readonly property real progress: (model.length > 0) ? Math.max(0, Math.min(1, model.position / model.length)) : 1.0
                property real wavePhase: 0

                NumberAnimation on wavePhase {
                    from: 0
                    to: Math.PI * 2
                    duration: 1350
                    loops: Animation.Infinite
                    running: root.screenOn && card.visible && card.isPlaying
                }

                onWavePhaseChanged: if (root.screenOn) waveCanvas.requestPaint()
                onProgressChanged: if (root.screenOn) waveCanvas.requestPaint()
                onIsPlayingChanged: if (root.screenOn) waveCanvas.requestPaint()

                Connections {
                    target: root
                    function onScreenOnChanged() {
                        if (root.screenOn && card.visible) {
                            mprisModel.currentIndex = model.index;
                            if (mprisModel.currentPlayer) mprisModel.currentPlayer.updatePosition();
                            waveCanvas.requestPaint();
                        }
                    }
                }

                Timer {
                    interval: 1000
                    repeat: true
                    running: root.screenOn && card.visible && card.isPlaying
                    onTriggered: {
                        mprisModel.currentIndex = model.index;
                        if (mprisModel.currentPlayer) mprisModel.currentPlayer.updatePosition();
                    }
                }

                function fmtTime(us: real): string {
                    if (!us || us <= 0) return "0:00";
                    let s = Math.floor(us / 1000000);
                    let m = Math.floor(s / 60);
                    s -= m * 60;
                    return m + ":" + s.toString().padStart(2, "0");
                }

                Rectangle {
                    id: cardBg
                    anchors.fill: parent
                    radius: Kirigami.Units.largeSpacing * 1.8
                    color: Qt.rgba(0.09, 0.10, 0.14, 0.86)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.18)
                    clip: true

                    // Blurred ambient album-cover backdrop when cover is available
                    Image {
                        id: bgArt
                        anchors.fill: parent
                        source: model.artUrl || ""
                        sourceSize: Qt.size(128, 128)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        visible: false
                    }

                    MultiEffect {
                        anchors.fill: bgArt
                        source: bgArt
                        visible: card.hasCover
                        blurEnabled: true
                        blur: 1.0
                        blurMax: 28
                        saturation: 0.35
                        brightness: -0.28
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: cardBg.radius
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(0.05, 0.06, 0.09, card.hasCover ? 0.38 : 0.0) }
                            GradientStop { position: 1.0; color: Qt.rgba(0.04, 0.05, 0.08, card.hasCover ? 0.68 : 0.25) }
                        }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.largeSpacing * 1.3
                        spacing: Kirigami.Units.smallSpacing * 1.5

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.largeSpacing

                            // Album cover (or spinning vinyl Hi-Fi badge for coverless streams)
                            Rectangle {
                                id: artFrame
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 3.4
                                Layout.preferredHeight: Kirigami.Units.gridUnit * 3.4
                                radius: card.hasCover ? Kirigami.Units.largeSpacing * 1.1 : width / 2
                                color: Qt.rgba(1, 1, 1, 0.12)
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.22)
                                clip: true

                                Image {
                                    id: albumImg
                                    anchors.fill: parent
                                    source: model.artUrl || ""
                                    sourceSize: Qt.size(192, 192)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    visible: status === Image.Ready
                                }

                                Item {
                                    id: vinylDisc
                                    anchors.fill: parent
                                    visible: !card.hasCover

                                    RotationAnimator on rotation {
                                        from: 0; to: 360; duration: 7000
                                        loops: Animation.Infinite
                                        running: root.screenOn && vinylDisc.visible && card.isPlaying
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: parent.width * 0.72
                                        height: width
                                        radius: width / 2
                                        color: "transparent"
                                        border.width: 1.5
                                        border.color: Qt.rgba(0.45, 0.82, 1.0, 0.45)
                                    }

                                    Kirigami.Icon {
                                        anchors.centerIn: parent
                                        width: Kirigami.Units.iconSizes.medium
                                        height: Kirigami.Units.iconSizes.medium
                                        source: "audio-headphones"
                                        color: "white"
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    // Live 3-bar animated equalizer indicator
                                    Row {
                                        spacing: 2
                                        Layout.alignment: Qt.AlignVCenter
                                        Repeater {
                                            model: 3
                                            Rectangle {
                                                width: 3
                                                radius: 1.5
                                                color: "#6ee7ff"
                                                anchors.bottom: parent.bottom
                                                height: (root.screenOn && card.isPlaying)
                                                    ? (5 + 8 * Math.abs(Math.sin(card.wavePhase + index * 1.15)))
                                                    : 4
                                            }
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                        text: (model.identity || "Hi-Fi Player") + " · Quad-DAC"
                                        color: "#9be8ff"
                                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.75
                                        font.bold: true
                                    }
                                }

                                MobileShell.MarqueeLabel {
                                    Layout.fillWidth: true
                                    inputText: model.track || i18n("Audio Stream")
                                    textFormat: Text.PlainText
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.05
                                }

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    visible: (model.artist || "").length > 0
                                    text: model.artist || ""
                                    color: Qt.rgba(1, 1, 1, 0.82)
                                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.85
                                }
                            }

                            // Android Material-You morphing Squircle/Pill Play-Pause button
                            Rectangle {
                                id: playPill
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 2.9
                                Layout.preferredHeight: Kirigami.Units.gridUnit * 2.9
                                radius: card.isPlaying ? Kirigami.Units.largeSpacing * 1.1 : width / 2
                                color: playTap.pressed ? "#52c7eb" : "#7ce2ff"
                                scale: playTap.pressed ? 0.92 : 1.0

                                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                Kirigami.Icon {
                                    anchors.centerIn: parent
                                    width: Kirigami.Units.iconSizes.smallMedium
                                    height: Kirigami.Units.iconSizes.smallMedium
                                    source: card.isPlaying ? "media-playback-pause" : "media-playback-start"
                                    color: "#08131a"
                                }

                                MouseArea {
                                    id: playTap
                                    anchors.fill: parent
                                    onClicked: {
                                        mprisModel.currentIndex = model.index;
                                        if (mprisModel.currentPlayer) mprisModel.currentPlayer.PlayPause();
                                    }
                                }
                            }
                        }

                        // Bottom row: Prev + Android-14 Squiggly Wave Progress/Scrubber + Next
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing * 1.5

                            QQC2.ToolButton {
                                enabled: model.canGoPrevious
                                opacity: enabled ? 0.95 : 0.32
                                icon.name: "media-skip-backward"
                                icon.width: Kirigami.Units.iconSizes.smallMedium
                                icon.height: Kirigami.Units.iconSizes.smallMedium
                                onClicked: {
                                    mprisModel.currentIndex = model.index;
                                    if (mprisModel.currentPlayer) mprisModel.currentPlayer.Previous();
                                }
                            }

                            Text {
                                text: card.fmtTime(model.position)
                                color: Qt.rgba(1, 1, 1, 0.82)
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.75
                            }

                            Item {
                                id: waveArea
                                Layout.fillWidth: true
                                Layout.preferredHeight: 22

                                Canvas {
                                    id: waveCanvas
                                    anchors.fill: parent
                                    onPaint: {
                                        const ctx = getContext("2d");
                                        ctx.clearRect(0, 0, width, height);
                                        const midY = height / 2;
                                        const progX = Math.max(6, Math.min(width - 6, width * card.progress));
                                        const amp = card.isPlaying ? 3.6 : 0.0;

                                        // Unplayed track line
                                        ctx.beginPath();
                                        ctx.lineWidth = 2.4;
                                        ctx.lineCap = "round";
                                        ctx.strokeStyle = "rgba(255, 255, 255, 0.25)";
                                        ctx.moveTo(progX, midY);
                                        ctx.lineTo(width - 4, midY);
                                        ctx.stroke();

                                        // Played Android-14 squiggly sine wave
                                        ctx.beginPath();
                                        ctx.lineWidth = 2.8;
                                        ctx.lineCap = "round";
                                        ctx.strokeStyle = "#7ce2ff";
                                        for (let x = 4; x <= progX; x += 2) {
                                            const y = midY + amp * Math.sin((x * 0.22) - card.wavePhase);
                                            if (x === 4) ctx.moveTo(x, y);
                                            else ctx.lineTo(x, y);
                                        }
                                        ctx.stroke();

                                        // Scrubber thumb
                                        if (card.hasSeek) {
                                            ctx.beginPath();
                                            ctx.fillStyle = "#ffffff";
                                            ctx.arc(progX, midY, 5.2, 0, Math.PI * 2);
                                            ctx.fill();
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: card.hasSeek
                                    onClicked: (mouse) => {
                                        const ratio = Math.max(0, Math.min(1, mouse.x / Math.max(1, width)));
                                        model.position = Math.round(ratio * model.length);
                                    }
                                }
                            }

                            Text {
                                text: card.hasSeek ? card.fmtTime(model.length) : "LIVE"
                                color: card.hasSeek ? Qt.rgba(1, 1, 1, 0.82) : "#7ce2ff"
                                font.bold: !card.hasSeek
                                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 0.75
                            }

                            QQC2.ToolButton {
                                enabled: model.canGoNext
                                opacity: enabled ? 0.95 : 0.32
                                icon.name: "media-skip-forward"
                                icon.width: Kirigami.Units.iconSizes.smallMedium
                                icon.height: Kirigami.Units.iconSizes.smallMedium
                                onClicked: {
                                    mprisModel.currentIndex = model.index;
                                    if (mprisModel.currentPlayer) mprisModel.currentPlayer.Next();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
