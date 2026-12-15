pragma Singleton
import QtQuick

// Shared color palette and styling constants.
QtObject {
    readonly property color background:    "#1b1f2a"
    readonly property color panel:         "#252b3a"
    readonly property color panelBorder:   "#323a4e"
    readonly property color text:          "#e8ecf4"
    readonly property color textMuted:     "#8a93a8"
    readonly property color accent:        "#5b8def"

    readonly property color cellClosed:      "#4a6fa5"
    readonly property color cellClosedLight: "#6189c4"
    readonly property color cellOpen:        "#dfe4ec"
    readonly property color cellOpenBorder:  "#c5ccd8"
    readonly property color cellExploded:    "#e5484d"

    readonly property color flag:  "#ef4444"
    readonly property color mine:  "#1f2430"

    readonly property color win:   "#22c55e"
    readonly property color lose:  "#e5484d"

    readonly property string monoFont: "monospace"

    // Classic number colors: 1 - blue, 2 - green, 3 - red, ...
    readonly property var numberColors: [
        "transparent",
        "#1565c0", // 1
        "#2e7d32", // 2
        "#d32f2f", // 3
        "#283593", // 4
        "#8d2a1b", // 5
        "#00838f", // 6
        "#212121", // 7
        "#757575"  // 8
    ]

    // Difficulty levels
    readonly property var difficulties: [
        { name: "Basic",        rows: 10, columns: 10, mines: 15 },
        { name: "Beginner",     rows: 9,  columns: 9,  mines: 10 },
        { name: "Intermediate", rows: 16, columns: 16, mines: 40 },
        { name: "Expert",       rows: 16, columns: 30, mines: 99 }
    ]
}
