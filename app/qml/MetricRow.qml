import QtQuick
import QtQuick.Layouts

// A metric card: headline value, a fixed-height sparkline, then labelled
// detail chips that wrap. Only the first line is horizontal and it holds at
// most two values, so text can never overlap.
ColumnLayout {
    id: row

    property var theme
    property string label: ""
    property var sparkValues: []
    property var sparkValues2: []
    property color lineColor: theme ? theme.accent : "#84B8CC"
    property color lineColor2: theme ? theme.warnColor : "#C99BA5"
    property real fixedMax: NaN
    property bool showSpark: true

    property string primaryText: ""
    property color primaryColor: theme ? theme.textColor : "white"
    property string secondaryText: ""
    property color secondaryColor: theme ? theme.dimColor : "gray"

    // Detail chips: [{ text: "42°C", label: "TEMP", color: "#..." }, ...]
    property var extraParts: []

    property real labelWidth: theme ? theme.labelWidth : 48
    property bool showLabel: theme ? theme.showLabels : true
    property bool sparkFilled: theme ? theme.sparkFilled : true
    property real sparkLineWidth: theme ? theme.sparkLineWidth : 2
    property real density: theme ? theme.density : 1

    spacing: Math.round((theme ? theme.fTiny : 12) * 0.3)

    // Line 1: name, headline value, optional second value.
    RowLayout {
        Layout.fillWidth: true
        spacing: Math.round((theme ? theme.fSmall : 16) * 0.6)

        MText {
            theme: row.theme
            mono: false
            dim: true
            visible: row.showLabel
            text: row.label
            font.pixelSize: row.theme ? row.theme.fSmall : 16
            Layout.preferredWidth: row.showLabel ? row.labelWidth : 0
        }

        Item {
            Layout.fillWidth: true
        }

        MText {
            theme: row.theme
            color: row.primaryColor
            text: row.primaryText
            font.pixelSize: row.theme ? row.theme.fValue : 20
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Layout.maximumWidth: row.theme ? row.theme.fValue * 8 : 160
            Layout.alignment: Qt.AlignRight
        }

        MText {
            theme: row.theme
            color: row.secondaryColor
            visible: text.length > 0
            text: row.secondaryText
            elide: Text.ElideRight
            Layout.maximumWidth: row.theme ? row.theme.fSmall * 11 : 176
            Layout.alignment: Qt.AlignRight
        }
    }

    // Line 2: the graph uses the whole width at a predictable height.
    Sparkline {
        visible: row.showSpark
        Layout.fillWidth: true
        Layout.preferredHeight: row.theme ? Math.round(row.theme.fSmall * 2) : 28
        values: row.sparkValues
        values2: row.sparkValues2
        lineColor: row.lineColor
        lineColor2: row.lineColor2
        fixedMax: row.fixedMax
        filled: row.sparkFilled
        lineWidth: row.sparkLineWidth
    }

    // Line 3: labelled detail chips wrap instead of competing for one line.
    Flow {
        Layout.fillWidth: true
        spacing: Math.round((theme ? theme.fTiny : 12) * 0.8)

        Repeater {
            model: row.extraParts

            delegate: ColumnLayout {
                required property var modelData

                spacing: 0

                MText {
                    theme: row.theme
                    color: modelData.color !== undefined ? modelData.color : (row.theme ? row.theme.dimColor : "gray")
                    text: modelData.text !== undefined ? modelData.text : ""
                    font.pixelSize: row.theme ? row.theme.fTiny : 12
                }

                MText {
                    theme: row.theme
                    mono: false
                    faint: true
                    visible: modelData.label !== undefined && String(modelData.label).length > 0
                    text: modelData.label !== undefined ? modelData.label : ""
                    font.pixelSize: row.theme ? Math.max(8, Math.round(row.theme.fTiny * 0.78)) : 9
                    font.letterSpacing: 1
                }
            }
        }
    }
}
