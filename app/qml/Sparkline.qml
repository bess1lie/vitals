import QtQuick

// Lightweight sparkline drawn on a Canvas.
// The whole widget shares a handful of these, each repainted only when its
// ring buffer changes (once per sensor tick), so the cost stays negligible.
Canvas {
    id: spark

    property var values: []
    property var values2: []
    property color lineColor: "#84B8CC"
    property color lineColor2: "#C99BA5"
    property bool filled: true
    property real fixedMax: NaN
    property real lineWidth: 2
    property bool showBaseline: true

    // Auto-scale with hysteresis: grows at once on a spike, shrinks only
    // after the values stayed low for a while, so the graph does not jump
    // around every second.
    property real _autoMax: 0
    property int _holdTicks: 0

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
        var h = height
        var dx = width / (series.length - 1)
        var usable = h - 2

        var points = []
        for (var i = 0; i < series.length; i++) {
            var raw = Number(series[i])
            var value = isFinite(raw) ? Math.max(0, raw) : 0
            points.push({
                x: i * dx,
                y: h - 1 - Math.min(1, value / maxValue) * usable
            })
        }

        // Smooth curve through the sample midpoints.
        ctx.beginPath()
        ctx.moveTo(points[0].x, points[0].y)
        for (var j = 1; j < points.length; j++) {
            var midX = (points[j - 1].x + points[j].x) / 2
            var midY = (points[j - 1].y + points[j].y) / 2
            ctx.quadraticCurveTo(points[j - 1].x, points[j - 1].y, midX, midY)
        }
        ctx.lineTo(points[points.length - 1].x, points[points.length - 1].y)

        ctx.lineWidth = lineWidth
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.strokeStyle = color
        ctx.stroke()

        if (fill) {
            ctx.lineTo(width, h)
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

        if (isNaN(fixedMax)) {
            var target = niceCeil(Math.max(seriesMax(values), seriesMax(values2), 1))
            if (_autoMax <= 0 || target > _autoMax) {
                _autoMax = target
                _holdTicks = 0
            } else if (target < _autoMax * 0.5) {
                _holdTicks += 1
                if (_holdTicks > 20) {
                    _autoMax = target
                    _holdTicks = 0
                }
            } else {
                _holdTicks = 0
            }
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
