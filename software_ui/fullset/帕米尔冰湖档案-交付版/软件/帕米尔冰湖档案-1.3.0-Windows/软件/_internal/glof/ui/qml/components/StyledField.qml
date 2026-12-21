import QtQuick
import QtQuick.Controls.Basic
import ".."
TextField {
    id: control
    property bool invalid: false
    implicitHeight: Theme.controlHeight
    leftPadding: 10; rightPadding: 10; topPadding: 0; bottomPadding: 0
    verticalAlignment: TextInput.AlignVCenter
    font.family: "Microsoft YaHei UI"; font.pixelSize: Theme.fontBody
    color: Theme.textPrimary
    placeholderTextColor: Theme.textMuted
    selectByMouse: true
    selectionColor: Theme.accent
    selectedTextColor: "white"
    background: Rectangle {
        radius: Theme.radiusSm
        color: control.enabled ? Theme.fieldBg : "#f1f5f5"
        border.width: control.activeFocus ? 2 : 1
        border.color: control.invalid ? Theme.danger : control.activeFocus ? Theme.accent : control.hovered ? "#87a7aa" : Theme.fieldBorder
        Rectangle {
            anchors.fill: parent; anchors.margins: -3; radius: parent.radius + 3
            color: "transparent"; border.width: 3; border.color: Theme.accent
            opacity: control.activeFocus ? 0.1 : 0
            Behavior on opacity { NumberAnimation { duration: 110 } }
        }
    }
}
