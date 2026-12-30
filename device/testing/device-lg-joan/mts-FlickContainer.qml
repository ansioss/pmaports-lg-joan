// SPDX-FileCopyrightText: 2021-2023 Devin Lin <devin@kde.org>
// SPDX-FileCopyrightText: 2025 Luis Büchi <luis.buechi@kdemail.net>
// SPDX-FileCopyrightText: 2026 AnsiOSS <ansioss@posteo.de>
// SPDX-License-Identifier: LGPL-2.0-or-later

pragma ComponentBehavior: Bound

import QtQuick

Flickable {
    id: root

    required property var taskSwitcherState
    required property var taskSwitcherHelpers
    required property int tasksCount

    contentWidth: (taskSwitcherHelpers.taskWidth + taskSwitcherHelpers.taskSpacing) * tasksCount
    contentHeight: height
    contentX: startContentX

    readonly property real startContentX: (taskSwitcherHelpers.taskWidth + taskSwitcherHelpers.taskSpacing) * tasksCount
    property bool movingRight: false
    property bool resettingPosition: false

    // Exponentially smoothed horizontal touch velocity (px/ms, same sign as xPosition delta)
    property real velocityX: 0
    property double lastSampleMs: 0
    property real oldContentX

    onContentXChanged: {
        if (resettingPosition) {
            oldContentX = contentX;
            return;
        }
        if (taskSwitcherHelpers.currentlyBeingClosed) {
            return;
        }

        const dx = contentX - oldContentX;
        if (moving) {
            const now = Date.now();
            if (lastSampleMs > 0) {
                const dt = Math.max(2, Math.min(80, now - lastSampleMs));
                const instVx = dx / dt;
                velocityX = 0.65 * instVx + 0.35 * velocityX;
            }
            lastSampleMs = now;
            taskSwitcherState.xPosition += dx;
        }
        movingRight = contentX < oldContentX;
        oldContentX = contentX;
    }

    onMovementStarted: {
        if (taskSwitcherHelpers.currentlyBeingClosed) {
            return;
        }
        oldContentX = contentX;
        movingRight = false;
        velocityX = 0;
        lastSampleMs = Date.now();
        taskSwitcherHelpers.cancelAnimations();
    }

    onMovementEnded: {
        if (taskSwitcherHelpers.currentlyBeingClosed) {
            return;
        }
        const pauseMs = Date.now() - lastSampleMs;
        const effectiveVx = pauseMs > 75 ? 0 : velocityX * Math.max(0, 1 - pauseMs / 110);
        taskSwitcherHelpers.snapWithMomentum(effectiveVx, movingRight);
        resetPosition();
    }

    onFlickStarted: {
        if (taskSwitcherHelpers.currentlyBeingClosed) {
            return;
        }
        root.cancelFlick();
    }

    onDraggingChanged: {
        if (taskSwitcherHelpers.currentlyBeingClosed) {
            return;
        }
        if (dragging) {
            oldContentX = contentX;
            movingRight = false;
            velocityX = 0;
            lastSampleMs = Date.now();
            taskSwitcherHelpers.cancelAnimations();
        } else {
            resetPosition();
        }
    }

    function resetPosition(): void {
        resettingPosition = true;
        cancelFlick();
        oldContentX = startContentX;
        contentX = startContentX;
        movingRight = false;
        velocityX = 0;
        Qt.callLater(() => {
            oldContentX = contentX;
            resettingPosition = false;
        });
    }
}
