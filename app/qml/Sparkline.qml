import QtQuick

// Lightweight sparkline drawn on a Canvas.
// Repainted only when the ring buffer changes, once per second.
Canvas {
    id: spark

    property var values: []
    property var values2: []
    property color lineColor: "#5FD3C4"
    property color lineColor2: "#E8A15B"
    property bool filled: true
    property real fixedMax: NaN
    property real lineWidth: 2
    property bool showBaseline: true

    property real _autoMax: 0

    implicitHeight: 18
    implicitWidth: 80

    onValuesChanged: requestPaint()
    onValues2Changed: requestPaint()
    onLineColorChanged: requestPaint()
    onLineColor2Changed: requestPaint()
    onFilledChanged: requestPaint()
    onFixedMaxChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()

    function seriesMax(series) {
        var result = 0
        if (!series) {
            return result
        }
        for (var i = 0; i < series.length; i++) {
            var value = Number(series[i])
            if (isFinite(value) && value > result) {
                result = value
            }
        }
        return result
    }

    function niceCeil(value) {
        if (!(value > 0)) {
            return 1
        }
        var exponent = Math.pow(10, Math.floor(Math.log(value) / Math.LN10))
        var fraction = value / exponent
        var nice = fraction <= 1 ? 1 : fraction <= 2 ? 2 : fraction <= 5 ? 5 : 10
        return nice * exponent
    }

    function drawSeries(ctx, series, color, fill, maxValue) {
        if (!series || series.length < 2 || !(maxValue > 0)) {
            return
        }
        var w = width
        var h = height
        var count = series.length
        var dx = w / (count - 1)
        var usable = h - 2

        ctx.beginPath()
        for (var i = 0; i < count; i++) {
            var raw = Number(series[i])
            var value = isFinite(raw) ? Math.max(0, raw) : 0
            var x = i * dx
            var y = h - 1 - Math.min(1, value / maxValue) * usable
            if (i === 0) {
                ctx.moveTo(x, y)
            } else {
                ctx.lineTo(x, y)
            }
        }

        ctx.lineWidth = lineWidth
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.strokeStyle = color
        ctx.stroke()

        if (fill) {
            ctx.lineTo(w, h)
            ctx.lineTo(0, h)
            ctx.closePath()
            var gradient = ctx.createLinearGradient(0, 0, 0, h)
            gradient.addColorStop(0, Qt.rgba(color.r, color.g, color.b, 0.28))
            gradient.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0.02))
            ctx.fillStyle = gradient
            ctx.fill()
        }
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        var target = isNaN(fixedMax)
            ? niceCeil(Math.max(seriesMax(values), seriesMax(values2), 1))
            : fixedMax
        if (isNaN(fixedMax)) {
            _autoMax = _autoMax <= 0 ? target : Math.max(target, _autoMax * 0.92)
        } else {
            _autoMax = fixedMax
        }

        if (showBaseline) {
            ctx.strokeStyle = Qt.rgba(0.5, 0.5, 0.5, 0.18)
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.moveTo(0, height - 0.5)
            ctx.lineTo(width, height - 0.5)
            ctx.stroke()
        }

        drawSeries(ctx, values, lineColor, filled, _autoMax)
        drawSeries(ctx, values2, lineColor2, false, _autoMax)
    }
}
