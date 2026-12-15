import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Game over banner shown on top of the board.
Item {
    id: root

    property bool shown: false
    property bool won: false
    property int seconds: 0

    signal restartRequested()
    signal dismissed()

    visible: opacity > 0
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 250 } }

    // Dim the board
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "#000000"
        opacity: 0.35
    }

    // Click outside the card - hide the banner to look at the board
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: root.dismissed()
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - 32, 340)
        height: content.implicitHeight + 40
        radius: 18
        color: AppTheme.panel
        border.width: 2
        border.color: root.won ? AppTheme.win : AppTheme.lose

        scale: root.shown ? 1 : 0.7
        Behavior on scale { NumberAnimation { duration: 380; easing.type: Easing.OutBack } }

        MouseArea { anchors.fill: parent } // do not let clicks pass through the card

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            width: parent.width - 40
            spacing: 10

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.won ? "You win!" : "Boom! Game over"
                color: root.won ? AppTheme.win : AppTheme.lose
                font.pixelSize: 30
                font.bold: true
            }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: root.won ? "All mines cleared in " + root.seconds + " s."
                               : "You stepped on a mine. Try again!"
                color: AppTheme.textMuted
                font.pixelSize: 15
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                spacing: 10

                Button {
                    id: viewButton
                    text: "View board"
                    flat: true
                    onClicked: root.dismissed()
                    contentItem: Text {
                        text: viewButton.text
                        color: AppTheme.text
                        font.pixelSize: 15
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        implicitWidth: 110; implicitHeight: 40; radius: 10
                        color: viewButton.hovered ? AppTheme.panelBorder : "transparent"
                        border.color: AppTheme.panelBorder
                    }
                }

                Button {
                    id: againButton
                    text: "New game"
                    onClicked: root.restartRequested()
                    contentItem: Text {
                        text: againButton.text
                        color: "white"
                        font.pixelSize: 15
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        implicitWidth: 130; implicitHeight: 40; radius: 10
                        color: againButton.down ? Qt.darker(AppTheme.accent, 1.2)
                             : againButton.hovered ? Qt.lighter(AppTheme.accent, 1.1) : AppTheme.accent
                    }
                }
            }
        }
    }
}
