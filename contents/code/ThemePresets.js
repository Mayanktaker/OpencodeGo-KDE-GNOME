// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Shared theme presets and semantic status color tokens for KDE Plasma QML components

// Semantic status and badge colors shared across compact, bars, header, and trend chart
var STATUS_COLORS = {
    warn: "#ffb86c",
    critical: "#ff5555",
    live: "#2dd4bf",
    demo: "#8be9fd",
    badgeInk: "#11111b",
    swatchBorder: "#666666"
};

// Curated dark and light developer palettes (order matches the Appearance dropdown)
var PRESETS = [
    {
        id: "catppuccin_mocha",
        name: "Catppuccin Mocha (Default)",
        bg: "#1e1e2e", headerBg: "#181825", text: "#cdd6f4",
        bar: "#2dd4bf", bar2: "#06b6d4", accent: "#f38ba8"
    },
    {
        id: "breeze_dark",
        name: "Breeze Dark",
        bg: "#232629", headerBg: "#1b1e20", text: "#eff0f1",
        bar: "#3daee9", bar2: "#2980b9", accent: "#fd971f"
    },
    {
        id: "nord_dark",
        name: "Nord Dark",
        bg: "#2e3440", headerBg: "#242933", text: "#eceff4",
        bar: "#88c0d0", bar2: "#81a1c1", accent: "#bf616a"
    },
    {
        id: "dracula",
        name: "Dracula",
        bg: "#282a36", headerBg: "#21222c", text: "#f8f8f2",
        bar: "#bd93f9", bar2: "#8be9fd", accent: "#ff79c6"
    },
    {
        id: "solarized_dark",
        name: "Solarized Dark",
        bg: "#002b36", headerBg: "#00212b", text: "#93a1a1",
        bar: "#268bd2", bar2: "#2aa198", accent: "#b58900"
    },
    {
        id: "gruvbox_dark",
        name: "Gruvbox Dark",
        bg: "#282828", headerBg: "#1d2021", text: "#ebdbb2",
        bar: "#83a598", bar2: "#8ec07c", accent: "#fabd2f"
    },
    {
        id: "tokyo_night",
        name: "Tokyo Night",
        bg: "#1a1b26", headerBg: "#16161e", text: "#c0caf5",
        bar: "#7aa2f7", bar2: "#7dcfff", accent: "#f7768e"
    },
    {
        id: "one_dark",
        name: "One Dark (VS Code)",
        bg: "#282c34", headerBg: "#21252b", text: "#abb2bf",
        bar: "#61afef", bar2: "#56b6c2", accent: "#e06c75"
    },
    {
        id: "rose_pine",
        name: "Rosé Pine",
        bg: "#191724", headerBg: "#1f1d2e", text: "#e0def4",
        bar: "#9ccfd8", bar2: "#31748f", accent: "#eb6f92"
    },
    {
        id: "kanagawa",
        name: "Kanagawa Wave",
        bg: "#1f1f28", headerBg: "#16161d", text: "#dcd7ba",
        bar: "#7e9cd8", bar2: "#7fb4ca", accent: "#e46876"
    },
    {
        id: "everforest_dark",
        name: "Everforest Dark",
        bg: "#2d353b", headerBg: "#232a2e", text: "#d3c6aa",
        bar: "#7fbbb3", bar2: "#a7c080", accent: "#e67e80"
    },
    {
        id: "github_dark",
        name: "GitHub Dark",
        bg: "#0d1117", headerBg: "#161b22", text: "#e6edf3",
        bar: "#58a6ff", bar2: "#39d353", accent: "#f78166"
    },
    {
        id: "breeze_light",
        name: "Breeze Light (White)",
        bg: "#ffffff", headerBg: "#eff0f1", text: "#232629",
        bar: "#3daee9", bar2: "#2980b9", accent: "#da4453"
    },
    {
        id: "catppuccin_latte",
        name: "Catppuccin Latte (White)",
        bg: "#eff1f5", headerBg: "#e6e9ef", text: "#4c4f69",
        bar: "#1e66f5", bar2: "#209fb5", accent: "#8839ef"
    },
    {
        id: "solarized_light",
        name: "Solarized Light (White)",
        bg: "#fdf6e3", headerBg: "#eee8d5", text: "#586e75",
        bar: "#268bd2", bar2: "#2aa198", accent: "#b58900"
    },
    {
        id: "paper_white",
        name: "Paper White",
        bg: "#f8f9fa", headerBg: "#e9ecef", text: "#212529",
        bar: "#0d6efd", bar2: "#0dcaf0", accent: "#d63384"
    }
];

// Finds a preset object by id, or null when not found (e.g. "custom")
function findPreset(presetId) {
    for (var i = 0; i < PRESETS.length; i++) {
        if (PRESETS[i].id === presetId) return PRESETS[i];
    }
    return null;
}
