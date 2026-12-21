import QtQuick
import QtQuick.Controls.Basic
import ".."
CheckBox {
    id: control
    implicitHeight: 30
    leftPadding: 0; rightPadding: 0; spacing: 10
    font.family: "Microsoft YaHei UI"; font.pixelSize: 12
    hoverEnabled: true
    indicator: Rectangle {
        x: 0; y: (control.height - height)/2; width: 16; height: 16; radius: 4
        color: control.checked && control.enabled ? Theme.accent : Theme.panelBg
        border.width: control.visualFocus ? 2 : 1
        border.color: control.checked && control.enabled ? Theme.accent : Theme.fieldBorder
        Text { anchors.centerIn: parent; text: "\uE73E"; font.family: "Segoe MDL2 Assets"; font.pixelSize: 10; color: control.enabled ? "white" : Theme.textMuted; visible: control.checked }
    }
    contentItem: Text {
        text: control.text; font: control.font
        color: control.enabled ? Theme.textPrimary : Theme.textMuted
        leftPadding: 26; verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle { radius: 4; color: control.hovered ? Theme.accentSoft : "transparent" }
    HoverHandler { cursorShape: control.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
