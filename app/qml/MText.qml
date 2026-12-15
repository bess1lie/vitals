import QtQuick

// Text with the application font and theme colours applied.
Text {
    id: mtext

    property var theme
    property bool dim: false
    property bool faint: false

    font.family: theme ? theme.fontFamily : "monospace"
    font.pixelSize: theme ? theme.fSmall : 11
    color: faint
        ? (theme ? theme.faintColor : "gray")
        : dim
            ? (theme ? theme.dimColor : "gray")
            : (theme ? theme.textColor : "white")
    verticalAlignment: Text.AlignVCenter
}
