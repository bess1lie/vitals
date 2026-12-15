import QtQuick
import QtQuick.Layouts

// Secondary line of small metrics under a section row.
// Uses a Flow so long content wraps instead of overflowing the tile.
Item {
    id: details

    property var theme
    property var parts: []

    Layout.fillWidth: true
    implicitHeight: flow.implicitHeight

    Flow {
        id: flow

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: theme ? theme.labelWidth + Math.round(theme.fSmall * 0.7) : 0
        spacing: Math.round((theme ? theme.fSmall : 11) * 0.45)

        Repeater {
            model: details.parts

            delegate: RowLayout {
                required property var modelData
                required property int index

                spacing: flow.spacing

                MText {
                    theme: details.theme
                    faint: true
                    font.pixelSize: details.theme ? details.theme.fTiny : 10
                    visible: index > 0
                    text: "·"
                }

                MText {
                    theme: details.theme
                    color: modelData.color !== undefined ? modelData.color : (details.theme ? details.theme.faintColor : "gray")
                    font.pixelSize: details.theme ? details.theme.fTiny : 10
                    text: modelData.text !== undefined ? modelData.text : ""
                }
            }
        }
    }
}
