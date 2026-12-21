import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "."
import "components"

Flickable {
    id: home
    objectName: "homePage"
    clip: true; contentWidth: width; contentHeight: page.implicitHeight + 72
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
    signal navigate(int tab)
    signal loadExample()
    signal query()
    signal openImage()
    signal restore()
    signal parameters()
    signal help()
    property bool idle: true
    readonly property var observation: app.map.observation
    readonly property bool hasScene: app.map.imageWidth > 0
    function reveal(control) {
        var p=control.mapToItem(contentItem,0,0)
        if(p.y<contentY)contentY=Math.max(0,p.y-16)
        else if(p.y+control.height>contentY+height)contentY=Math.min(contentHeight-height,p.y+control.height-height+16)
    }
    component Label: Text { font.family: "Microsoft YaHei UI"; font.pixelSize: 13; color: Theme.textPrimary }
    component Entry: Button {
        id: entry
        required property string glyph
        property string subtitle: ""
        implicitHeight: 57; hoverEnabled: true
        Accessible.name: text; Accessible.description: subtitle
        onActiveFocusChanged: if(activeFocus)home.reveal(this)
        background: Rectangle { radius: 8; color: entry.down ? "#e8e8eb" : entry.hovered ? "#f4f4f5" : "transparent"; border.width: entry.visualFocus ? 2 : 0; border.color: Theme.accent }
        contentItem: RowLayout {
            spacing: 15
            ModuleIcon { Layout.leftMargin: 10; width: 23; height: 23; glyph: entry.glyph; ink: Theme.textPrimary }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 5
                Label { text: entry.text; font.pixelSize: 14 }
                Label { text: entry.subtitle; color: Theme.textSecondary; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideRight }
            }
            Label { text: "›"; font.pixelSize: 20; color: Theme.textMuted; Layout.rightMargin: 10 }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    ColumnLayout {
        id: page
        width: Math.min(1240,home.width-80); anchors.horizontalCenter: parent.horizontalCenter
        y: 36; spacing: 28
        RowLayout {
            Layout.fillWidth: true; spacing: 20
            ColumnLayout {
                spacing: 10
                Label { text: "观测总览"; font.pixelSize: 32; font.bold: true }
                Label { text: "帕米尔高原 · 从每一期影像，认识冰湖的变化。"; color: Theme.textSecondary; font.pixelSize: 13 }
            }
            Item { Layout.fillWidth: true }
            StyledButton { objectName: "homeQueryButton"; text: "区域检索"; glyph: "\ue721"; implicitHeight: 40; onClicked: home.query() }
            StyledButton { objectName: "homeExampleButton"; text: "载入实测示例"; glyph: "\ue8b7"; variant: "primary"; implicitHeight: 40; enabled: home.idle; onClicked: home.loadExample() }
        }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 118; color: "white"; radius: 16; border.color: Theme.divider
            RowLayout {
                anchors.fill: parent; anchors.topMargin: 22; anchors.bottomMargin: 22; spacing: 0
                Repeater {
                    model: [
                        {label:"当前提取水体",value:home.observation.lakeCount===undefined?"—":String(home.observation.lakeCount),unit:"个"},
                        {label:"已载入观测",value:app.series.points.length?String(app.series.points.length):"—",unit:"期"},
                        {label:"窗口水体总面积",value:home.observation.areaKm2!==undefined&&isFinite(home.observation.areaKm2)?Number(home.observation.areaKm2).toFixed(4):"—",unit:"km²"},
                        {label:"风险研判状态",value:"待评估",unit:""}
                    ]
                    Item {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true
                        Rectangle { visible: index>0; width: 1; height: 54; anchors.verticalCenter: parent.verticalCenter; color: Theme.divider }
                        Column {
                            x: 26; anchors.verticalCenter: parent.verticalCenter; spacing: 9
                            Label { text: modelData.label; color: Theme.textSecondary; font.pixelSize: 12 }
                            Row {
                                spacing: 7
                                Label { text: modelData.value; font.pixelSize: index===3?24:32; font.family: index===3?"Microsoft YaHei UI":"Segoe UI Semibold"; color: index===3?Theme.warning:Theme.textPrimary }
                                Label { text: modelData.unit; font.pixelSize: 11; color: Theme.textSecondary; anchors.bottom: parent.bottom; anchors.bottomMargin: 5 }
                            }
                        }
                    }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 24
            Rectangle {
                Layout.fillWidth: true; Layout.preferredWidth: 740; implicitHeight: 452
                color: "white"; radius: 16; border.color: Theme.divider
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 22; spacing: 16
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: "当前观测"; font.pixelSize: 17; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Label { text: home.hasScene?home.observation.date||"本地影像":"尚未载入"; font.family: "Segoe UI"; color: Theme.textSecondary; font.pixelSize: 12 }
                    }
                    Rectangle {
                        Layout.fillWidth: true; Layout.preferredHeight: 250; radius: 10; color: "#f3f3f5"; clip: true
                        Image { anchors.fill: parent; visible: home.hasScene; source: home.hasScene?app.map.imageUrl:""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Column {
                            visible: !home.hasScene; anchors.centerIn: parent; spacing: 14
                            ModuleIcon { anchors.horizontalCenter: parent.horizontalCenter; glyph: "\ue774"; ink: "#85858c"; width: 36; height: 36 }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: "从一景影像开始"; font.pixelSize: 16 }
                            Label { text: "载入实测示例，或导入本地影像"; color: Theme.textSecondary; font.pixelSize: 12 }
                        }
                        Rectangle {
                            visible: home.hasScene; anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12; height: 25; width: composite.implicitWidth+20; radius: 6; color: "#d9222226"
                            Label { id: composite; anchors.centerIn: parent; text: home.observation.composite||"观测影像"; font.pixelSize: 10; color: "white" }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 20
                        Column {
                            spacing: 6
                            Label { text: "数据来源"; color: Theme.textSecondary; font.pixelSize: 11 }
                            Label { text: home.hasScene?(home.observation.source||"本地影像"):"—"; font.pixelSize: 12; width: Math.min(300,home.width*0.24); elide: Text.ElideRight }
                        }
                        Item { Layout.fillWidth: true }
                        Column {
                            spacing: 6
                            Label { text: "有效像元"; color: Theme.textSecondary; font.pixelSize: 11 }
                            Label { text: home.observation.validFrac!==undefined&&isFinite(home.observation.validFrac)?(home.observation.validFrac*100).toFixed(1)+"%":"—"; font.pixelSize: 14 }
                        }
                    }
                    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.divider }
                    RowLayout {
                        Layout.fillWidth: true
                        Label { Layout.fillWidth: true; text: "当前景提取结果 · 需结合影像质量复核"; font.pixelSize: 11; color: Theme.textSecondary; elide: Text.ElideRight }
                        StyledButton { objectName: "homeCurrentButton"; text: home.hasScene?"进入观测分析  →":"载入实测示例  →"; variant: "ghost"; implicitHeight: 36; enabled: home.idle; onClicked: home.hasScene?home.navigate(1):home.loadExample() }
                    }
                }
            }
            Rectangle {
                Layout.preferredWidth: home.width<1200?330:376; implicitHeight: 452
                color: "white"; radius: 16; border.color: Theme.divider
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 22; spacing: 6
                    RowLayout {
                        Layout.fillWidth: true; Layout.bottomMargin: 12
                        Label { text: "分析工具"; font.pixelSize: 17; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Label { text: "6 项工具"; font.pixelSize: 11; color: Theme.textSecondary }
                    }
                    Entry { objectName: "homeObservationEntry"; Layout.fillWidth: true; text: "卫星影像"; subtitle: "观测影像与提取轮廓"; glyph: "\ue774"; onClicked: home.navigate(1) }
                    Entry { objectName: "homeLakeEntry"; Layout.fillWidth: true; text: "水体档案"; subtitle: "当前景的水体与属性"; glyph: "\ue8a5"; onClicked: home.navigate(1) }
                    Entry { objectName: "homeSeriesEntry"; Layout.fillWidth: true; text: "面积时序"; subtitle: "固定窗口内的面积变化"; glyph: "\ue9d2"; onClicked: home.navigate(0) }
                    Entry { objectName: "homeTerrainEntry"; Layout.fillWidth: true; text: "三维地形"; subtitle: "地形叠加与逐期回放"; glyph: "\ue7c1"; onClicked: home.navigate(2) }
                    Entry { objectName: "homeExtractEntry"; Layout.fillWidth: true; text: "水体提取"; subtitle: "本地影像与提取参数"; glyph: "\ue81e"; onClicked: home.parameters() }
                    Entry { objectName: "homeRangeEntry"; Layout.fillWidth: true; text: "区域检索"; subtitle: "按经纬度与年份检索"; glyph: "\ue707"; onClicked: home.query() }
                }
            }
        }
        RowLayout {
            Layout.fillWidth: true; spacing: 12
            Label { text: "工作空间"; font.pixelSize: 12; color: Theme.textSecondary; Layout.rightMargin: 8 }
            StyledButton { objectName: "homeOpenButton"; text: "导入影像"; glyph: "\ue8b7"; variant: "ghost"; implicitHeight: 40; enabled: home.idle; onActiveFocusChanged: if(activeFocus)home.reveal(this); onClicked: home.openImage() }
            StyledButton { objectName: "homeRestoreButton"; text: "恢复上次检索"; glyph: "\ue81c"; variant: "ghost"; implicitHeight: 40; enabled: home.idle; onActiveFocusChanged: if(activeFocus)home.reveal(this); onClicked: home.restore() }
            StyledButton { objectName: "homeHelpButton"; text: "数据说明"; glyph: "\ue897"; variant: "ghost"; implicitHeight: 40; onActiveFocusChanged: if(activeFocus)home.reveal(this); onClicked: home.help() }
            Item { Layout.fillWidth: true }
            Label { text: "SENTINEL-2  /  GLO-30"; font.pixelSize: 10; font.family: "Segoe UI"; font.letterSpacing: 0.6; color: Theme.textSecondary }
        }
        Label { Layout.fillWidth: true; text: "统计来自当前载入数据。窗口总面积不等于单湖连续档案；三维展示地形与观测轮廓。"; wrapMode: Text.Wrap; font.pixelSize: 11; color: Theme.textSecondary }
    }
}
