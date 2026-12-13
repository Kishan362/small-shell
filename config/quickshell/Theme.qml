import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    property string jsonPath: (Quickshell.env("HOME") || "") + "/.cache/quickshell/colors.json"
    property var raw: ({})
    property var fallbackColors: ({
        "primary": "#89b4fa",
        "onPrimary": "#1e1e2e",
        "primaryContainer": "#5a8fd4",
        "onPrimaryContainer": "#dcebff",
        "primaryFixed": "#b8d4fc",
        "primaryFixedDim": "#89b4fa",
        "onPrimaryFixed": "#0b1b33",
        "onPrimaryFixedVariant": "#3f5f87",
        "inversePrimary": "#89b4fa",
        "secondary": "#a6e3a1",
        "onSecondary": "#0e2b14",
        "secondaryContainer": "#4f6b4d",
        "onSecondaryContainer": "#d6f0d1",
        "secondaryFixed": "#c6e8c2",
        "secondaryFixedDim": "#a6e3a1",
        "onSecondaryFixed": "#122014",
        "onSecondaryFixedVariant": "#4a6149",
        "tertiary": "#4fd6be",
        "onTertiary": "#003730",
        "tertiaryContainer": "#2d6a61",
        "onTertiaryContainer": "#b8f4e7",
        "tertiaryFixed": "#a0f0e0",
        "tertiaryFixedDim": "#4fd6be",
        "onTertiaryFixed": "#00201a",
        "onTertiaryFixedVariant": "#1f4d45",
        "error": "#f38ba8",
        "onError": "#1f0c12",
        "errorContainer": "#8f2d46",
        "onErrorContainer": "#ffd9e2",
        "surface": "#1e1e2e",
        "onSurface": "#cdd6f4",
        "surfaceVariant": "#45475a",
        "onSurfaceVariant": "#a6adc8",
        "surfaceDim": "#0e0f14",
        "surfaceBright": "#313244",
        "surfaceContainerLowest": "#0e0f14",
        "surfaceContainerLow": "#111318",
        "surfaceContainer": "#181825",
        "surfaceContainerHigh": "#313244",
        "surfaceContainerHighest": "#45475a",
        "inverseSurface": "#cdd6f4",
        "inverseOnSurface": "#1e1e2e",
        "background": "#0e0f14",
        "onBackground": "#cdd6f4",
        "outline": "#6c7086",
        "outlineVariant": "#45475a",
        "shadow": "#000000",
        "scrim": "#000000",
        "sourceColor": "#89b4fa"
    })

    readonly property var c: raw.colors || ({})
    readonly property var colors: c
    readonly property var base16: raw.base16 || ({})
    readonly property bool ready: !!c.primary
    readonly property bool isDark: raw.isDark === undefined ? true : !!raw.isDark
    readonly property string mode: raw.mode || (isDark ? "dark" : "light")
    readonly property string wallpaper: raw.image || ""

    property color primary: fallbackColors.primary
    property color onPrimary: fallbackColors.onPrimary
    property color primaryContainer: fallbackColors.primaryContainer
    property color onPrimaryContainer: fallbackColors.onPrimaryContainer
    property color primaryFixed: fallbackColors.primaryFixed
    property color primaryFixedDim: fallbackColors.primaryFixedDim
    property color onPrimaryFixed: fallbackColors.onPrimaryFixed
    property color onPrimaryFixedVariant: fallbackColors.onPrimaryFixedVariant
    property color inversePrimary: fallbackColors.inversePrimary
    property color secondary: fallbackColors.secondary
    property color onSecondary: fallbackColors.onSecondary
    property color secondaryContainer: fallbackColors.secondaryContainer
    property color onSecondaryContainer: fallbackColors.onSecondaryContainer
    property color secondaryFixed: fallbackColors.secondaryFixed
    property color secondaryFixedDim: fallbackColors.secondaryFixedDim
    property color onSecondaryFixed: fallbackColors.onSecondaryFixed
    property color onSecondaryFixedVariant: fallbackColors.onSecondaryFixedVariant
    property color tertiary: fallbackColors.tertiary
    property color onTertiary: fallbackColors.onTertiary
    property color tertiaryContainer: fallbackColors.tertiaryContainer
    property color onTertiaryContainer: fallbackColors.onTertiaryContainer
    property color tertiaryFixed: fallbackColors.tertiaryFixed
    property color tertiaryFixedDim: fallbackColors.tertiaryFixedDim
    property color onTertiaryFixed: fallbackColors.onTertiaryFixed
    property color onTertiaryFixedVariant: fallbackColors.onTertiaryFixedVariant
    property color error: fallbackColors.error
    property color onError: fallbackColors.onError
    property color errorContainer: fallbackColors.errorContainer
    property color onErrorContainer: fallbackColors.onErrorContainer
    property color surface: fallbackColors.surface
    property color onSurface: fallbackColors.onSurface
    property color surfaceVariant: fallbackColors.surfaceVariant
    property color onSurfaceVariant: fallbackColors.onSurfaceVariant
    property color surfaceDim: fallbackColors.surfaceDim
    property color surfaceBright: fallbackColors.surfaceBright
    property color surfaceContainerLowest: fallbackColors.surfaceContainerLowest
    property color surfaceContainerLow: fallbackColors.surfaceContainerLow
    property color surfaceContainer: fallbackColors.surfaceContainer
    property color surfaceContainerHigh: fallbackColors.surfaceContainerHigh
    property color surfaceContainerHighest: fallbackColors.surfaceContainerHighest
    property color inverseSurface: fallbackColors.inverseSurface
    property color inverseOnSurface: fallbackColors.inverseOnSurface
    property color background: fallbackColors.background
    property color onBackground: fallbackColors.onBackground
    property color outline: fallbackColors.outline
    property color outlineVariant: fallbackColors.outlineVariant
    property color shadow: fallbackColors.shadow
    property color scrim: fallbackColors.scrim
    property color sourceColor: fallbackColors.sourceColor

    readonly property color accent: primary
    readonly property color accentDim: primaryContainer
    readonly property color accentGlow: primaryFixed
    readonly property color pillBg: surfaceContainerLowest
    readonly property color textPrimary: onSurface
    readonly property color textMuted: onSurfaceVariant

    property FileView fileView: FileView {
        id: fileView
        path: root.jsonPath
        watchChanges: true
        preload: true
        printErrors: false

        onLoaded: root.update(fileView.text())
        onTextChanged: root.update(fileView.text())
        onFileChanged: reload()
        onLoadFailed: root.raw = ({})
    }

    function update(text) {
        try {
            let parsed = JSON.parse(text)
            if (parsed && parsed.colors) {
                root.raw = parsed
                root.updateColors()
            }
        } catch (e) {}
    }

    function updateColors() {
        if (!c) return
        primary = Qt.color(c.primary || fallbackColors.primary)
        onPrimary = Qt.color(c.onPrimary || fallbackColors.onPrimary)
        primaryContainer = Qt.color(c.primaryContainer || fallbackColors.primaryContainer)
        onPrimaryContainer = Qt.color(c.onPrimaryContainer || fallbackColors.onPrimaryContainer)
        primaryFixed = Qt.color(c.primaryFixed || fallbackColors.primaryFixed)
        primaryFixedDim = Qt.color(c.primaryFixedDim || fallbackColors.primaryFixedDim)
        onPrimaryFixed = Qt.color(c.onPrimaryFixed || fallbackColors.onPrimaryFixed)
        onPrimaryFixedVariant = Qt.color(c.onPrimaryFixedVariant || fallbackColors.onPrimaryFixedVariant)
        inversePrimary = Qt.color(c.inversePrimary || fallbackColors.inversePrimary)
        secondary = Qt.color(c.secondary || fallbackColors.secondary)
        onSecondary = Qt.color(c.onSecondary || fallbackColors.onSecondary)
        secondaryContainer = Qt.color(c.secondaryContainer || fallbackColors.secondaryContainer)
        onSecondaryContainer = Qt.color(c.onSecondaryContainer || fallbackColors.onSecondaryContainer)
        secondaryFixed = Qt.color(c.secondaryFixed || fallbackColors.secondaryFixed)
        secondaryFixedDim = Qt.color(c.secondaryFixedDim || fallbackColors.secondaryFixedDim)
        onSecondaryFixed = Qt.color(c.onSecondaryFixed || fallbackColors.onSecondaryFixed)
        onSecondaryFixedVariant = Qt.color(c.onSecondaryFixedVariant || fallbackColors.onSecondaryFixedVariant)
        tertiary = Qt.color(c.tertiary || fallbackColors.tertiary)
        onTertiary = Qt.color(c.onTertiary || fallbackColors.onTertiary)
        tertiaryContainer = Qt.color(c.tertiaryContainer || fallbackColors.tertiaryContainer)
        onTertiaryContainer = Qt.color(c.onTertiaryContainer || fallbackColors.onTertiaryContainer)
        tertiaryFixed = Qt.color(c.tertiaryFixed || fallbackColors.tertiaryFixed)
        tertiaryFixedDim = Qt.color(c.tertiaryFixedDim || fallbackColors.tertiaryFixedDim)
        onTertiaryFixed = Qt.color(c.onTertiaryFixed || fallbackColors.onTertiaryFixed)
        onTertiaryFixedVariant = Qt.color(c.onTertiaryFixedVariant || fallbackColors.onTertiaryFixedVariant)
        error = Qt.color(c.error || fallbackColors.error)
        onError = Qt.color(c.onError || fallbackColors.onError)
        errorContainer = Qt.color(c.errorContainer || fallbackColors.errorContainer)
        onErrorContainer = Qt.color(c.onErrorContainer || fallbackColors.onErrorContainer)
        surface = Qt.color(c.surface || fallbackColors.surface)
        onSurface = Qt.color(c.onSurface || fallbackColors.onSurface)
        surfaceVariant = Qt.color(c.surfaceVariant || fallbackColors.surfaceVariant)
        onSurfaceVariant = Qt.color(c.onSurfaceVariant || fallbackColors.onSurfaceVariant)
        surfaceDim = Qt.color(c.surfaceDim || fallbackColors.surfaceDim)
        surfaceBright = Qt.color(c.surfaceBright || fallbackColors.surfaceBright)
        surfaceContainerLowest = Qt.color(c.surfaceContainerLowest || fallbackColors.surfaceContainerLowest)
        surfaceContainerLow = Qt.color(c.surfaceContainerLow || fallbackColors.surfaceContainerLow)
        surfaceContainer = Qt.color(c.surfaceContainer || fallbackColors.surfaceContainer)
        surfaceContainerHigh = Qt.color(c.surfaceContainerHigh || fallbackColors.surfaceContainerHigh)
        surfaceContainerHighest = Qt.color(c.surfaceContainerHighest || fallbackColors.surfaceContainerHighest)
        inverseSurface = Qt.color(c.inverseSurface || fallbackColors.inverseSurface)
        inverseOnSurface = Qt.color(c.inverseOnSurface || fallbackColors.inverseOnSurface)
        background = Qt.color(c.background || fallbackColors.background)
        onBackground = Qt.color(c.onBackground || fallbackColors.onBackground)
        outline = Qt.color(c.outline || fallbackColors.outline)
        outlineVariant = Qt.color(c.outlineVariant || fallbackColors.outlineVariant)
        shadow = Qt.color(c.shadow || fallbackColors.shadow)
        scrim = Qt.color(c.scrim || fallbackColors.scrim)
        sourceColor = Qt.color(c.sourceColor || fallbackColors.sourceColor)
    }

    function reload() {
        fileView.reload()
    }
}
