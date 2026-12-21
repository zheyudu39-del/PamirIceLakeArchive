pragma Singleton
import QtQuick

// Neutral surfaces and typography. Scientific risk colors remain controller-owned.
QtObject {
    readonly property color windowBg: "#f6f6f7"
    readonly property color panelBg: "#ffffff"
    readonly property color panelBorder: "#e1e1e4"
    readonly property color mapBg: "#17181b"
    readonly property color footerBg: "#f7f7f8"
    readonly property color textPrimary: "#202124"
    readonly property color textSecondary: "#626269"
    readonly property color textMuted: "#727279"
    readonly property color textOnAccent: "#ffffff"
    readonly property color accent: "#29292d"
    readonly property color accentHover: "#424248"
    readonly property color accentPressed: "#141416"
    readonly property color accentSoft: "#eeeeef"
    readonly property color danger: "#b42326"
    readonly property color dangerSoft: "#fceeee"
    readonly property color success: "#256d43"
    readonly property color successSoft: "#eef7f1"
    readonly property color warning: "#8a571b"
    readonly property color warningSoft: "#faf4e9"
    readonly property color fieldBg: "#ffffff"
    readonly property color fieldBorder: "#d9d9dd"
    readonly property color fieldBorderFocus: "#29292d"
    readonly property color divider: "#eaeaec"
    readonly property int gapXs: 4
    readonly property int gapSm: 8
    readonly property int gapMd: 12
    readonly property int gapLg: 16
    readonly property int gapXl: 24
    readonly property int radiusSm: 7
    readonly property int radiusMd: 10
    readonly property int radiusLg: 16
    readonly property int fontCaption: 11
    readonly property int fontBody: 13
    readonly property int fontLabel: 13
    readonly property int fontSection: 14
    readonly property int fontTitle: 18
    readonly property int controlHeight: 34
    readonly property int panelWidth: 248
}
