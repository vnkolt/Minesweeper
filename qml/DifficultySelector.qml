pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Segmented difficulty level switch.
Rectangle {
    id: root

    property int currentIndex: 0
    signal activated(int index)

    implicitHeight: 36
    implicitWidth: row.implicitWidth + 8
    radius: 10
    color: "#11141c"
    border.color: AppTheme.panelBorder

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: 4
        spacing: 4

        Repeater {
            model: AppTheme.difficulties

            AbstractButton {
                id: button
                required property int index
                required property var modelData

                Layout.fillWidth: true
                Layout.preferredWidth: 1   // equal width shares
                Layout.fillHeight: true
                checked: root.currentIndex === index
                hoverEnabled: true

                ToolTip.visible: hovered
                ToolTip.delay: 500
                ToolTip.text: modelData.columns + "×" + modelData.rows + ", mines: " + modelData.mines

                contentItem: Text {
                    text: button.modelData.name
                    color: button.checked ? "white" : (button.hovered ? AppTheme.text : AppTheme.textMuted)
                    font.pixelSize: 13
                    font.bold: button.checked
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    leftPadding: 8
                    rightPadding: 8
                }

                background: Rectangle {
                    radius: 7
                    color: button.checked ? AppTheme.accent : (button.hovered ? AppTheme.panel : "transparent")
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                onClicked: root.activated(index)
            }
        }
    }
}
