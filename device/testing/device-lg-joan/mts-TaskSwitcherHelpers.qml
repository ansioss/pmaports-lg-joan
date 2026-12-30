// SPDX-FileCopyrightText: 2021 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2024-2025 Luis Büchi <luis.buechi@kdemail.net>
// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: GPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick 2.15

import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mobileshell.shellsettingsplugin as ShellSettings
import org.kde.plasma.private.mobileshell.taskswitcherplugin as TaskSwitcherPlugin

import org.kde.kwin 3.0 as KWinComponents

/**
 * State & physics helper object for the mobile task switcher.
 */
QtObject {
    id: root

    required property var taskSwitcher
    property var state: taskSwitcher.state
    required property var taskList

    readonly property real peekOffsetValue: 1.85
    readonly property real homeOffsetValue: 2.6
    readonly property real taskOffsetValue: 1.5

    property int lastClosedTask: -1
    property int currentDisplayTask: state.currentTaskIndex
    property QtObject pendingActivateWindow: null

    readonly property real scaleResistance: 0.45

    readonly property bool gestureMovingRight: state.xVelocity > 0
    readonly property bool gestureMovingUp: state.yVelocity < 0

    readonly property bool currentlyBeingOpened: state.gestureInProgress || openAnim.running
    readonly property bool currentlyBeingClosed: closeAnim.running || openAppAnim.running || inLastFrame

    property bool inLastFrame: false

    readonly property real openedYPosition: Math.round((taskSwitcher.height - taskHeight) / 2)
    readonly property real scrubModeOverrun: {
        return Math.max(0, scrubModeBottomMargin + Kirigami.Units.iconSizes.huge + Kirigami.Units.smallSpacing - openedYPosition);
    }

    readonly property real scrubModeBottomMargin: {
        return Math.round(openedYPosition * 5 / 8);
    }

    readonly property real undoYThreshold: openedYPosition * 0.42
    readonly property real heightThreshold: windowHeight * 0.52

    readonly property bool taskDrawerOpened: state.status == TaskSwitcherPlugin.MobileTaskSwitcherState.Active
    readonly property bool notHomeScreenState: state.wasInActiveTask || taskDrawerOpened

    property bool fromButton: false
    property bool taskSwitchCanLaunch: false
    property bool hasVibrated: false

    enum GestureStates {
        Undecided,
        HorizontalSwipe,
        TaskSwitcher,
        Home
    }
    property int gestureState: TaskSwitcherHelpers.GestureStates.Undecided
    property bool reachedHeightThreshold: false

    property int xAnimDuration: 220
    property int xAnimEasingType: Easing.OutCubic

    readonly property real windowHeight: taskSwitcher.height - taskSwitcher.topMargin - taskSwitcher.bottomMargin
    readonly property real windowWidth: taskSwitcher.width - taskSwitcher.leftMargin - taskSwitcher.rightMargin

    readonly property real previewHeight: windowHeight * scalingFactor
    readonly property real previewWidth: windowWidth * scalingFactor
    readonly property real previewAspectRatio: previewWidth / previewHeight
    readonly property real taskHeight: previewHeight + taskHeaderHeight
    readonly property real taskWidth: previewWidth

    readonly property real taskSpacing: Kirigami.Units.gridUnit
    readonly property real taskHeaderHeight: Kirigami.Units.gridUnit * 2 + Kirigami.Units.smallSpacing * 2

    readonly property real trackFingerYOffset: {
        if (isScaleClamped) {
            let directTrackingOffset = openedYPosition * 0.2
            if (root.state.yPosition < openedYPosition + directTrackingOffset) {
                return root.state.yPosition - openedYPosition;
            } else {
                let overDragProgress = (root.state.yPosition - directTrackingOffset - openedYPosition) / openedYPosition;
                return (1 - Math.pow(2.3, -overDragProgress)) * openedYPosition + directTrackingOffset;
            }
        } else {
            return 0;
        }
    }

    readonly property real scalingFactor: {
        let candidateFactor = 0.6;
        let candidateTaskHeight = windowHeight * candidateFactor + taskHeaderHeight;
        let candidateTaskWidth = windowWidth * candidateFactor;

        let candidateHeight = (candidateTaskWidth / windowWidth) * windowHeight;
        if (candidateHeight > windowHeight) {
            return candidateTaskHeight / windowHeight;
        } else {
            return candidateTaskWidth / windowWidth;
        }
    }

    property real closingFactor: 1
    property real closingScalingFactor: 1

    // Continuous smooth rubber-band shrink curve without a derivative kink at openedYPosition
    readonly property real currentScale: {
        let maxScale = 1 / scalingFactor;
        if (closingScalingFactor < 1 && (root.state.wasInActiveTask || root.taskDrawerOpened)) {
            return closingScalingFactor;
        }
        let progress = Math.max(0, Math.min(root.state.yPosition, openedYPosition)) / Math.max(1, openedYPosition);
        let easedProgress = 1 - Math.pow(1 - progress, 1.28);
        let overDrag = (trackFingerYOffset * scaleResistance) / Math.max(1, openedYPosition);
        let subtract = (maxScale - 1) * (easedProgress + overDrag * 0.65);
        return Math.max(0.42, Math.min(maxScale, maxScale - subtract));
    }
    readonly property bool isScaleClamped: root.state.yPosition > openedYPosition

    readonly property real taskScrubDistance: windowWidth / (2 * 6)
    property bool isInTaskScrubMode: false

    signal cancelAnimations()
    onCancelAnimations: {
        pendingActivateWindow = null;
        openAppAnim.stop();
        closeAnim.stop();
        closeScaleAnim.stop();
        closeFactorAnim.stop();
        xAnim.stop();
    }

    function getTaskIndexFromWindow(window: KWinComponents.Window): int {
        for (let i = 0; i < taskSwitcher.tasksModel.rowCount(); i++) {
            const modelWindow = taskSwitcher.tasksModel.data(taskSwitcher.tasksModel.index(i, 0), Qt.DisplayRole);
            if (modelWindow == window) {
                return i;
            }
        }
        return 0;
    }

    function getTaskIndexFromXPosition(): int {
        let candidateIndex = Math.round(-root.state.xPosition / (taskSpacing + taskWidth));
        return Math.max(0, Math.min(taskSwitcher.tasksCount - 1, candidateIndex));
    }

    function updateTaskIndex(): void {
        if (!(state.gestureInProgress || root.closeAnim.running || root.openAppAnim.running) || root.isInTaskScrubMode) {
            root.state.currentTaskIndex = getTaskIndexFromXPosition();
        }
    }

    function open(): void {
        root.gestureState = TaskSwitcherHelpers.GestureStates.TaskSwitcher;
        const remY = Math.abs(openedYPosition - root.state.yPosition);
        const vy = Math.max(0.45, Math.abs(root.state.yVelocity));
        openAnim.duration = Math.round(Math.max(150, Math.min(255, (2.1 * remY) / vy)));
        openAnim.restart();

        taskList.setTaskOffsetValue(0, false, Easing.OutCubic);
    }

    function close(): void {
        taskList.setTaskOffsetValue(homeOffsetValue + 0.25, false, Easing.OutCubic);

        root.gestureState = TaskSwitcherHelpers.GestureStates.Undecided;
        cancelAnimations();
        const vy = Math.max(0.6, Math.abs(root.state.yVelocity));
        const dur = Math.round(Math.max(155, Math.min(235, 220 / Math.min(2.2, 0.75 + vy * 0.5))));
        closingScalingFactor = currentScale;
        closeAnim.duration = dur;
        closeAnim.to = Math.max(root.state.yPosition, openedYPosition) + windowHeight * 0.18;
        closeScaleAnim.duration = dur;
        closeFactorAnim.duration = dur;
        closeAnim.restart();
        closeScaleAnim.restart();
        closeFactorAnim.restart();
    }

    function openApp(index: int, duration = 200, horizontalEasing = Easing.OutCubic): void {
        openAnim.stop();
        cancelAnimations();

        const taskItem = taskList.getTaskAt(index);
        pendingActivateWindow = taskItem ? taskItem.window : null;

        animateGoToTaskIndex(index, duration, horizontalEasing);
        const remY = Math.max(24, root.state.yPosition);
        const vy = Math.max(0.5, Math.abs(root.state.yVelocity));
        openAppAnim.duration = Math.round(Math.max(150, Math.min(235, (2.0 * remY) / Math.max(0.95, vy + 0.65))));
        openAppAnim.restart();
    }

    function xPositionFromTaskIndex(index: int): int {
        return -index * (taskWidth + taskSpacing);
    }

    function goToTaskIndex(index: int): void {
        root.state.xPosition = xPositionFromTaskIndex(index);
    }

    function animateGoToTaskIndex(index: int, duration = 240, easing = Easing.OutCubic): void {
        xAnimDuration = duration;
        xAnimEasingType = easing;
        xAnim.to = xPositionFromTaskIndex(index) - (gestureState == TaskSwitcherHelpers.GestureStates.HorizontalSwipe && !state.gestureInProgress && notHomeScreenState ? taskSpacing / 2 : 0);
        xAnim.restart();
    }

    function getNearestTaskIndex(): int {
        let newTaskIndex = getTaskIndexFromXPosition();
        let currentTaskIndexPosition = xPositionFromTaskIndex(root.state.currentTaskIndex);
        if (root.state.xPosition > currentTaskIndexPosition) {
            if (newTaskIndex != root.state.currentTaskIndex) {
                return root.state.currentTaskIndex;
            } else {
                return Math.max(0, newTaskIndex);
            }
        } else {
            if (newTaskIndex != root.state.currentTaskIndex) {
                return Math.min(taskSwitcher.tasksCount - 1, newTaskIndex);
            } else {
                return root.state.currentTaskIndex;
            }
        }
    }

    function snapToNearestTask(): void {
        let index = getNearestTaskIndex();
        animateGoToTaskIndex(index);
    }

    // Real inertia/momentum horizontal card snapping (supports multi-card fast flicks + C1 velocity handoff)
    function snapWithMomentum(vx: real, movingRight: bool): void {
        if (taskSwitcher.tasksCount <= 0) {
            return;
        }
        const stride = Math.max(1, taskWidth + taskSpacing);
        const curIdx = root.state.currentTaskIndex;
        let targetIdx = curIdx;

        if (Math.abs(vx) >= 0.28) {
            const projectedX = root.state.xPosition + vx * 215;
            targetIdx = Math.round(-projectedX / stride);
            // Guarantee at least 1 card advance on a deliberate quick flick
            if (targetIdx === curIdx) {
                targetIdx = vx < 0 ? curIdx + 1 : curIdx - 1;
            }
        } else {
            // Low-speed drag release: snap by 30% card-width displacement threshold
            const curX = xPositionFromTaskIndex(curIdx);
            const delta = root.state.xPosition - curX;
            if (delta < -stride * 0.28) {
                targetIdx = curIdx + 1;
            } else if (delta > stride * 0.28) {
                targetIdx = curIdx - 1;
            }
        }

        targetIdx = Math.max(0, Math.min(taskSwitcher.tasksCount - 1, targetIdx));
        const targetX = xPositionFromTaskIndex(targetIdx);
        const dist = Math.abs(targetX - root.state.xPosition);
        const speed = Math.max(0.55, Math.abs(vx));
        const dur = Math.round(Math.max(160, Math.min(350, (2.2 * dist) / speed)));
        animateGoToTaskIndex(targetIdx, dur, Easing.OutCubic);
    }

    function snapToNearestTaskWorkaround(movingRight: bool): void {
        snapWithMomentum(0, movingRight);
    }

    property var xAnim: NumberAnimation {
        target: root.state
        property: "xPosition"
        duration: root.xAnimDuration
        easing.type: root.xAnimEasingType
    }

    property var openAnim: NumberAnimation {
        target: root.state
        property: "yPosition"
        to: root.openedYPosition
        duration: 210
        easing.type: Easing.OutBack
        easing.overshoot: 0.52

        onFinished: {
            if (!root.isInTaskScrubMode) {
                root.state.status = TaskSwitcherPlugin.MobileTaskSwitcherState.Active;
            }
        }
    }

    property var closeAnim: NumberAnimation {
        target: root.state
        property: "yPosition"
        to: 0
        duration: 190
        easing.type: Easing.OutCubic

        onFinished: {
            root.inLastFrame = true;
            root.state.yPosition = 0;
            root.state.status = TaskSwitcherPlugin.MobileTaskSwitcherState.Inactive;
            root.taskSwitcher.instantHide();
        }
    }

    property var closeScaleAnim: NumberAnimation {
        target: root
        property: "closingScalingFactor"
        to: 0.68
        duration: 190
        easing.type: Easing.OutCubic

        onStopped: {
            root.closingScalingFactor = 1;
        }
    }

    property var closeFactorAnim: NumberAnimation {
        target: root
        property: "closingFactor"
        to: 0
        duration: 190
        easing.type: Easing.OutCubic
    }

    property var openAppAnim: NumberAnimation {
        target: root.state
        property: "yPosition"
        to: 0
        duration: 205
        easing.type: Easing.OutCubic
        onFinished: {
            root.inLastFrame = true;
            if (root.pendingActivateWindow) {
                const w = root.pendingActivateWindow;
                root.pendingActivateWindow = null;
                w.minimized = false;
                if (!ShellSettings.Settings.convergenceModeEnabled) {
                    w.setMaximize(true, true);
                }
                KWinComponents.Workspace.activeWindow = w;
            }
            root.state.status = TaskSwitcherPlugin.MobileTaskSwitcherState.Inactive;
            root.taskSwitcher.instantHide();
        }
    }
}
