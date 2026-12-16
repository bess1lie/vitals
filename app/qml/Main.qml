import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import Qt.labs.settings
import "Format.js" as Fmt
import "Themes.js" as Themes

Window {
    id: win

    width: 1100
    height: 620
    minimumWidth: 560
    minimumHeight: 420
    visible: true
    title: "Vitals"
    color: themeTokens.window

    Settings {
        category: "Window"
        property alias width: win.width
        property alias height: win.height
        property alias x: win.x
        property alias y: win.y
    }

    // Follows the system colour scheme until the user toggles it (T or double click).
    property bool darkMode: backend.systemDark
    readonly property var palette: Themes.palette(darkMode)

    Shortcut {
        sequence: "T"
        onActivated: win.darkMode = !win.darkMode
    }

    onVisibilityChanged: backend.set_paused(visibility === Window.Minimized || visibility === Window.Hidden)

    readonly property var snap: backend.snapshot
    readonly property var sectionIds: ["cpu", "ram", "gpu", "net", "storage", "top", "history"]
    readonly property real scaleFactor: Math.max(0.85, Math.min(1.35, width / 1100))
    readonly property int columnCount: Math.max(1, Math.min(3, Math.floor((width - 40) / 460)))
    readonly property int gridRows: Math.ceil(sectionIds.length / columnCount)
    readonly property real gridSpacing: Math.round(scaleFactor * 12)
    readonly property real cellHeight: Math.max(110, (height - 130 - (gridRows - 1) * gridSpacing) / gridRows)
    readonly property var chartColors: darkMode
        ? ["#84B8CC", "#C99BA5", "#A8C99B"]
        : ["#2F6B80", "#8A4A58", "#5E7A4E"]

    // Shared auto-scale for the history chart, so the three series stay comparable.
    readonly property real chartMax: {
        function maxOf(series) {
            var result = 0
            if (series) {
                for (var i = 0; i < series.length; i++) {
                    if (series[i] !== null && isFinite(series[i])) {
                        result = Math.max(result, series[i])
                    }
                }
            }
            return result
        }
        var observed = Math.max(maxOf(snap.cpuHistory), maxOf(snap.ramHistory), maxOf(snap.gpuHistory))
        return Math.max(20, Math.ceil(observed / 10) * 10)
    }

    readonly property QtObject themeTokens: QtObject {
        readonly property color window: win.palette.window
        readonly property color cardTop: win.palette.cardTop
        readonly property color cardBottom: win.palette.cardBottom
        readonly property color cardBorder: win.palette.cardBorder
        readonly property color tile: win.palette.tile
        readonly property color tileBorder: win.palette.tileBorder
        readonly property color accent: win.palette.accent
        readonly property color accentSoft: win.palette.accentSoft
        readonly property color textColor: win.palette.text
        readonly property color dim: win.palette.dim
        readonly property color faintColor: win.palette.faint
        readonly property color warn: win.palette.warn
        readonly property color crit: win.palette.crit
        readonly property string fontFamily: "JetBrains Mono"
        readonly property int fTiny: win.scaledFont(13)
        readonly property int fSmall: win.scaledFont(16)
        readonly property int fValue: win.scaledFont(20)
        readonly property real labelWidth: Math.round(win.scaledFont(16) * 3.6)
        readonly property bool showLabels: true
        readonly property bool sparkFilled: true
        readonly property real sparkLineWidth: 2
        readonly property real density: 1
    }

    function scaledFont(base) {
        return Math.max(8, Math.round(base * scaleFactor))
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 10
        radius: 16
        border.width: 1
        border.color: themeTokens.cardBorder
        gradient: Gradient {
            GradientStop { position: 0; color: themeTokens.cardTop }
            GradientStop { position: 1; color: themeTokens.cardBottom }
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onDoubleTapped: win.darkMode = !win.darkMode
        }

        // Hairline highlight across the top edge.
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 1
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: win.darkMode ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.05) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    width: 16
                    height: 16

                    Rectangle {
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        radius: width / 2
                        color: themeTokens.accentSoft
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: 8
                        height: 8
                        radius: width / 2
                        color: themeTokens.accent
                    }

                    TapHandler {
                        onTapped: win.darkMode = !win.darkMode
                    }
                }

                MText {
                    theme: themeTokens
                    dim: true
                    text: "VITALS"
                    font.pixelSize: themeTokens.fTiny
                    font.letterSpacing: 3
                    font.weight: Font.DemiBold
                }

                Item {
                    Layout.fillWidth: true
                }

                MText {
                    theme: themeTokens
                    faint: true
                    text: "up " + Fmt.uptime(win.snap.uptime)
                    font.pixelSize: themeTokens.fTiny
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: themeTokens.faintColor
                opacity: 0.4
            }

            // Sections in a uniform grid; the last one spans the leftover columns.
            // Scrolls when the window is too short for every card.
            Flickable {
                id: sectionFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: gridContent.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                WheelHandler {
                    onWheel: function (event) {
                        var limit = Math.max(0, sectionFlick.contentHeight - sectionFlick.height)
                        sectionFlick.contentY = Math.max(0, Math.min(limit, sectionFlick.contentY - event.angleDelta.y / 2))
                    }
                }

                GridLayout {
                    id: gridContent
                    width: sectionFlick.width
                    columns: win.columnCount
                    columnSpacing: win.gridSpacing
                    rowSpacing: win.gridSpacing

                    Repeater {
                        model: win.sectionIds

                        delegate: Loader {
                            id: cellLoader

                            required property string modelData
                            required property int index

                            Layout.fillWidth: true
                            Layout.preferredHeight: win.cellHeight
                            Layout.columnSpan: index === win.sectionIds.length - 1
                                ? (win.columnCount - (index % win.columnCount))
                                : 1

                            sourceComponent: {
                                switch (modelData) {
                                case "cpu": return cpuComponent
                                case "ram": return ramComponent
                                case "gpu": return gpuComponent
                                case "net": return netComponent
                                case "storage": return storageComponent
                                case "top": return topComponent
                                case "history": return historyComponent
                                }
                                return null
                            }

                            onLoaded: {
                                item.width = Qt.binding(function () {
                                    return cellLoader.width
                                })
                                item.height = Qt.binding(function () {
                                    return cellLoader.height
                                })
                            }
                        }
                    }
                }

                Rectangle {
                    visible: sectionFlick.contentHeight > sectionFlick.height
                    width: 4
                    radius: 2
                    color: themeTokens.faintColor
                    opacity: 0.6
                    x: sectionFlick.width - width
                    y: sectionFlick.visibleArea.yPosition * sectionFlick.height
                    height: sectionFlick.visibleArea.heightRatio * sectionFlick.height
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MText {
                    theme: themeTokens
                    faint: true
                    font.pixelSize: themeTokens.fTiny
                    text: "load " + (Fmt.isNumber(win.snap.load) ? win.snap.load.toFixed(2) : "--")
                }

                MText {
                    theme: themeTokens
                    faint: true
                    font.pixelSize: themeTokens.fTiny
                    visible: Fmt.isNumber(win.snap.ioPressure)
                    text: "· io " + Fmt.percent(win.snap.ioPressure)
                }

                MText {
                    theme: themeTokens
                    faint: true
                    font.pixelSize: themeTokens.fTiny
                    visible: (win.snap.fans || []).length > 0
                    text: "· fan " + ((win.snap.fans || []).length > 0 ? Math.round(win.snap.fans[0].rpm) + " rpm" : "")
                }

                MText {
                    theme: themeTokens
                    font.pixelSize: themeTokens.fTiny
                    color: themeTokens.crit
                    opacity: 0.85
                    visible: win.snap.sources !== undefined && !win.snap.sources.gpu
                    text: "· gpu n/a"
                }

                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }

    // ---- Sections -------------------------------------------------------
    Component {
        id: cpuComponent

        SectionTile {
            theme: themeTokens

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "CPU"
                sparkValues: win.snap.cpuHistory || []
                fixedMax: 100
                primaryText: Fmt.percent(win.snap.cpuUsage)
                secondaryText: Fmt.isNumber(win.snap.cpuFreq) ? (win.snap.cpuFreq / 1000).toFixed(2) + " GHz" : "--"
                tertiaryText: Fmt.temperature(win.snap.cpuTemp)
                tertiaryColor: Fmt.temperatureColor(win.snap.cpuTemp, themeTokens.dim)
                quaternaryText: Fmt.isNumber(win.snap.cpuWatts) ? win.snap.cpuWatts.toFixed(0) + " W" : ""
                quaternaryColor: themeTokens.faintColor
            }

            DetailRow {
                theme: themeTokens
                parts: [
                    { text: (win.snap.coreCount || 0) + " threads" },
                    { text: "wait " + Fmt.percent(win.snap.cpuWait) }
                ]
            }
        }
    }

    Component {
        id: ramComponent

        SectionTile {
            theme: themeTokens

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "RAM"
                sparkValues: win.snap.ramHistory || []
                fixedMax: 100
                primaryText: Fmt.percent(win.snap.ramPercent)
                secondaryText: Fmt.gibPair(win.snap.ramUsed, win.snap.ramTotal)
            }

            DetailRow {
                theme: themeTokens
                parts: [
                    { text: "cache " + Fmt.gib(win.snap.ramCache) + " GiB" },
                    { text: "swap " + Fmt.percent(win.snap.swapPercent) + " " + Fmt.gibPair(win.snap.swapUsed, win.snap.swapTotal) },
                    { text: (win.snap.processCount || 0) + " procs" }
                ]
            }
        }
    }

    Component {
        id: gpuComponent

        SectionTile {
            theme: themeTokens

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "GPU"
                sparkValues: win.snap.gpuHistory || []
                fixedMax: 100
                primaryText: Fmt.percent(win.snap.gpuUsage)
                tertiaryText: Fmt.temperature(win.snap.gpuTemp)
                tertiaryColor: Fmt.temperatureColor(win.snap.gpuTemp, themeTokens.dim)
                quaternaryText: Fmt.isNumber(win.snap.gpuPower) ? win.snap.gpuPower.toFixed(0) + " W" : "--"
                quaternaryColor: themeTokens.dim
            }

            DetailRow {
                theme: themeTokens
                parts: {
                    var result = []
                    if (Fmt.isNumber(win.snap.gpuClock)) {
                        result.push({ text: Math.round(win.snap.gpuClock) + " MHz" })
                    }
                    if (Fmt.isNumber(win.snap.gpuVramTotal)) {
                        result.push({ text: Fmt.mibToGib(win.snap.gpuVramUsed).toFixed(1) + "/" + Fmt.mibToGib(win.snap.gpuVramTotal).toFixed(1) + " GiB" })
                    }
                    if (Fmt.isNumber(win.snap.gpuFan)) {
                        result.push({ text: "fan " + Math.round(win.snap.gpuFan) + "%" })
                    }
                    if (Fmt.isNumber(win.snap.gpuPowerLimit)) {
                        result.push({ text: "limit " + Math.round(win.snap.gpuPowerLimit) + " W" })
                    }
                    if (result.length === 0) {
                        result.push({ text: "no NVIDIA GPU" })
                    } else {
                        result.push({ text: "aggregated" })
                    }
                    return result
                }
            }
        }
    }

    Component {
        id: netComponent

        SectionTile {
            theme: themeTokens

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "NET"
                sparkValues: win.snap.netDownHistory || []
                sparkValues2: win.snap.netUpHistory || []
                lineColor2: themeTokens.warn
                primaryText: "↓ " + Fmt.rate(win.snap.netDown)
                secondaryText: "↑ " + Fmt.rate(win.snap.netUp)
            }

            DetailRow {
                theme: themeTokens
                parts: {
                    var address = win.snap.ip || ""
                    var space = address.indexOf(" ")
                    var result = []
                    if (space > 0) {
                        result.push({ text: address.substring(0, space) })
                        result.push({ text: address.substring(space + 1) })
                    } else {
                        result.push({ text: "no address" })
                    }
                    return result
                }
            }
        }
    }

    Component {
        id: storageComponent

        SectionTile {
            theme: themeTokens

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "STOR"
                sparkValues: win.snap.diskReadHistory || []
                sparkValues2: win.snap.diskWriteHistory || []
                lineColor2: themeTokens.warn
                primaryText: Fmt.temperature(win.snap.nvmeTemp)
                secondaryText: "R " + Fmt.rate(win.snap.diskRead)
                tertiaryText: "W " + Fmt.rate(win.snap.diskWrite)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Repeater {
                    model: win.snap.mounts || []

                    delegate: RowLayout {
                        required property var modelData

                        Layout.fillWidth: true
                        spacing: Math.round(themeTokens.fTiny * 0.5)

                        Item {
                            Layout.preferredWidth: themeTokens.labelWidth
                        }

                        MText {
                            theme: themeTokens
                            dim: true
                            font.pixelSize: themeTokens.fTiny
                            Layout.preferredWidth: Math.round(themeTokens.fTiny * 5)
                            text: modelData.name
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Math.round(themeTokens.fSmall * 3)
                            Layout.preferredHeight: Math.max(4, Math.round(themeTokens.fTiny * 0.45))
                            radius: height / 2
                            color: themeTokens.faintColor

                            Rectangle {
                                width: parent.width * Math.min(1, Math.max(0, modelData.percent / 100))
                                height: parent.height
                                radius: parent.radius
                                color: modelData.percent >= 85
                                    ? themeTokens.crit
                                    : modelData.percent >= 70
                                        ? themeTokens.warn
                                        : themeTokens.accent
                            }
                        }

                        MText {
                            theme: themeTokens
                            dim: true
                            font.pixelSize: themeTokens.fTiny
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: Math.round(themeTokens.fTiny * 4)
                            text: Math.round(modelData.percent) + "%"
                        }

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            text: Fmt.gib(modelData.used) + " / " + Fmt.gib(modelData.total) + " GiB"
                        }

                        Item {
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }
    }

    Component {
        id: topComponent

        SectionTile {
            theme: themeTokens

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(themeTokens.fSmall * 0.7)

                MText {
                    theme: themeTokens
                    dim: true
                    text: "TOP"
                    font.letterSpacing: 1
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: themeTokens.labelWidth
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(themeTokens.fSmall * 0.7)

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            text: "PROCESS"
                            Layout.fillWidth: true
                        }

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: Math.round(themeTokens.fSmall * 4)
                            text: "CPU"
                        }

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            horizontalAlignment: Text.AlignRight
                            Layout.preferredWidth: Math.round(themeTokens.fSmall * 4)
                            text: "RAM"
                        }
                    }

                    Repeater {
                        model: (win.snap.top || []).slice(0, 5)

                        delegate: RowLayout {
                            required property var modelData

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Math.round(themeTokens.fSmall * 0.7)

                            MText {
                                theme: themeTokens
                                text: modelData.name
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                Layout.fillWidth: true
                            }

                            MText {
                                theme: themeTokens
                                text: modelData.cpu.toFixed(1) + "%"
                                horizontalAlignment: Text.AlignRight
                                Layout.preferredWidth: Math.round(themeTokens.fSmall * 4)
                            }

                            MText {
                                theme: themeTokens
                                dim: true
                                text: modelData.memory.toFixed(1) + "%"
                                horizontalAlignment: Text.AlignRight
                                Layout.preferredWidth: Math.round(themeTokens.fSmall * 4)
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: historyComponent

        SectionTile {
            theme: themeTokens

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(themeTokens.fTiny * 0.4)

                // Legend
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(themeTokens.fSmall * 0.6)

                    MText {
                        theme: themeTokens
                        dim: true
                        text: "HISTORY"
                        font.letterSpacing: 1
                        font.pixelSize: themeTokens.fSmall
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Repeater {
                        model: [
                            { label: "CPU", color: win.chartColors[0], value: win.snap.cpuUsage },
                            { label: "RAM", color: win.chartColors[1], value: win.snap.ramPercent },
                            { label: "GPU", color: win.chartColors[2], value: win.snap.gpuUsage }
                        ]

                        delegate: RowLayout {
                            required property var modelData

                            spacing: 4

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                width: 7
                                height: 7
                                radius: width / 2
                                color: modelData.color
                            }

                            MText {
                                theme: themeTokens
                                faint: true
                                text: modelData.label
                                font.pixelSize: themeTokens.fTiny
                            }

                            MText {
                                theme: themeTokens
                                text: Fmt.percent(modelData.value)
                                font.pixelSize: themeTokens.fTiny
                                horizontalAlignment: Text.AlignRight
                                Layout.preferredWidth: Math.round(themeTokens.fTiny * 2.8)
                            }
                        }
                    }

                    MText {
                        theme: themeTokens
                        faint: true
                        text: "60 s"
                        font.pixelSize: themeTokens.fTiny
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(themeTokens.fTiny * 0.5)

                    // Y axis
                    ColumnLayout {
                        Layout.preferredWidth: Math.round(themeTokens.fTiny * 3.6)
                        Layout.fillHeight: true

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            text: Math.round(win.chartMax) + "%"
                        }

                        Item { Layout.fillHeight: true }

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            text: Math.round(win.chartMax / 2) + "%"
                        }

                        Item { Layout.fillHeight: true }

                        MText {
                            theme: themeTokens
                            faint: true
                            font.pixelSize: themeTokens.fTiny
                            text: "0%"
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 2

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            // Coordinate grid
                            Canvas {
                                id: gridCanvas
                                anchors.fill: parent
                                onPaint: {
                                    var ctx = getContext("2d")
                                    ctx.clearRect(0, 0, width, height)
                                    ctx.strokeStyle = Qt.rgba(0.5, 0.5, 0.5, 0.16)
                                    ctx.lineWidth = 1
                                    for (var i = 1; i < 4; i++) {
                                        var y = Math.round(height * i / 4) + 0.5
                                        ctx.beginPath()
                                        ctx.moveTo(0, y)
                                        ctx.lineTo(width, y)
                                        ctx.stroke()
                                    }
                                    for (var j = 1; j < 3; j++) {
                                        var x = Math.round(width * j / 3) + 0.5
                                        ctx.beginPath()
                                        ctx.moveTo(x, 0)
                                        ctx.lineTo(x, height)
                                        ctx.stroke()
                                    }
                                }
                                onWidthChanged: requestPaint()
                                onHeightChanged: requestPaint()
                                Component.onCompleted: requestPaint()
                            }

                            Sparkline {
                                anchors.fill: parent
                                values: win.snap.cpuHistory || []
                                lineColor: win.chartColors[0]
                                fixedMax: win.chartMax
                                lineWidth: 1.5
                                showBaseline: true
                            }

                            Sparkline {
                                anchors.fill: parent
                                values: win.snap.ramHistory || []
                                lineColor: win.chartColors[1]
                                fixedMax: win.chartMax
                                lineWidth: 1.5
                                filled: false
                                showBaseline: false
                            }

                            Sparkline {
                                anchors.fill: parent
                                values: win.snap.gpuHistory || []
                                lineColor: win.chartColors[2]
                                fixedMax: win.chartMax
                                lineWidth: 1.5
                                filled: false
                                showBaseline: false
                            }
                        }

                        // Time marks
                        RowLayout {
                            Layout.fillWidth: true

                            MText {
                                theme: themeTokens
                                faint: true
                                font.pixelSize: themeTokens.fTiny
                                text: "60 s"
                            }

                            Item { Layout.fillWidth: true }

                            MText {
                                theme: themeTokens
                                faint: true
                                font.pixelSize: themeTokens.fTiny
                                text: "30 s"
                            }

                            Item { Layout.fillWidth: true }

                            MText {
                                theme: themeTokens
                                faint: true
                                font.pixelSize: themeTokens.fTiny
                                text: "now"
                            }
                        }
                    }
                }
            }
        }
    }
}
