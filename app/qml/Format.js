.pragma library

function isNumber(value) {
    return typeof value === "number" && isFinite(value)
}

function percent(value) {
    return isNumber(value) ? Math.round(value) + "%" : "--"
}

function temperature(value) {
    return isNumber(value) ? Math.round(value) + "°C" : "--"
}

function temperatureColor(value, normalColor) {
    if (!isNumber(value)) {
        return normalColor
    }
    if (value >= 80) {
        return "#FF6B6B"
    }
    if (value >= 65) {
        return "#FFB86B"
    }
    return normalColor
}

function bytes(value) {
    if (!isNumber(value)) {
        return "--"
    }
    var units = ["B", "KiB", "MiB", "GiB", "TiB"]
    var unit = 0
    var scaled = Math.abs(value)
    while (scaled >= 1024 && unit < units.length - 1) {
        scaled /= 1024
        unit++
    }
    var text = unit === 0 ? scaled.toFixed(0) : scaled.toFixed(1)
    return (value < 0 ? "-" : "") + text + " " + units[unit]
}

function rate(value) {
    return isNumber(value) ? bytes(value) + "/s" : "--"
}

function gib(value) {
    return isNumber(value) ? (value / 1073741824).toFixed(1) : "--"
}

function gibPair(used, total) {
    return gib(used) + " / " + gib(total) + " GiB"
}

function mibToGib(value) {
    return isNumber(value) ? value / 1024 : NaN
}

function uptime(seconds) {
    if (!isNumber(seconds)) {
        return "--"
    }
    var total = Math.floor(seconds)
    var days = Math.floor(total / 86400)
    var hours = Math.floor((total % 86400) / 3600)
    var minutes = Math.floor((total % 3600) / 60)
    if (days > 0) {
        return days + "d " + hours + "h"
    }
    if (hours > 0) {
        return hours + "h " + minutes + "m"
    }
    return minutes + "m"
}
