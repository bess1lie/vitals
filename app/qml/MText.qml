import QtQuick

// Text with the application fonts and theme colours applied.
// Monospace is reserved for numbers and technical values; labels and prose
// use the system sans-serif font.
Text {
    id: mtext

    property var theme
    property bool dim: false
    property bool faint: false
    property bool mono: true

    font.family: mono ? (theme ? theme.fontFamily : "monospace") : ""
    font.pixelSize: theme ? theme.fSmall : 11
    color: faint
        ? (theme ? theme.faintColor : "gray")
        : dim
            ? (theme ? theme.dimColor : "gray")
            : (theme ? theme.textColor : "white")
    verticalAlignment: Text.AlignVCenter
}
