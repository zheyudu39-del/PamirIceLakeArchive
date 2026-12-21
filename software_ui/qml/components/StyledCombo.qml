import QtQuick
import QtQuick.Controls.Basic
import ".."
ComboBox {
    id: control
    implicitHeight: Theme.controlHeight
    implicitWidth: 160
    leftPadding: 10; rightPadding: 28
    font.family: "Microsoft YaHei UI"; font.pixelSize: 12
    hoverEnabled: true
    contentItem: Text {
        text: control.displayText; font: control.font
        color: control.enabled ? Theme.textPrimary : Theme.textMuted
        verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight
    }
    indicator: Text {
        x: control.width - 22; y: (control.height - height) / 2
        text: "\uE70D"; font.family: "Segoe MDL2 Assets"; font.pixelSize: 10
        color: Theme.textSecondary
    }
    background: Rectangle {
        radius: Theme.radiusSm; color: control.hovered ? "#f6f6f7" : Theme.panelBg
        border.width: control.visualFocus ? 2 : 1
        border.color: control.visualFocus ? Theme.accent : Theme.fieldBorder
    }
    delegate: ItemDelegate {
        required property int index
        required property var modelData
        width: control.width
        implicitHeight: 36
        highlighted: control.highlightedIndex === index
        contentItem: Text { text: modelData; font: control.font; color: Theme.textPrimary; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
        background: Rectangle { color: parent.highlighted ? Theme.accentSoft : Theme.panelBg }
        onClicked: { control.currentIndex = index; control.activated(index); control.popup.close() }
    }
    popup: Popup {
        y: control.height + 4; width: control.width
        implicitHeight: contentItem.implicitHeight + 8
        padding: 4
        contentItem: ListView {
            clip: true; implicitHeight: contentHeight
            model: control.popup.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
        }
        background: Rectangle { color: Theme.panelBg; border.color: Theme.fieldBorder; radius: Theme.radiusSm }
    }
}
