import QtQuick
import QtQuick.Shapes
import QtQuick.Controls
import "components"

Rectangle {
    id: satellite
    objectName: "satelliteView"
    property bool polygonsVisible: true
    color: "#15202b"
    clip: true
    onWidthChanged: app.satellite.setViewport(width, height)
    onHeightChanged: app.satellite.setViewport(width, height)
    onVisibleChanged: app.satellite.setActive(visible)
    Component.onCompleted: {
        app.satellite.setViewport(width, height)
        app.satellite.setActive(visible)
    }
    Component.onDestruction: app.satellite.close()
    Repeater {
        model: app.satellite.tiles
        delegate: Image {
            x: modelData.x; y: modelData.y
            width: 256; height: 256
            source: modelData.url
            asynchronous: true
            cache: false
        }
    }
    Repeater {
        model: app.satellite.polygons
        delegate: Shape {
            visible: satellite.polygonsVisible
            anchors.fill: parent
            antialiasing: true
            ShapePath {
                strokeColor: modelData.color
                strokeWidth: modelData.highlighted ? 3 : 1.5
                fillColor: "transparent"
                PathPolyline { path: modelData.rings.map(p => Qt.point(p[0], p[1])) }
            }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real lastX: 0
        property real lastY: 0
        property real dragDistance: 0
        onPressed: mouse => { lastX = mouse.x; lastY = mouse.y; dragDistance = 0 }
        onPositionChanged: mouse => {
            if (pressed) {
                var dx = mouse.x - lastX, dy = mouse.y - lastY;
                dragDistance += Math.abs(dx) + Math.abs(dy);
                app.satellite.pan(dx, dy);
                lastX = mouse.x; lastY = mouse.y;
            }
            app.satellite.hover(mouse.x, mouse.y);
        }
        onReleased: mouse => { if (dragDistance < 5) app.satellite.selectAt(mouse.x, mouse.y) }
        onWheel: wheel => app.satellite.zoomAt(wheel.angleDelta.y > 0 ? 1 : -1, wheel.x, wheel.y)
    }
    Column {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 6
        StyledButton { compact: true; text: "+"; width: 40; onClicked: app.satellite.zoomAt(1, satellite.width / 2, satellite.height / 2) }
        StyledButton { compact: true; text: "−"; width: 40; onClicked: app.satellite.zoomAt(-1, satellite.width / 2, satellite.height / 2) }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        anchors.rightMargin: 64
        height: notice.implicitHeight + 16
        color: "#dc172332"
        radius: 5
        Text {
            id: notice
            anchors.fill: parent; anchors.margins: 8
            color: "#e4edf5"
            wrapMode: Text.Wrap
            text: app.satellite.status !== "" ? app.satellite.status : app.satellite.note
            font.pixelSize: 12
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: credits.implicitHeight + 12
        color: "#dc172332"
        Text {
            id: credits
            anchors.fill: parent; anchors.margins: 6
            wrapMode: Text.Wrap
            color: "#e4edf5"; font.pixelSize: 11
            text: app.satellite.attribution + " · 缩放 " + app.satellite.zoomLevel
                  + " · 中心经度 " + app.satellite.centerLongitude.toFixed(5)
                  + "°，纬度 " + app.satellite.centerLatitude.toFixed(5) + "°"
        }
    }
}
