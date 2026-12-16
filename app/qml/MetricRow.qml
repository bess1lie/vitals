import QtQuick
import QtQuick.Layouts

// Shared row: section label, sparkline, then right aligned values.
// Value slots only grow (quantized to character cells), so a changing number
// never resizes the sparkline or shifts the row.
RowLayout {
    id: row

    property var theme
    property string label: ""
    property var sparkValues: []
    property var sparkValues2: []
    property color lineColor: theme ? theme.accent : "#84B8CC"
    property color lineColor2: theme ? theme.warn : "#C99BA5"
    property real fixedMax: NaN
    property bool showSpark: true
    property string primaryText: ""
    property string secondaryText: ""
    property string tertiaryText: ""
    property color tertiaryColor: theme ? theme.dim : "gray"
    property string quaternaryText: ""
    property color quaternaryColor: theme ? theme.dim : "gray"
    property real labelWidth: theme ? theme.labelWidth : 48
    property bool showLabel: theme ? theme.showLabels : true
    property bool sparkFilled: theme ? theme.sparkFilled : true
    property real sparkLineWidth: theme ? theme.sparkLineWidth : 2
    property real density: theme ? theme.density : 1

    property real primarySlot: 0
    property real secondarySlot: 0
    property real tertiarySlot: 0
    property real quaternarySlot: 0

    readonly property real valueCharWidth: (theme ? theme.fValue : 13) * 0.6
    readonly property real detailCharWidth: (theme ? theme.fSmall : 11) * 0.6

    function slotFor(text, charWidth) {
        return text.length === 0 ? 0 : Math.ceil(text.length / 2) * 2 * charWidth
    }

    onPrimaryTextChanged: primarySlot = Math.max(primarySlot, slotFor(primaryText, valueCharWidth))
    onSecondaryTextChanged: secondarySlot = Math.max(secondarySlot, slotFor(secondaryText, detailCharWidth))
    onTertiaryTextChanged: tertiarySlot = Math.max(tertiarySlot, slotFor(tertiaryText, detailCharWidth))
    onQuaternaryTextChanged: quaternarySlot = Math.max(quaternarySlot, slotFor(quaternaryText, detailCharWidth))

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
        Layout.preferredHeight: row.theme ? Math.round(row.theme.fSmall * 1.6) : 18
        Layout.alignment: Qt.AlignVCenter
        values: row.sparkValues
        values2: row.sparkValues2
        lineColor: row.lineColor
        lineColor2: row.lineColor2
        fixedMax: row.fixedMax
        filled: row.sparkFilled
        lineWidth: row.sparkLineWidth
    }

    MText {
        visible: text.length > 0
        theme: row.theme
        text: row.primaryText
        font.pixelSize: row.theme ? row.theme.fValue : 13
        font.weight: Font.DemiBold
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: row.primarySlot
        Layout.alignment: Qt.AlignVCenter
    }

    MText {
        visible: text.length > 0
        theme: row.theme
        dim: true
        text: row.secondaryText
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: row.secondarySlot
        Layout.alignment: Qt.AlignVCenter
    }

    MText {
        visible: text.length > 0
        theme: row.theme
        text: row.tertiaryText
        color: row.tertiaryColor
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: row.tertiarySlot
        Layout.alignment: Qt.AlignVCenter
    }

    MText {
        visible: text.length > 0
        theme: row.theme
        text: row.quaternaryText
        color: row.quaternaryColor
        horizontalAlignment: Text.AlignRight
        Layout.preferredWidth: row.quaternarySlot
        Layout.alignment: Qt.AlignVCenter
    }
}
