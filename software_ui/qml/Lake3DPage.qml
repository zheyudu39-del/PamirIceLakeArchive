import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "."
import "components"
Item {
    id: page
    readonly property var frames: app.lake3d.frames
    readonly property int frameCount: frames.length
    readonly property int currentIndex: app.lake3d.currentIndex
    readonly property var currentFrame: currentIndex >= 0 && currentIndex < frameCount ? frames[currentIndex] : null
    property bool playing: false
    property real playbackRate: 1
    onVisibleChanged: if (!visible) playing = false
    onFramesChanged: playing = false
    Timer {
        objectName: "replayTimer"
        interval: 900 / page.playbackRate
        repeat: true
        running: page.playing && page.visible && page.frameCount > 1
        onTriggered: {
            if (page.currentIndex >= page.frameCount - 1) page.playing = false
            else app.lake3d.setCurrentIndex(page.currentIndex + 1)
        }
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 10; spacing: 6
        Flow {
            Layout.fillWidth: true; Layout.preferredHeight: implicitHeight; spacing: 6
            StyledButton {
                compact: true; objectName: "build3DButton"
                text: app.terrainBusy ? "正在生成…" : "生成地形"
                hint: "将实际观测水体叠加到固定 DEM 地形"
                enabled: !app.terrainBusy; onClicked: app.build3D()
            }
            StyledButton {
                compact: true; objectName: "replayPreviousButton"; text: "上一期"
                enabled: page.currentIndex > 0
                onClicked: { page.playing = false; app.lake3d.setCurrentIndex(page.currentIndex - 1) }
            }
            StyledButton {
                compact: true; objectName: "replayPlayButton"
                text: page.playing ? "暂停" : "播放"; variant: "primary"
                enabled: app.lake3d.ready && page.frameCount > 1
                onClicked: {
                    if (!page.playing && page.currentIndex === page.frameCount - 1) app.lake3d.setCurrentIndex(0)
                    page.playing = !page.playing
                }
            }
            StyledButton {
                compact: true; objectName: "replayNextButton"; text: "下一期"
                enabled: page.currentIndex < page.frameCount - 1
                onClicked: { page.playing = false; app.lake3d.setCurrentIndex(page.currentIndex + 1) }
            }
            StyledCombo {
                objectName: "replaySpeedCombo"; implicitWidth: 80; implicitHeight: 28
                model: ["0.5×", "1×", "2×"]; currentIndex: 1
                Accessible.name: "回放速度"
                onActivated: page.playbackRate = [0.5, 1, 2][currentIndex]
            }
            StyledButton { compact: true; text: "复位视角"; onClicked: terrain.resetCamera() }
        }
        Text {
            objectName: "lake3dSourceLabel"; Layout.fillWidth: true
            text: app.lake3d.levelSource; visible: text !== ""
            wrapMode: Text.Wrap; font.pixelSize: 11; color: Theme.textSecondary
        }
        Text {
            objectName: "lake3dMessageLabel"; Layout.fillWidth: true
            text: app.lake3d.message; visible: text !== ""
            wrapMode: Text.Wrap; font.pixelSize: 11; color: Theme.warning
        }
        Lake3DView {
            id: terrain; objectName: "lake3dView"
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 120
        }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: infoFlow.implicitHeight + 16
            color: Theme.footerBg; radius: 5
            Flow {
                id: infoFlow; x: 10; y: 8; width: parent.width - 20; spacing: 12
                Text { objectName: "lake3dDateLabel"; text: page.currentFrame ? page.currentFrame.date : "—"; font.family: "Segoe UI Semibold"; font.pixelSize: 14; color: Theme.accentPressed }
                Text { objectName: "lake3dAreaLabel"; text: page.currentFrame ? "窗口水体总面积 " + Number(page.currentFrame.areaKm2).toFixed(4) + " km²" : ""; font.pixelSize: 12; color: Theme.textPrimary }
                Text { objectName: "lake3dLevelLabel"; text: page.currentFrame ? (page.currentFrame.hasMask === true ? "蓝色：当期实测水体" : "本期无可用轮廓影像") : ""; font.pixelSize: 11; color: Theme.textSecondary }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 12
            Text { text: page.frameCount ? (page.currentIndex + 1) + " / " + page.frameCount : "尚无观测"; font.pixelSize: 11; color: Theme.textSecondary; Layout.preferredWidth: 42 }
            Slider {
                id: timeline; objectName: "lake3dSlider"
                Layout.fillWidth: true; implicitHeight: 24
                from: 0; to: Math.max(0, page.frameCount - 1); stepSize: 1
                snapMode: Slider.SnapAlways; value: Math.max(0, page.currentIndex)
                enabled: page.frameCount > 1
                Accessible.name: "逐期实测观测时间轴"
                onMoved: { page.playing = false; app.lake3d.setCurrentIndex(Math.round(value)) }
                background: Rectangle {
                    x: timeline.leftPadding; y: timeline.topPadding + timeline.availableHeight / 2 - height / 2
                    width: timeline.availableWidth; height: 4; radius: 2; color: "#d7e5e5"
                    Rectangle { width: timeline.visualPosition * parent.width; height: parent.height; radius: 2; color: Theme.accent }
                }
                handle: Rectangle {
                    x: timeline.leftPadding + timeline.visualPosition * (timeline.availableWidth - width)
                    y: timeline.topPadding + timeline.availableHeight / 2 - height / 2
                    width: 14; height: 14; radius: 7
                    color: timeline.pressed ? Theme.accent : Theme.panelBg
                    border.width: 2; border.color: Theme.accent
                }
            }
        }
        Text {
            objectName: "lake3dScaleLabel"
            text: "拖动旋转 · 滚轮缩放 · 时间轴逐期查看。地形高度为显示而压缩；不推断水深或洪水淹没范围。"
            Layout.fillWidth: true; wrapMode: Text.Wrap; font.pixelSize: 11; color: Theme.textMuted
        }
    }
}
