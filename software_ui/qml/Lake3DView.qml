import QtQuick
import PamirTerrain 1.0
import "."
Item {
    id: root
    function resetCamera() { terrain.resetView() }
    TerrainCanvas {
        id: terrain
        objectName: "terrainCanvas"
        anchors.fill: parent
        visible: app.lake3d.ready
        controller: app.lake3d
    }
    Text {
        anchors.centerIn: parent
        visible: !app.lake3d.ready
        width: Math.min(parent.width-40,560)
        wrapMode: Text.Wrap
        horizontalAlignment: Text.AlignHCenter
        text: "检索时序后点击“生成地形”，查看逐期水体轮廓。\n也可在列表选湖，载入周围地形。首次读取需要联网，成功后自动缓存。"
        color: Theme.textSecondary
        font.pixelSize: 14
    }
    MouseArea {
        anchors.fill: parent
        enabled: app.lake3d.ready
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real lastX: 0
        property real lastY: 0
        onPressed: mouse => { lastX=mouse.x; lastY=mouse.y }
        onPositionChanged: mouse => {
            if (pressed) {
                terrain.rotate(mouse.x-lastX,mouse.y-lastY)
                lastX=mouse.x; lastY=mouse.y
            }
        }
        onWheel: wheel => terrain.zoomBy(wheel.angleDelta.y)
    }
}
