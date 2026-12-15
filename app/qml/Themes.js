.pragma library

var dark = {
    "window": "#070B0F",
    "cardTop": "#121A21",
    "cardBottom": "#0B1015",
    "cardBorder": "#14FFFFFF",
    "tile": "#08FFFFFF",
    "tileBorder": "#10FFFFFF",
    "text": "#E8F1F4",
    "dim": "#8FE8F1F4",
    "faint": "#57E8F1F4",
    "accent": "#5FD3C4",
    "accentSoft": "#295FD3C4",
    "warn": "#E9A85C",
    "crit": "#FF6E6E",
    "good": "#7BD88F"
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
