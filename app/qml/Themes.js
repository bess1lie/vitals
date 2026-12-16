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
    "dim": "#B3EDE4D3",
    "faint": "#80EDE4D3",
    "accent": "#84B8CC",
    "accentSoft": "#2E84B8CC",
    "warn": "#C99BA5",
    "crit": "#D97A7A"
}

var light = {
    "window": "#EDE8DF",
    "cardTop": "#FAF7F1",
    "cardBottom": "#F2EDE4",
    "cardBorder": "#1F000000",
    "tile": "#0A000000",
    "tileBorder": "#1A000000",
    "text": "#221C15",
    "dim": "#BF221C15",
    "faint": "#8C221C15",
    "accent": "#2F6B80",
    "accentSoft": "#2E2F6B80",
    "warn": "#8A4A58",
    "crit": "#B04747"
}

function palette(isDark) {
    return isDark ? dark : light
}
