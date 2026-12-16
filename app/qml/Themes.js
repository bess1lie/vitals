.pragma library

var dark = {
    "window": "#05080B",
    "cardTop": "#111920",
    "cardBottom": "#0A0F14",
    "cardBorder": "#1AFFFFFF",
    "tile": "#0BFFFFFF",
    "tileBorder": "#17FFFFFF",
    "text": "#E9F1F5",
    "dim": "#A3E9F1F5",
    "faint": "#6EE9F1F5",
    "accent": "#5ED3C3",
    "accentSoft": "#2E5ED3C3",
    "warn": "#E5A96B",
    "crit": "#F97A7A",
    "good": "#82D69B"
}

var light = {
    "window": "#DFE5EA",
    "cardTop": "#FFFFFF",
    "cardBottom": "#EEF2F5",
    "cardBorder": "#1F000000",
    "tile": "#0A000000",
    "tileBorder": "#1A000000",
    "text": "#0F1A20",
    "dim": "#B80F1A20",
    "faint": "#7A0F1A20",
    "accent": "#0A7A68",
    "accentSoft": "#2E0A7A68",
    "warn": "#A85E14",
    "crit": "#C0392B",
    "good": "#1F7A4D"
}

function palette(isDark) {
    return isDark ? dark : light
}
