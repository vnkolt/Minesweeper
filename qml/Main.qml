pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Minesweeper

ApplicationWindow {
    id: window

    width: 760
    height: 820
    minimumWidth: 440
    minimumHeight: 520
    visible: true
    title: "Minesweeper"
    color: AppTheme.background

    // ---------------- Model (C++) ----------------
    BoardModel { id: gameBoard }

    property int difficultyIndex: 0
    property bool bannerDismissed: false
    readonly property bool gameOver: gameBoard.gameState !== BoardModel.Playing

    function startNewGame() {
        const d = AppTheme.difficulties[difficultyIndex]
        gameBoard.newGame(d.rows, d.columns, d.mines)
        bannerDismissed = false
    }

    Component.onCompleted: startNewGame()

    // ---------------- Timer (QML) ----------------
    property int elapsedSeconds: 0
    property double startTime: 0

    Connections {
        target: gameBoard
        function onStartedChanged() {
            if (gameBoard.started) {
                window.startTime = Date.now()
                window.elapsedSeconds = 0
            } else {
                window.elapsedSeconds = 0
            }
        }
        function onGameStateChanged() {
            if (gameBoard.gameState !== BoardModel.Playing && gameBoard.started)
                window.elapsedSeconds = Math.floor((Date.now() - window.startTime) / 1000)
        }
    }

    Timer {
        interval: 200
        repeat: true
        running: gameBoard.started && gameBoard.gameState === BoardModel.Playing
        onTriggered: window.elapsedSeconds = Math.floor((Date.now() - window.startTime) / 1000)
    }

    Shortcut {
        sequences: ["F2", StandardKey.New]
        onActivated: window.startNewGame()
    }

    // ---------------- Layout ----------------
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        Hud {
            Layout.fillWidth: true
            board: gameBoard
            elapsedSeconds: window.elapsedSeconds
            onRestartRequested: window.startNewGame()
        }

        DifficultySelector {
            Layout.fillWidth: true
            currentIndex: window.difficultyIndex
            onActivated: (index) => {
                window.difficultyIndex = index
                window.startNewGame()
            }
        }

        // Board area: cell size adapts to the available space
        Item {
            id: boardArea
            Layout.fillWidth: true
            Layout.fillHeight: true

            readonly property real cellSize: Math.max(14, Math.floor(Math.min(
                width / gameBoard.columns, height / gameBoard.rows)))

            Rectangle {
                id: boardFrame
                anchors.centerIn: parent
                width: boardView.width + 16
                height: boardView.height + 16
                radius: 14
                color: AppTheme.panel
                border.color: AppTheme.panelBorder

                // Shake the board on loss
                SequentialAnimation {
                    id: shake
                    loops: 1
                    NumberAnimation { target: boardFrame; property: "anchors.horizontalCenterOffset"; to: -10; duration: 45 }
                    NumberAnimation { target: boardFrame; property: "anchors.horizontalCenterOffset"; to: 9;   duration: 70 }
                    NumberAnimation { target: boardFrame; property: "anchors.horizontalCenterOffset"; to: -6;  duration: 70 }
                    NumberAnimation { target: boardFrame; property: "anchors.horizontalCenterOffset"; to: 3;   duration: 60 }
                    NumberAnimation { target: boardFrame; property: "anchors.horizontalCenterOffset"; to: 0;   duration: 50 }
                }
                Connections {
                    target: gameBoard
                    function onGameStateChanged() {
                        if (gameBoard.gameState === BoardModel.Lost)
                            shake.restart()
                    }
                }

                GridView {
                    id: boardView
                    anchors.centerIn: parent
                    width: gameBoard.columns * cellWidth
                    height: gameBoard.rows * cellHeight
                    cellWidth: Math.floor((boardArea.cellSize * gameBoard.columns - 16) / gameBoard.columns)
                    cellHeight: cellWidth
                    interactive: false
                    model: gameBoard

                    delegate: Cell {
                        width: boardView.cellWidth
                        height: boardView.cellHeight
                        gameOver: window.gameOver
                        lost: gameBoard.gameState === BoardModel.Lost
                        revealDelay: {
                            const origin = gameBoard.lastRevealIndex
                            if (origin < 0)
                                return 0
                            const dx = Math.abs(index % gameBoard.columns - origin % gameBoard.columns)
                            const dy = Math.abs(Math.floor(index / gameBoard.columns) - Math.floor(origin / gameBoard.columns))
                            return Math.min(Math.max(dx, dy) * 28, 600)
                        }

                        onRevealRequested: (i) => gameBoard.revealCell(i)
                        onFlagRequested: (i) => gameBoard.toggleFlag(i)
                        onChordRequested: (i) => gameBoard.chordCell(i)
                    }
                }

                GameOverBanner {
                    anchors.fill: parent
                    shown: window.gameOver && !window.bannerDismissed
                    won: gameBoard.gameState === BoardModel.Won
                    seconds: window.elapsedSeconds
                    onRestartRequested: window.startNewGame()
                    onDismissed: window.bannerDismissed = true
                }
            }
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: AppTheme.textMuted
            font.pixelSize: 12
            text: "Left click - reveal · Right click (or long press) - flag · Click a number - reveal neighbours · F2 - new game"
        }
    }
}
