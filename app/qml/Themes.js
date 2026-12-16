.pragma library

// Cool graphite palette with a glacier accent.
// Neutrals carry a few percent of the accent hue instead of being pure gray.
var dark = {
    "window": "#0A0D10",
    "cardTop": "#141A20",
    "cardBottom": "#0D1116",
    "cardBorder": "#1AFFFFFF",
    "tile": "#0BFFFFFF",
    "tileBorder": "#17FFFFFF",
    "text": "#E6EDF2",
    "dim": "#B3E6EDF2",
    "faint": "#80E6EDF2",
    "accent": "#84B8CC",
    "accentSoft": "#2E84B8CC",
    "warn": "#C99BA5",
    "crit": "#D97A7A"
}

var light = {
    "window": "#E8ECEF",
    "cardTop": "#FAFBFC",
    "cardBottom": "#F2F5F7",
    "cardBorder": "#1F000000",
    "tile": "#0A000000",
    "tileBorder": "#1A000000",
    "text": "#171D22",
    "dim": "#BF171D22",
    "faint": "#8C171D22",
    "accent": "#2F6B80",
    "accentSoft": "#2E2F6B80",
    "warn": "#8A4A58",
    "crit": "#B04747"
}

function palette(isDark) {
    return isDark ? dark : light
}
