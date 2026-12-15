pragma ComponentBehavior: Bound
import QtQuick

// A single board cell. Data comes from BoardModel roles (required properties),
// actions are emitted as signals - the cell itself knows nothing about the model.
Item {
    id: root

    // --- model roles ---
    required property int index
    required property bool isOpen
    required property bool hasMine
    required property bool hasFlag
    required property int adjacentMines
    required property bool isExploded

    // --- game state (set from outside) ---
    property bool gameOver: false
    property bool lost: false
    property int revealDelay: 0   // "wave" delay for cascade reveal, ms

    signal revealRequested(int index)
    signal flagRequested(int index)
    signal chordRequested(int index)

    readonly property real gap: Math.max(1, width * 0.05)
    readonly property bool wrongFlag: lost && hasFlag && !hasMine

    // Cell background
    Rectangle {
        id: tile
        anchors.fill: parent
        anchors.margins: root.gap
        radius: Math.max(2, width * 0.14)
        color: AppTheme.cellClosed
        border.width: 1
        border.color: Qt.darker(color, 1.12)
        scale: mouseArea.pressed && !root.isOpen && !root.gameOver
               && mouseArea.pressedButtons & Qt.LeftButton ? 0.88 : 1.0

        Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }

        // Raised look of a closed cell: light highlight on top
        Rectangle {
            id: bevel
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 2 }
            height: parent.height * 0.45
            radius: parent.radius
            color: AppTheme.cellClosedLight
            opacity: 0.45
        }

        // Hover highlight
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "white"
            opacity: mouseArea.containsMouse && !root.isOpen && !root.gameOver ? 0.14 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }
    }

    // Number
    Text {
        id: numberText
        anchors.centerIn: parent
        text: root.adjacentMines > 0 ? root.adjacentMines : ""
        color: AppTheme.numberColors[root.adjacentMines]
        font.pixelSize: root.height * 0.58
        font.bold: true
        opacity: 0
        scale: 0.4
    }

    // Mine
    MineIcon {
        id: mineIcon
        anchors.centerIn: parent
        width: root.width * 0.72
        height: width
        opacity: 0
        scale: 0.3
    }

    // Flag
    FlagIcon {
        id: flagIcon
        anchors.centerIn: parent
        width: root.width * 0.8
        height: width
        opacity: 0
        scale: 0.2
        transformOrigin: Item.Bottom
    }

    // Cross over a wrongly placed flag (after a loss)
    Item {
        id: wrongMark
        anchors.centerIn: parent
        width: root.width * 0.7
        height: width
        opacity: root.wrongFlag ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 250 } }
        Repeater {
            model: [45, -45]
            Rectangle {
                required property int modelData
                anchors.centerIn: wrongMark
                width: wrongMark.width
                height: Math.max(2, wrongMark.width * 0.12)
                radius: height / 2
                rotation: modelData
                color: AppTheme.mine
            }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: !root.gameOver
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        pressAndHoldInterval: 450

        // Long press (touch screen) - place a flag.
        onPressAndHold: (mouse) => {
            if (mouse.button === Qt.LeftButton && !root.isOpen)
                root.flagRequested(root.index)
        }

        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.flagRequested(root.index)
            } else if (mouse.button === Qt.MiddleButton || root.isOpen) {
                root.chordRequested(root.index)
            } else {
                root.revealRequested(root.index)
            }
        }
    }

    // ---------------- States ----------------
    state: {
        if (!isOpen)
            return hasFlag ? "flagged" : "closed"
        return hasMine ? "mine" : "open"
    }

    states: [
        State {
            name: "closed"
            PropertyChanges { tile.color: AppTheme.cellClosed; bevel.opacity: 0.45 }
        },
        State {
            name: "flagged"
            PropertyChanges { tile.color: AppTheme.cellClosed; bevel.opacity: 0.45 }
            PropertyChanges { flagIcon.opacity: 1; flagIcon.scale: 1 }
        },
        State {
            name: "open"
            PropertyChanges { tile.color: AppTheme.cellOpen; tile.border.color: AppTheme.cellOpenBorder; bevel.opacity: 0 }
            PropertyChanges { numberText.opacity: 1; numberText.scale: 1 }
        },
        State {
            name: "mine"
            PropertyChanges {
                tile.color: root.isExploded ? AppTheme.cellExploded : AppTheme.cellOpen
                tile.border.color: AppTheme.cellOpenBorder
                bevel.opacity: 0
            }
            PropertyChanges { mineIcon.opacity: 1; mineIcon.scale: 1 }
        }
    ]

    // ---------------- Transitions ----------------
    transitions: [
        // Reveal: wait for the "wave" from the click point, then change color and show the content
        Transition {
            from: "closed"
            to: "open,mine"
            SequentialAnimation {
                PauseAnimation { duration: root.revealDelay }
                ParallelAnimation {
                    ColorAnimation { target: tile; properties: "color,border.color"; duration: 160 }
                    NumberAnimation { target: bevel; property: "opacity"; duration: 120 }
                    NumberAnimation {
                        targets: [numberText, mineIcon]
                        properties: "opacity"
                        duration: 200
                    }
                    NumberAnimation {
                        targets: [numberText, mineIcon]
                        properties: "scale"
                        duration: 320
                        easing.type: Easing.OutBack
                        easing.overshoot: 2.2
                    }
                }
            }
        },
        // The flag pops in with a bounce
        Transition {
            from: "closed"
            to: "flagged"
            NumberAnimation { target: flagIcon; properties: "scale"; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
            NumberAnimation { target: flagIcon; properties: "opacity"; duration: 120 }
        },
        // Removing the flag
        Transition {
            from: "flagged"
            to: "closed"
            NumberAnimation { target: flagIcon; properties: "scale,opacity"; duration: 140; easing.type: Easing.InQuad }
        }
    ]
}
