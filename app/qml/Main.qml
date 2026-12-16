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
    property bool darkMode: systemDark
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
    readonly property real cellHeight: Math.max(80, (height - 130 - (gridRows - 1) * gridSpacing) / gridRows)
    readonly property var chartColors: darkMode
        ? ["#D98E5F", "#7FA0A8", "#C9B26B"]
        : ["#A85E2E", "#4F6E78", "#8A7428"]

    // Shared auto-scale for the history chart, so the three series stay comparable.
    readonly property real chartMax: {
        function maxOf(series) {
            var result = 0
            if (series) {
                for (var i = 0; i < series.length; i++) {
                    result = Math.max(result, series[i])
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
        readonly property color dimColor: win.palette.dim
        readonly property color faintColor: win.palette.faint
        readonly property color warnColor: win.palette.warn
        readonly property color critColor: win.palette.crit
        readonly property string fontFamily: "JetBrains Mono"
        readonly property int fTiny: win.scaledFont(12)
        readonly property int fSmall: win.scaledFont(15)
        readonly property int fValue: win.scaledFont(18)
        readonly property real labelWidth: Math.round(win.scaledFont(15) * 3.6)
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

        // Premium touch: a hairline highlight across the top edge.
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
            GridLayout {
                id: sectionsArea
                Layout.fillWidth: true
                Layout.fillHeight: true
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
                        Layout.fillHeight: true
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

            Metric {
                id: cpuUsage
                sensorId: "cpu/all/usage"
            }

            Metric {
                id: cpuFrequency
                sensorId: "cpu/all/averageFrequency"
                trackHistory: false
            }

            Metric {
                id: cpuTemperature
                sensorId: "cpu/all/averageTemperature"
                trackHistory: false
            }

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "CPU"
                sparkValues: cpuUsage.history
                fixedMax: 100
                primaryText: Fmt.percent(cpuUsage.value)
                secondaryText: cpuFrequency.formattedValue
                tertiaryText: Fmt.temperature(cpuTemperature.value)
                tertiaryColor: Fmt.temperatureColor(cpuTemperature.value, themeTokens.dimColor)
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

            Metric {
                id: ramUsed
                sensorId: "memory/physical/used"
                valueTransform: function (value) {
                    return ramTotal.value > 0 ? value / ramTotal.value * 100 : NaN
                }
            }

            Metric {
                id: ramTotal
                sensorId: "memory/physical/total"
                trackHistory: false
            }

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "RAM"
                sparkValues: ramUsed.history
                fixedMax: 100
                primaryText: Fmt.percent(ramUsed.value)
                secondaryText: Fmt.joinedValues(ramUsed.formattedValue, ramTotal.formattedValue)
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

            Metric {
                id: gpuUsage
                sensorId: "gpu/gpu0/usage"
            }

            Metric {
                id: gpuTemperature
                sensorId: "gpu/gpu0/temperature"
                trackHistory: false
            }

            Metric {
                id: gpuPower
                sensorId: "gpu/gpu0/power"
                trackHistory: false
            }

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "GPU"
                sparkValues: gpuUsage.history
                fixedMax: 100
                primaryText: Fmt.percent(gpuUsage.value)
                tertiaryText: Fmt.temperature(gpuTemperature.value)
                tertiaryColor: Fmt.temperatureColor(gpuTemperature.value, themeTokens.dimColor)
                quaternaryText: Fmt.isNumber(gpuPower.value) ? gpuPower.value.toFixed(0) + " W" : "--"
                quaternaryColor: themeTokens.dimColor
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
                    return result
                }
            }
        }
    }

    Component {
        id: netComponent

        SectionTile {
            theme: themeTokens

            Metric {
                id: netDown
                sensorId: "network/all/download"
            }

            Metric {
                id: netUp
                sensorId: "network/all/upload"
            }

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "NET"
                sparkValues: netDown.history
                sparkValues2: netUp.history
                lineColor2: themeTokens.warnColor
                primaryText: "↓ " + (netDown.formattedValue.length > 0 ? netDown.formattedValue : "--")
            }

            DetailRow {
                theme: themeTokens
                parts: [
                    { text: "↑ " + Fmt.rate(win.snap.netUp) },
                    { text: win.snap.ip || "--" }
                ]
            }
        }
    }

    Component {
        id: storageComponent

        SectionTile {
            id: storageTile

            theme: themeTokens

            Metric {
                id: nvmeTemperature
                sensorId: "lmsensors/nvme-pci-0200/temp1"
                trackHistory: false
            }

            Metric {
                id: diskRead
                sensorId: "disk/all/read"
            }

            Metric {
                id: diskWrite
                sensorId: "disk/all/write"
            }

            ExecSource {
                id: df
                onFinished: function (output, errorOutput, exitCode) {
                    var lines = String(output).split("\n")
                    var parsed = []
                    for (var i = 1; i < lines.length; i++) {
                        var fields = lines[i].trim().split(/\s+/)
                        if (fields.length >= 6) {
                            parsed.push({
                                mount: fields[5],
                                usedPercent: parseInt(fields[4], 10),
                                used: Number(fields[2]),
                                total: Number(fields[1])
                            })
                        }
                    }
                    storageTile.mounts = parsed
                }
            }

            Timer {
                interval: 15000
                repeat: true
                running: true
                triggeredOnStart: true
                onTriggered: df.run("df -P -B1 / /mnt/DATA")
            }

            property var mounts: []

            MetricRow {
                Layout.fillWidth: true
                theme: themeTokens
                label: "STOR"
                sparkValues: diskRead.history
                sparkValues2: diskWrite.history
                lineColor2: themeTokens.warnColor
                primaryText: Fmt.temperature(nvmeTemperature.value)
                secondaryText: "R " + (diskRead.formattedValue.length > 0 ? diskRead.formattedValue : "--")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(themeTokens.fSmall * 0.7)

                Item {
                    Layout.preferredWidth: themeTokens.labelWidth
                }

                MText {
                    theme: themeTokens
                    faint: true
                    font.pixelSize: themeTokens.fTiny
                    text: "W " + (diskWrite.formattedValue.length > 0 ? diskWrite.formattedValue : "--")
                }

                Repeater {
                    model: storageTile.mounts

                    delegate: RowLayout {
                        required property var modelData

                        spacing: Math.round(themeTokens.fTiny * 0.5)

                        MText {
                            theme: themeTokens
                            dim: true
                            font.pixelSize: themeTokens.fTiny
                            text: modelData.mount === "/" ? "/" : modelData.mount.split("/").pop()
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: Math.round(themeTokens.fSmall * 3)
                            Layout.preferredHeight: Math.max(4, Math.round(themeTokens.fTiny * 0.45))
                            radius: height / 2
                            color: themeTokens.faintColor

                            Rectangle {
                                width: parent.width * Math.min(1, Math.max(0, modelData.usedPercent / 100))
                                height: parent.height
                                radius: parent.radius
                                color: modelData.usedPercent >= 85 ? themeTokens.critColor : themeTokens.accent
                            }
                        }

                        MText {
                            theme: themeTokens
                            dim: true
                            font.pixelSize: themeTokens.fTiny
                            text: Math.round(modelData.usedPercent) + "%"
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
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

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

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
            }
        }
    }
}
