import QtQuick
import QtQuick.Layouts

// Shared row: section label, sparkline, then right aligned values.
RowLayout {
    id: row

    property var theme
    property string label: ""
    property var sparkValues: []
    property var sparkValues2: []
    property color lineColor: theme ? theme.accent : "#5FD3C4"
    property color lineColor2: "#E8A15B"
    property real fixedMax: NaN
    property bool showSpark: true
    property string primaryText: ""
    property string secondaryText: ""
    property string tertiaryText: ""
    property color tertiaryColor: theme ? theme.dimColor : "gray"
    property string quaternaryText: ""
    property color quaternaryColor: theme ? theme.dimColor : "gray"
    property real labelWidth: theme ? theme.labelWidth : 42
    property bool showLabel: theme ? theme.showLabels : true
    property bool sparkFilled: theme ? theme.sparkFilled : true
    property real sparkLineWidth: theme ? theme.sparkLineWidth : 2
    property real density: theme ? theme.density : 1

    spacing: theme ? Math.round(theme.fSmall * 0.55 * density) : 8
    Layout.fillHeight: true

    MText {
        theme: row.theme
        dim: true
        visible: row.showLabel
        text: row.label
        font.pixelSize: row.theme ? row.theme.fSmall : 11
        font.letterSpacing: 1
        Layout.preferredWidth: row.showLabel ? row.labelWidth : 0
        Layout.alignment: Qt.AlignVCenter
    }

    Sparkline {
        visible: row.showSpark
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 10
        Layout.preferredHeight: row.theme ? Math.round(row.theme.fSmall * 1.9) : 21
        Layout.alignment: Qt.AlignVCenter
        values: row.sparkValues
        values2: row.sparkValues2
        lineColor: row.lineColor
        lineColor2: row.lineColor2
        fixedMax: row.fixedMax
        filled: row.sparkFilled
        lineWidth: row.sparkLineWidth
    }

    // Values live in a fixed-width block so a changing number never resizes
    // the sparkline or shifts the row.
    RowLayout {
        Layout.preferredWidth: Math.round(row.width * 0.5)
        Layout.alignment: Qt.AlignVCenter
        spacing: row.spacing

        Item {
            Layout.fillWidth: true
        }

        MText {
            visible: text.length > 0
            theme: row.theme
            text: row.primaryText
            font.pixelSize: row.theme ? row.theme.fValue : 13
            font.weight: Font.DemiBold
            Layout.alignment: Qt.AlignVCenter
        }

        MText {
            visible: text.length > 0
            theme: row.theme
            dim: true
            text: row.secondaryText
            Layout.alignment: Qt.AlignVCenter
        }

        MText {
            visible: text.length > 0
            theme: row.theme
            text: row.tertiaryText
            color: row.tertiaryColor
            Layout.alignment: Qt.AlignVCenter
        }

        MText {
            visible: text.length > 0
            theme: row.theme
            text: row.quaternaryText
            color: row.quaternaryColor
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
