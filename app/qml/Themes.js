.pragma library

// Warm material palette: copper and bone on tinted charcoal.
// Neutrals carry a few percent of the accent hue instead of being pure gray.
var dark = {
    "window": "#0A0908",
    "cardTop": "#17130F",
    "cardBottom": "#0F0C0A",
    "cardBorder": "#1AFFF1DC",
    "tile": "#0CFFF1DC",
    "tileBorder": "#18FFF1DC",
    "text": "#EDE4D3",
    "dim": "#A6EDE4D3",
    "faint": "#6BEDE4D3",
    "accent": "#D98E5F",
    "accentSoft": "#2ED98E5F",
    "warn": "#E0B45C",
    "crit": "#D96A5F"
}

var light = {
    "window": "#EDE8DF",
    "cardTop": "#FAF7F1",
    "cardBottom": "#F2EDE4",
    "cardBorder": "#1F000000",
    "tile": "#0A000000",
    "tileBorder": "#1A000000",
    "text": "#221C15",
    "dim": "#B3221C15",
    "faint": "#85221C15",
    "accent": "#9C5528",
    "accentSoft": "#2E9C5528",
    "warn": "#8F6218",
    "crit": "#A63D35"
}

function palette(isDark) {
    return isDark ? dark : light
}
