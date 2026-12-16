import QtQuick
import org.kde.ksysguard.sensors as Sensors

// One ksystemstats sensor plus a small ring buffer of recent values.
Item {
    id: metric

    property string sensorId: ""
    property int updateRateLimit: 1000
    property int historyLength: 60
    property bool trackHistory: true
    property var valueTransform: null

    readonly property real rawValue: sensor.value === undefined ? NaN : Number(sensor.value)
    readonly property real value: {
        if (isNaN(rawValue)) {
            return NaN
        }
        return valueTransform ? Number(valueTransform(rawValue)) : rawValue
    }
    readonly property bool hasValue: isFinite(value)
    readonly property string formattedValue: sensor.formattedValue === undefined ? "" : sensor.formattedValue
    readonly property string unit: sensor.unit === undefined ? "" : String(sensor.unit)
    readonly property real minimum: sensor.minimum === undefined ? NaN : Number(sensor.minimum)
    readonly property real maximum: sensor.maximum === undefined ? NaN : Number(sensor.maximum)

    property var history: []

    onValueChanged: {
        if (!trackHistory || !hasValue) {
            return
        }
        var next = history.slice(Math.max(0, history.length - historyLength + 1))
        next.push(value)
        history = next
    }

    Sensors.Sensor {
        id: sensor
        sensorId: metric.sensorId
        updateRateLimit: metric.updateRateLimit
    }
}
