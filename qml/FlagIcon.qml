import QtQuick
import QtQuick.Shapes

// Flag: pole + triangular cloth + base.
Item {
    id: root
    property color color: AppTheme.flag

    Rectangle { // pole
        x: root.width * 0.38
        y: root.height * 0.15
        width: Math.max(1.5, root.width * 0.07)
        height: root.height * 0.62
        color: AppTheme.mine
    }

    Shape { // cloth
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: root.color
            strokeColor: "transparent"
            startX: root.width * 0.42; startY: root.height * 0.15
            PathLine { x: root.width * 0.80; y: root.height * 0.31 }
            PathLine { x: root.width * 0.42; y: root.height * 0.48 }
            PathLine { x: root.width * 0.42; y: root.height * 0.15 }
        }
    }

    Rectangle { // base
        x: root.width * 0.22
        y: root.height * 0.74
        width: root.width * 0.42
        height: Math.max(2, root.height * 0.1)
        radius: height / 2
        color: AppTheme.mine
    }
}
