import QtQuick
import QtQuick.Controls.Basic
import ".."
Button {
    id: control
    property string variant: "secondary"
    property bool compact: false
    property string glyph: ""
    property string hint: ""
    readonly property bool isPrimary: variant === "primary"
    readonly property bool isGhost: variant === "ghost"
    implicitHeight: compact ? 28 : Theme.controlHeight
    implicitWidth: Math.max(compact ? 56 : 80, measure.implicitWidth + (compact ? 16 : 24) + (glyph !== "" ? 22 : 0))
    padding: 0
    hoverEnabled: true
    font.family: "Microsoft YaHei UI"
    font.pixelSize: compact ? 12 : Theme.fontBody
    font.bold: isPrimary
    Accessible.name: text
    Accessible.description: hint
    ToolTip.text: hint
    ToolTip.visible: hovered && hint !== ""
    ToolTip.delay: 550
    Text { id: measure; visible: false; font: control.font; text: control.text }
    contentItem: Item {
        Row {
            anchors.centerIn: parent; spacing: 6
            ModuleIcon {
                glyph: control.glyph; visible: glyph !== ""; width: 15; height: 15
                ink: !control.enabled ? Theme.textMuted : control.isPrimary ? "white" : Theme.accent
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                text: control.text; font: control.font
                color: !control.enabled ? Theme.textMuted : control.isPrimary ? "white" : Theme.textPrimary
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    background: Rectangle {
        radius: Theme.radiusSm
        color: !control.enabled ? "#f1f1f3"
               : control.isPrimary ? (control.down ? Theme.accentPressed : control.hovered ? Theme.accentHover : Theme.accent)
               : control.down ? "#e4e4e7" : control.hovered ? Theme.accentSoft : control.isGhost ? "transparent" : Theme.panelBg
        border.width: control.visualFocus ? 2 : (control.isPrimary || control.isGhost ? 0 : 1)
        border.color: control.visualFocus ? Theme.accent : control.hovered ? "#a9a9b0" : Theme.fieldBorder
        Behavior on color { ColorAnimation { duration: 100 } }
        Rectangle {
            anchors.fill: parent; anchors.margins: -3
            radius: parent.radius + 3; color: "transparent"
            border.color: Theme.accent; border.width: 1
            visible: control.visualFocus
        }
    }
    HoverHandler { cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
