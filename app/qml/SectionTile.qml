import QtQuick
import QtQuick.Layouts

// Subtle rounded tile that separates one metric section from its neighbours.
Rectangle {
    id: tile

    property var theme
    default property alias content: inner.data

    radius: 12
    color: theme ? theme.tile : "transparent"
    border.width: 1
    border.color: theme ? theme.tileBorder : "transparent"

    ColumnLayout {
        id: inner
        anchors.fill: parent
        anchors.margins: Math.round((theme ? theme.fSmall : 15) * 0.8)
        spacing: 2
    }
}
