pragma ComponentBehavior: Bound
import QtQuick

// Mine: round body with four spikes and a highlight.
Item {
    id: root
    property color color: AppTheme.mine
    readonly property real bodySize: Math.min(width, height) * 0.56

    Repeater {
        model: 4
        Rectangle {
            required property int index
            anchors.centerIn: parent
            width: Math.min(root.width, root.height) * 0.8
            height: Math.max(1.5, width * 0.09)
            radius: height / 2
            rotation: index * 45
            color: root.color
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: root.bodySize
        height: width
        radius: width / 2
        color: root.color

        Rectangle { // highlight
            x: parent.width * 0.22
            y: parent.height * 0.22
            width: parent.width * 0.26
            height: width
            radius: width / 2
            color: "#ffffff"
            opacity: 0.85
        }
    }
}
