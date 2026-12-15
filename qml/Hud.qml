pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Minesweeper

// Top bar: mine counter | new game button | timer.
Rectangle {
    id: root

    required property BoardModel board
    property int elapsedSeconds: 0

    signal restartRequested()

    implicitHeight: 72
    radius: 14
    color: AppTheme.panel
    border.color: AppTheme.panelBorder

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 12

        CounterDisplay {
            value: root.board.flagsRemaining
            icon: Component { MineIcon { color: "#ff5d5d" } }
            ToolTip.visible: minesHover.hovered
            ToolTip.text: "Mines left (mines - flags)"
            HoverHandler { id: minesHover }
        }

        Item { Layout.fillWidth: true }

        Button {
            id: restartButton
            Layout.preferredHeight: 48
            Layout.preferredWidth: 150
            hoverEnabled: true

            readonly property color stateColor: root.board.gameState === BoardModel.Won  ? AppTheme.win
                                              : root.board.gameState === BoardModel.Lost ? AppTheme.lose
                                              : AppTheme.accent

            contentItem: Text {
                text: root.board.gameState === BoardModel.Won  ? "Play again  ✓"
                    : root.board.gameState === BoardModel.Lost ? "Try again  ↻"
                    : "New game"
                color: "white"
                font.pixelSize: 16
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                radius: 12
                color: restartButton.down ? Qt.darker(restartButton.stateColor, 1.25)
                     : restartButton.hovered ? Qt.lighter(restartButton.stateColor, 1.12)
                     : restartButton.stateColor
                Behavior on color { ColorAnimation { duration: 200 } }
            }

            scale: down ? 0.95 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }

            ToolTip.visible: hovered
            ToolTip.delay: 600
            ToolTip.text: "F2 / Ctrl+N"

            onClicked: root.restartRequested()
        }

        Item { Layout.fillWidth: true }

        CounterDisplay {
            value: root.elapsedSeconds
            valueColor: "#ffd166"
            icon: Component {
                Text { text: "⏱"; color: "#ffd166"; font.pixelSize: 18; horizontalAlignment: Text.AlignHCenter }
            }
        }
    }
}
