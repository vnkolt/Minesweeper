import QtQuick
import QtQuick.Layouts

// LCD-style display: icon + three-digit number (negative values supported).
Rectangle {
    id: root

    property int value: 0
    property string caption: ""
    property alias icon: iconLoader.sourceComponent
    property color valueColor: "#ff5d5d"

    function format(v) {
        const clamped = Math.max(-99, Math.min(999, v))
        const digits = String(Math.abs(clamped)).padStart(clamped < 0 ? 2 : 3, "0")
        return (clamped < 0 ? "-" : "") + digits
    }

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 48
    radius: 10
    color: "#11141c"
    border.color: AppTheme.panelBorder

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Loader {
            id: iconLoader
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
        }

        Text {
            id: valueText
            text: root.format(root.value)
            color: root.valueColor
            font.family: AppTheme.monoFont
            font.pixelSize: 26
            font.bold: true

            // Small "pulse" when the value changes
            Behavior on text {
                SequentialAnimation {
                    PropertyAction {}
                    NumberAnimation { target: valueText; property: "scale"; from: 1.18; to: 1; duration: 180; easing.type: Easing.OutQuad }
                }
            }
        }
    }
}
