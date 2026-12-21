// Professional GIS workbench. Existing controller contracts and tab indices are preserved.
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import "."
import "components"

ApplicationWindow {
    id: window
    objectName: "mainWindow"
    width: 1440; height: 1000
    minimumWidth: 1100; minimumHeight: 700
    visible: true
    title: "喀什冰湖 · 监测与风险研判平台"
    color: Theme.windowBg
    font.family: "Microsoft YaHei UI"
    font.pixelSize: Theme.fontBody
    palette.highlight: Theme.accent
    palette.highlightedText: "white"
    palette.windowText: Theme.textPrimary
    palette.buttonText: Theme.textPrimary
    onClosing: close => { close.accepted = false; app.requestClose(); window.hide() }
    Shortcut { sequence: "Alt+Home"; onActivated: window.homeVisible = true }
    property bool homeVisible: true
    function openWorkspace(tab) { homeVisible = false; bottomBar.currentIndex = tab }
    property string coordText: "WGS 84 · 悬停查看坐标"
    property string pointText: "点选：—"
    property bool showInspector: true
    property bool localOptions: false
    property bool revealParameters: false
    readonly property bool idle: !app.busyExtract && !app.busySeries && !app.latestBusy
    readonly property var observation: app.map.observation
    function bounds() { return [Number(x0Field.text), Number(y0Field.text), Number(x1Field.text), Number(y1Field.text)] }
    readonly property string queryProblem: {
        var fields = [x0Field.text, y0Field.text, x1Field.text, y1Field.text]
        if (fields.some(function(v) { return v.trim() === "" || !isFinite(Number(v)) })) return "请填写有效的经纬度。"
        var b = bounds()
        if (b[0] < -180 || b[2] > 180 || b[1] < -90 || b[3] > 90) return "经度范围 ±180°，纬度范围 ±90°。"
        if (b[0] >= b[2] || b[1] >= b[3]) return "西侧需小于东侧，南侧需小于北侧。"
        if (!/^[0-9]{4}$/.test(year0Field.text) || !/^[0-9]{4}$/.test(year1Field.text) || Number(year0Field.text) > Number(year1Field.text)) return "请输入四位年份，起始年不晚于结束年。"
        return ""
    }
    readonly property bool localValid: inputField.text.trim() !== "" && thresholdField.text.trim() !== "" && minAreaField.text.trim() !== ""
        && isFinite(Number(thresholdField.text)) && Number(thresholdField.text) >= -1 && Number(thresholdField.text) <= 1
        && isFinite(Number(minAreaField.text)) && Number(minAreaField.text) >= 0
    function retrieve() {
        homeVisible = false
        if (queryProblem !== "") { showQuery(); return }
        bottomBar.currentIndex = 0
        app.buildSeries(bounds(), parseInt(year0Field.text), parseInt(year1Field.text))
    }
    function extractLocal() {
        homeVisible = false
        if (!localValid) { showParameters(); return }
        mapSourceCombo.currentIndex = 0
        app.extract(inputField.text, Number(thresholdField.text), Number(minAreaField.text))
    }
    function replay() { homeVisible = false; bottomBar.currentIndex = 2; app.build3D() }
    function locateLake() { mapSourceCombo.currentIndex = 1; app.locateSelectedLake() }
    function locateRange() { if (queryProblem !== "") { showQuery(); return }; mapSourceCombo.currentIndex = 1; app.locateSearchArea([x0Field.text, y0Field.text, x1Field.text, y1Field.text]) }
    function showQuery() { homeVisible = false; panelFlick.contentY = querySection.y; x0Field.forceActiveFocus() }
    function showParameters() {
        homeVisible = false
        if (localOptions) panelFlick.contentY = Math.max(0, panelFlick.contentHeight - panelFlick.height)
        else { revealParameters = true; localOptions = true }
    }
    function fitMap() { if (mapSourceCombo.currentIndex === 0) observationMap.fit(); else locateRange() }
    component UiText: Text { font.family: "Microsoft YaHei UI"; font.pixelSize: Theme.fontBody; color: Theme.textPrimary }
    component Divider: Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.divider }
    component Heading: UiText { Layout.fillWidth: true; font.bold: true; font.pixelSize: 12; color: Theme.accentPressed; Layout.topMargin: 12; Layout.bottomMargin: 2 }
    component Caption: UiText { color: Theme.textSecondary; font.pixelSize: 11 }
    component PaneTitle: Rectangle {
        property string text
        Layout.fillWidth: true; implicitHeight: 42; color: Theme.footerBg
        UiText { anchors.verticalCenter: parent.verticalCenter; x: 16; text: parent.text; font.bold: true }
        Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.divider }
    }

    Menu { id: fileMenu
        MenuItem { text: "打开本地影像…"; enabled: window.idle; onTriggered: fileDialog.open() }
        MenuItem { text: "载入实测示例（2025）"; enabled: window.idle; onTriggered: app.loadExample() }
        MenuItem { text: "恢复上次检索"; enabled: window.idle; onTriggered: app.restoreLastSeries() }
        MenuSeparator {}
        MenuItem { text: "退出"; onTriggered: window.close() }
    }
    Menu { id: mapMenu
        MenuItem { text: "观测影像"; onTriggered: mapSourceCombo.currentIndex = 0 }
        MenuItem { text: "公开卫星底图"; onTriggered: mapSourceCombo.currentIndex = 1 }
        MenuItem { text: "定位检索范围"; onTriggered: window.locateRange() }
        MenuItem { text: "定位所选湖泊"; enabled: app.selectedLakeId >= 0; onTriggered: window.locateLake() }
        MenuItem { text: "恢复全图"; onTriggered: window.fitMap() }
    }
    Menu { id: imageMenu
        MenuItem { text: "提取本地影像水体"; enabled: window.idle; onTriggered: window.extractLocal() }
        MenuItem { text: "提取参数"; onTriggered: window.showParameters() }
        MenuItem { text: "刷新最新观测"; enabled: window.idle; onTriggered: app.refreshLatest(window.bounds(), app.latestLookbackDays) }
    }
    Menu { id: analysisMenu
        MenuItem { text: "运行面积时序检索"; enabled: window.idle; onTriggered: window.retrieve() }
        MenuItem { text: "取消检索"; enabled: app.busySeries; onTriggered: app.cancelSeries() }
        MenuItem { text: "生成三维回放"; enabled: !app.terrainBusy; onTriggered: window.replay() }
    }
    Menu { id: viewMenu
        MenuItem { text: "湖泊列表"; onTriggered: window.openWorkspace(1) }
        MenuItem { text: "面积时序"; onTriggered: window.openWorkspace(0) }
        MenuItem { text: "三维回放"; onTriggered: window.openWorkspace(2) }
        MenuItem { text: "观测信息面板"; checkable: true; checked: window.showInspector; onTriggered: window.showInspector = checked }
    }
    Menu { id: helpMenu
        MenuItem { text: "操作说明与数据口径"; onTriggered: helpDialog.open() }
    }
    Dialog {
        id: helpDialog; title: "操作说明与数据口径"; modal: true
        anchors.centerIn: parent; width: Math.min(620, window.width - 80)
        standardButtons: Dialog.Ok
        contentItem: UiText {
            wrapMode: Text.Wrap; lineHeight: 1.6
            text: "1. 先载入首页或左下角的实测示例，或填写检索范围与年份后运行检索。\n2. 湖泊列表显示当前影像的水体提取结果，编号仅在当前景内有效。\n3. 面积时序按当前检索口径显示；固定窗口检索统计窗口内水体总面积，不等于单一湖泊的连续档案。\n4. 三维回放将实测水体轮廓叠加到固定 DEM 地形上，不是洪水演算或溃决预报。\n5. 公开卫星底图用于浏览，观测影像用于分析。真彩色与假彩色按实际波段标注。\n6. 没有数据的项目保留为空，风险未评估不代表安全。\n\n快捷键：Ctrl+O 打开影像；Ctrl+Enter 检索；Ctrl+1/2/3 切换结果页签；Ctrl+L 恢复视图。\n软件版本 1.3.0 · 冰湖观测工作台"
        }
    }
    Shortcut { sequence: "Ctrl+O"; enabled: window.idle; onActivated: fileDialog.open() }
    Shortcut { sequence: "Ctrl+Return"; enabled: window.idle && window.queryProblem === ""; onActivated: window.retrieve() }
    Shortcut { sequence: "Ctrl+1"; onActivated: window.openWorkspace(0) }
    Shortcut { sequence: "Ctrl+2"; onActivated: window.openWorkspace(1) }
    Shortcut { sequence: "Ctrl+3"; onActivated: window.openWorkspace(2) }
    Shortcut { sequence: "Ctrl+L"; onActivated: window.fitMap() }
    Shortcut { sequence: "F1"; onActivated: helpDialog.open() }

    Rectangle {
        id: uiCaptureSurface
        anchors.fill: parent
        color: Theme.windowBg
    ColumnLayout {
        id: workbench
        anchors.fill: parent; anchors.topMargin: 72; anchors.bottomMargin: 28; spacing: 0
        visible: !window.homeVisible
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 32; color: "white"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 16; spacing: 1
                Repeater {
                    model: ["文件", "地图", "影像", "分析", "视图", "帮助"]
                    StyledButton { required property int index; required property string modelData
                        text: modelData; variant: "ghost"; implicitWidth: 66; onClicked: [fileMenu,mapMenu,imageMenu,analysisMenu,viewMenu,helpMenu][index].popup(this, 0, height)
                    }
                }
                Item { Layout.fillWidth: true }
                Caption { text: "Ctrl+O 打开  ·  Ctrl+Enter 检索  ·  F1 帮助" }
            }
            Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.divider }
        }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 52; color: "#fafafa"
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; anchors.topMargin: 8; anchors.bottomMargin: 8; spacing: 6
                StyledButton { text: "打开影像"; glyph: "\ue8b7"; variant: "ghost"; enabled: window.idle; onClicked: fileDialog.open() }
                StyledButton { text: "检索范围"; glyph: "\ue721"; variant: "ghost"; onClicked: window.showQuery() }
                Rectangle { Layout.preferredHeight: 32; implicitWidth: 1; color: Theme.divider }
                StyledButton { text: "水体提取"; glyph: "\ue81e"; variant: "ghost"; enabled: window.idle; onClicked: window.extractLocal() }
                StyledButton { text: "面积时序"; glyph: "\ue9d2"; variant: "ghost"; onClicked: bottomBar.currentIndex = 0 }
                StyledButton { text: "三维回放"; glyph: "\ue7c1"; variant: "ghost"; onClicked: window.replay() }
                Rectangle { Layout.preferredHeight: 32; implicitWidth: 1; color: Theme.divider }
                StyledButton { text: "全图"; glyph: "\ue81d"; variant: "ghost"; compact: true; onClicked: window.fitMap() }
                                StyledButton { objectName: "parameterButton"; text: "参数"; glyph: "\ue713"; variant: "ghost"; compact: true; onClicked: window.showParameters() }
                Item { Layout.fillWidth: true }
                StyledButton { objectName: "toolbarCancelButton"; text: "取消"; visible: app.busySeries; onClicked: app.cancelSeries() }
                StyledButton { objectName: "toolbarRunButton"; text: app.busySeries ? "正在检索…" : "运行检索"; glyph: "\ue72c"; variant: "primary"; enabled: window.idle && window.queryProblem === ""; hint: "运行当前范围的面积时序检索 · Ctrl+Enter"; implicitHeight: 36; onClicked: window.retrieve() }
            }
            Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.panelBorder }
        }
        RowLayout {
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 10; spacing: 8
            Rectangle {
                objectName: "projectPane"
                Layout.preferredWidth: window.width < 1200 ? 230 : 248
                Layout.minimumWidth: 230; Layout.maximumWidth: 248; Layout.fillHeight: true
                color: Theme.panelBg; radius: 10
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    PaneTitle { text: "工作空间" }
                    Flickable {
                        id: panelFlick; objectName: "panelFlick"
                        Layout.fillWidth: true; Layout.fillHeight: true
                        contentWidth: width; contentHeight: panelColumn.implicitHeight + 32
                        onContentHeightChanged: {
                            if (window.revealParameters) {
                                window.revealParameters = false
                                contentY = Math.max(0, contentHeight - height)
                            }
                        }
                        clip: true; boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn; visible: panelFlick.contentHeight > panelFlick.height }
                        ColumnLayout {
                            id: panelColumn; x: 16; y: 8; width: panelFlick.width - 32; spacing: 8
                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 58; radius: 6; color: Theme.accentSoft
                                Column {
                                    anchors.left: parent.left; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                                    UiText { text: "高山冰湖 · 观察窗口"; font.bold: true; font.pixelSize: 12; color: Theme.accentPressed }
                                    Caption { text: "SENTINEL-2  /  WGS 84"; font.pixelSize: 10; font.letterSpacing: 0.6 }
                                }
                            }
                            Heading { text: "01  图层与地形"; Layout.topMargin: 8 }
                            LayerToggle { objectName: "imageLayerToggle"; text: "观测影像"; checked: true; enabled: mapSourceCombo.currentIndex === 0; Layout.fillWidth: true; implicitHeight: 30; onToggled: observationMap.imageryVisible = checked }
                            LayerToggle { id: waterLayer; objectName: "waterLayerToggle"; text: "水体提取结果"; checked: true; Layout.fillWidth: true; implicitHeight: 30; onToggled: observationMap.polygonsVisible = checked }
                            StyledButton { text: "GLO-30 地形"; glyph: "\ue81e"; variant: "ghost"; Layout.fillWidth: true; onClicked: window.replay() }
                            Divider { Layout.topMargin: 8 }
                            Heading { id: querySection; text: "02  检索窗口" }
                            GridLayout {
                                Layout.fillWidth: true; columns: 2; columnSpacing: 8; rowSpacing: 4
                                Caption { text: "西侧经度 °E" }
                                Caption { text: "东侧经度 °E" }
                                StyledField { id: x0Field; objectName: "x0Field"; invalid: window.queryProblem !== ""; text: "77.16"; Layout.fillWidth: true; Layout.preferredWidth: 90; Accessible.name: "西侧经度" }
                                StyledField { id: x1Field; objectName: "x1Field"; invalid: window.queryProblem !== ""; text: "77.22"; Layout.fillWidth: true; Layout.preferredWidth: 90; Accessible.name: "东侧经度" }
                                Caption { text: "南侧纬度 °N"; Layout.topMargin: 6 }
                                Caption { text: "北侧纬度 °N"; Layout.topMargin: 6 }
                                StyledField { id: y0Field; objectName: "y0Field"; invalid: window.queryProblem !== ""; text: "35.65"; Layout.fillWidth: true; Layout.preferredWidth: 90; Accessible.name: "南侧纬度" }
                                StyledField { id: y1Field; objectName: "y1Field"; invalid: window.queryProblem !== ""; text: "35.71"; Layout.fillWidth: true; Layout.preferredWidth: 90; Accessible.name: "北侧纬度" }
                            }
                            Heading { text: "时间范围" }
                            RowLayout {
                                Layout.fillWidth: true; spacing: 6
                                StyledField { id: year0Field; objectName: "year0Field"; invalid: window.queryProblem !== ""; text: "2025"; Layout.fillWidth: true; Layout.preferredWidth: 70; Accessible.name: "起始年份" }
                                Caption { text: "至" }
                                StyledField { id: year1Field; objectName: "year1Field"; invalid: window.queryProblem !== ""; text: "2025"; Layout.fillWidth: true; Layout.preferredWidth: 70; Accessible.name: "结束年份" }
                            }
                            Caption { text: "各年份 6–9 月消融期" }
                            Caption { objectName: "queryValidationLabel"; Layout.fillWidth: true; wrapMode: Text.Wrap; text: window.queryProblem; visible: text !== ""; color: Theme.danger }
                            Heading { text: "分析数据源" }
                            StyledCombo { objectName: "analysisSourceCombo"; Layout.fillWidth: true; model: ["Sentinel-2 L2A · 公开数据"]; enabled: window.idle; onActivated: app.setAnalysisSource("pc") }
                            Caption { objectName: "seriesCostLabel"; Layout.fillWidth: true; wrapMode: Text.Wrap; lineHeight: 1.4; text: "逐期读取、逐期显示。单景可能需要数分钟，可随时取消。" }
                            RowLayout {
                                Layout.fillWidth: true
                                StyledButton { id: seriesButton; objectName: "seriesButton"; text: "检索时序"; Layout.fillWidth: true; enabled: window.idle && window.queryProblem === ""; onClicked: window.retrieve() }
                                StyledButton { objectName: "cancelSeriesButton"; text: "取消"; compact: true; visible: app.busySeries; onClicked: app.cancelSeries() }
                            }
                            StyledButton { id: latestButton; objectName: "latestButton"; text: "刷新最新观测"; Layout.fillWidth: true; enabled: window.idle && window.queryProblem === ""; onClicked: app.refreshLatest(window.bounds(), app.latestLookbackDays) }
                            Divider { Layout.topMargin: 8 }
                            StyledButton { id: localSection; glyph: window.localOptions ? "\ue70e" : "\ue70d"; text: "本地影像与提取参数"; variant: "ghost"; Layout.fillWidth: true; onClicked: window.localOptions = !window.localOptions }
                            ColumnLayout {
                                visible: window.localOptions; Layout.fillWidth: true; spacing: 8
                                Caption { text: "影像文件" }
                                StyledField { id: inputField; objectName: "inputField"; text: app.defaultInput; Layout.fillWidth: true; placeholderText: "选择或粘贴影像路径" }
                                StyledButton { id: browseButton; objectName: "browseButton"; text: "浏览…"; Layout.fillWidth: true; enabled: window.idle; onClicked: fileDialog.open() }
                                Caption { text: "NDWI 阈值 / 最小面积 km²" }
                                RowLayout {
                                    Layout.fillWidth: true
                                    StyledField { id: thresholdField; objectName: "thresholdField"; text: "0.15"; Layout.fillWidth: true; Layout.preferredWidth: 70; Accessible.name: "NDWI 阈值" }
                                    StyledField { id: minAreaField; objectName: "minAreaField"; text: "0.005"; Layout.fillWidth: true; Layout.preferredWidth: 70; Accessible.name: "最小面积平方千米" }
                                }
                                StyledButton { id: extractButton; objectName: "extractButton"; text: "提取湖泊"; Layout.fillWidth: true; enabled: window.idle; onClicked: window.extractLocal() }
                                Caption { Layout.fillWidth: true; wrapMode: Text.Wrap; text: window.localValid ? "仅用于本地提取；无符合条件的水体时，结果可为 0 个。" : "请选择影像，NDWI 填写 −1 至 1，最小面积不小于 0。"; color: window.localValid ? Theme.textSecondary : Theme.danger }
                            }
                        }
                    }
                    Divider {}
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.margins: 12; spacing: 6
                        Caption { text: app.series.points.length > 0 ? "已载入 " + app.series.points.length + " 期实测观测" : "从本地实测示例开始" }
                        RowLayout {
                            Layout.fillWidth: true; spacing: 4
                            StyledButton { objectName: "exampleButton"; text: "实测示例 2025"; hint: "载入随程序附带的真实 Sentinel-2 观测"; compact: true; Layout.fillWidth: true; enabled: window.idle; onClicked: { mapSourceCombo.currentIndex = 0; app.loadExample() } }
                            StyledButton { objectName: "restoreSeriesButton"; text: "恢复记录"; compact: true; enabled: window.idle; onClicked: { mapSourceCombo.currentIndex = 0; app.restoreLastSeries() } }
                        }
                    }
                }
            }
            ColumnLayout {
                id: centerPane; objectName: "centerPane"
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumWidth: 590; spacing: 6
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 40; color: Theme.panelBg; radius: Theme.radiusSm
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 6
                        StyledCombo { id: mapSourceCombo; objectName: "mapSourceCombo"; implicitWidth: 146; implicitHeight: 30; model: ["观测影像 · 2D", "公开卫星底图"]; currentIndex: app.startSatellite ? 1 : 0 }
                        StyledCombo { objectName: "satelliteSourceCombo"; visible: mapSourceCombo.currentIndex === 1; implicitWidth: 140; implicitHeight: 30; model: ["Esri 高清影像", "NASA 每日影像"]; currentIndex: app.satellite.sourceIndex; onActivated: app.satellite.setSource(currentIndex) }
                        StyledButton { text: "地形视图"; compact: true; variant: "ghost"; visible: mapSourceCombo.currentIndex === 0; onClicked: window.replay() }
                        Item { Layout.fillWidth: true }
                        StyledButton { objectName: "locateSearchAreaButton"; text: "定位范围"; compact: true; onClicked: window.locateRange() }
                        StyledButton { text: "重试"; compact: true; visible: mapSourceCombo.currentIndex === 1; onClicked: app.satellite.retry() }
                    }
                }
                Item {
                    Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 70
                    MapView { id: observationMap; anchors.fill: parent; radius: 0; visible: mapSourceCombo.currentIndex === 0 }
                    Loader { objectName: "satelliteLoader"; anchors.fill: parent; active: mapSourceCombo.currentIndex === 1; source: active ? "SatelliteView.qml" : ""; onLoaded: item.polygonsVisible = Qt.binding(function() { return waterLayer.checked }) }
                    Rectangle {
                        visible: mapSourceCombo.currentIndex === 0 && app.map.imageWidth > 0
                        x: 16; y: 16; width: sceneBadge.implicitWidth + 24; height: 34; color: "#f4ffffff"; radius: 6
                        UiText { id: sceneBadge; anchors.centerIn: parent; font.pixelSize: 11; color: Theme.accentPressed; text: (window.observation.date || "本地影像") + "    " + (window.observation.composite || "") }
                    }
                    Column {
                        anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 16; spacing: 6
                        visible: mapSourceCombo.currentIndex === 0 && app.map.imageWidth > 0
                        StyledButton { objectName: "mapZoomInButton"; text: "+"; hint: "放大影像 · 也可滚动鼠标滚轮"; implicitWidth: 36; onClicked: observationMap.zoomAt(1.25, observationMap.imageWidth / 2, observationMap.imageHeight / 2) }
                        StyledButton { objectName: "mapZoomOutButton"; text: "−"; hint: "缩小影像"; implicitWidth: 36; onClicked: observationMap.zoomAt(0.8, observationMap.imageWidth / 2, observationMap.imageHeight / 2) }
                        StyledButton { objectName: "mapFitButton"; text: "全图"; hint: "恢复视图 · Ctrl+L"; compact: true; implicitWidth: 36; onClicked: observationMap.fit() }
                    }
                    Rectangle {
                        visible: mapSourceCombo.currentIndex === 0 && app.map.imageWidth > 0
                        anchors.right: parent.right; anchors.bottom: parent.bottom; implicitWidth: sourceCredit.implicitWidth + 16; height: 24; color: "#bb182832"
                        UiText { id: sourceCredit; anchors.centerIn: parent; font.pixelSize: 10; color: "white"; text: window.observation.source === "本地影像" ? "本地影像 · 来源以文件为准" : "Copernicus Sentinel data / Microsoft Planetary Computer" }
                    }
                }
                Rectangle {
                    objectName: "resultDock"
                    Layout.fillWidth: true
                    Layout.preferredHeight: bottomBar.currentIndex === 2 ? Math.max(400, centerPane.height * 0.73) : (bottomBar.currentIndex === 0 ? Math.min(340, centerPane.height * 0.5) : Math.max(254, Math.min(332, centerPane.height * 0.4)))
                    color: Theme.panelBg; radius: 10
                    ColumnLayout {
                        anchors.fill: parent; spacing: 0
                TabBar {
                    id: bottomBar
                    objectName: "bottomBar"
                    Layout.fillWidth: true
                    currentIndex: 1

                    background: Rectangle {
                        color: Theme.panelBg
                        // 底部细线，和内容区分开
                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: Theme.divider
                        }
                    }

                    // 页签带 objectName：冒烟需要真实点击切页后再驱动表格联动
                    TabButton {
                        objectName: "tabSeries"
                        text: "面积时序  " + app.series.points.length
                        implicitHeight: 38
                        width: 120
                        implicitWidth: 120

                        contentItem: Text {
                            text: parent.text
                            font.pixelSize: Theme.fontBody
                            font.bold: parent.checked
                            color: parent.checked ? Theme.accent : Theme.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 4; color: parent.checked ? Theme.accentSoft : "transparent"
                            // 选中指示条：底部 2px 强调色
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width * (parent.parent.checked ? 0.62 : 0)
                                height: 3
                                radius: 1
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 140 } }
                            }
                        }
                    }
                    TabButton {
                        objectName: "tabTable"
                        text: "湖泊列表"
                        implicitHeight: 38
                        width: 120
                        implicitWidth: 120

                        contentItem: Text {
                            text: parent.text
                            font.pixelSize: Theme.fontBody
                            font.bold: parent.checked
                            color: parent.checked ? Theme.accent : Theme.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 4; color: parent.checked ? Theme.accentSoft : "transparent"
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width * (parent.parent.checked ? 0.62 : 0)
                                height: 3
                                radius: 1
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 140 } }
                            }
                        }
                    }
                    TabButton {
                        objectName: "tabLake3D"
                        text: "三维回放"
                        implicitHeight: 38
                        width: 120
                        implicitWidth: 120

                        contentItem: Text {
                            text: parent.text
                            font.pixelSize: Theme.fontBody
                            font.bold: parent.checked
                            color: parent.checked ? Theme.accent : Theme.textSecondary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            radius: 4; color: parent.checked ? Theme.accentSoft : "transparent"
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width * (parent.parent.checked ? 0.62 : 0)
                                height: 3
                                radius: 1
                                color: Theme.accent
                                Behavior on width { NumberAnimation { duration: 140 } }
                            }
                        }
                    }
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: bottomBar.currentIndex

                    ColumnLayout {
                        spacing: 4
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.margins: 8
                            StyledButton {
                                objectName: "seriesRunVisibleButton"
                                text: app.busySeries ? "正在检索…" : "检索时序"
                                variant: "primary"
                                enabled: !app.busySeries && !app.busyExtract && !app.latestBusy
                                onClicked: {
                                    bottomBar.currentIndex = 0
                                    window.retrieve()
                                }
                            }
                            StyledButton {
                                objectName: "seriesCancelVisibleButton"
                                text: "取消"
                                visible: app.busySeries
                                onClicked: app.cancelSeries()
                            }
                            Text {
                                objectName: "seriesStatusText"
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                text: app.seriesStatus
                                color: Theme.textSecondary
                                font.pixelSize: Theme.fontCaption
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            Layout.leftMargin: 8
                            Layout.rightMargin: 8
                            visible: app.seriesWarning !== ""
                            text: app.seriesWarning
                            wrapMode: Text.Wrap
                            color: Theme.danger
                            font.pixelSize: Theme.fontCaption
                        }
                        SeriesChart {
                            id: observationChart
                            objectName: "seriesChart"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                        }
                    }
                    LakeTable {
                        id: table
                        objectName: "lakeTable"
                        showDetails: false
                        onRetrieveRequested: {
                            window.retrieve()
                        }
                        onOpenRequested: { fileDialog.extractOnOpen = true; fileDialog.open() }
                        onLocateRequested: { mapSourceCombo.currentIndex = 1; app.locateSelectedLake() }
                        onReplayRequested: { bottomBar.currentIndex = 2; app.build3D() }
                    }
                    Lake3DPage { id: replayPage; objectName: "lake3dPage" }
                }

                    }
                }
            }
            Rectangle {
                objectName: "observationPane"; visible: window.showInspector
                Layout.preferredWidth: window.width < 1200 ? 222 : 246
                Layout.minimumWidth: 222; Layout.maximumWidth: 246; Layout.fillHeight: true
                color: Theme.panelBg; radius: 10
                ColumnLayout {
                    anchors.fill: parent; spacing: 0
                    PaneTitle { text: "当前观测" }
                    Flickable {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        contentHeight: inspectorColumn.implicitHeight + 36; contentWidth: width
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                        ColumnLayout {
                            id: inspectorColumn; x: 18; y: 20; width: parent.width - 36; spacing: 12
                            Caption { text: "影像日期" }
                            UiText { objectName: "observationDate"; text: window.observation.date || "—"; font.pixelSize: 24; font.family: "Segoe UI Semibold"; color: Theme.accentPressed }
                            Caption { Layout.fillWidth: true; wrapMode: Text.Wrap; lineHeight: 1.4; text: window.observation.source || "尚未载入分析影像" }
                            Caption { Layout.fillWidth: true; wrapMode: Text.Wrap; visible: mapSourceCombo.currentIndex === 1; text: "当前地图为浏览底图；以下为最近载入的分析观测。" }
                            Divider { Layout.topMargin: 8; Layout.bottomMargin: 8 }
                            Caption { text: window.observation.areaLabel || "窗口水体总面积" }
                            RowLayout {
                                UiText { objectName: "observationArea"; text: window.observation.areaKm2 !== undefined && isFinite(window.observation.areaKm2) ? Number(window.observation.areaKm2).toFixed(4) : "—"; font.pixelSize: 30; font.family: "Segoe UI Semibold"; color: Theme.accent }
                                Caption { text: "km²"; Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 5 }
                            }
                            Caption { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "当前窗口 · 当前观测的提取结果" }
                            RowLayout { Layout.fillWidth: true; Caption { text: "整景云量" } Item { Layout.fillWidth: true } UiText { text: window.observation.cloud !== undefined && isFinite(window.observation.cloud) ? Number(window.observation.cloud).toFixed(2) + "%" : "—"; font.pixelSize: 12 } }
                            RowLayout { Layout.fillWidth: true; Caption { text: "有效像元占比" } Item { Layout.fillWidth: true } UiText { text: window.observation.validFrac !== undefined && isFinite(window.observation.validFrac) ? (window.observation.validFrac * 100).toFixed(1) + "%" : "—"; font.pixelSize: 12 } }
                            RowLayout { Layout.fillWidth: true; Caption { text: "提取水体" } Item { Layout.fillWidth: true } UiText { text: window.observation.lakeCount === undefined ? "—" : window.observation.lakeCount + " 个"; font.pixelSize: 12 } }
                            Divider { Layout.topMargin: 12; Layout.bottomMargin: 8 }
                            Caption { text: "对象检查器" }
                            UiText { objectName: "selectedObjectLabel"; text: app.selectedLakeId >= 0 ? "水体 " + app.selectedLakeId : "未选择水体"; font.bold: true; font.pixelSize: 15 }
                            StyledButton { objectName: "locateSelectedLakeButton"; text: "定位所选对象"; hint: "在公开卫星底图中定位；右侧保留当前分析观测"; glyph: "\ue81d"; Layout.fillWidth: true; enabled: app.selectedLakeId >= 0; onClicked: window.locateLake() }
                            UiText { Layout.fillWidth: true; wrapMode: Text.Wrap; text: app.selectedLakeLabel; visible: text !== ""; font.pixelSize: 12 }
                            Caption { text: "风险评估状态"; Layout.topMargin: 6 }
                            UiText { objectName: "inspectorRisk"; Layout.fillWidth: true; wrapMode: Text.Wrap; lineHeight: 1.5; font.pixelSize: 12; text: app.selectedLakeRisk || "待评估"; color: Theme.textSecondary }
                            Text { Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.RichText; text: table.detailText; visible: app.selectedLakeId >= 0; font.pixelSize: 11; color: Theme.textSecondary }
                            Caption { Layout.fillWidth: true; wrapMode: Text.Wrap; lineHeight: 1.6; text: "当前期编号用于查看提取结果。资料不足时，不据此作出安全结论。" }
                            Divider { Layout.topMargin: 12 }
                            Heading { text: "最新观测任务" }
                    Rectangle {
                        Layout.fillWidth: true
                        visible: app.latestBusy
                        implicitHeight: latestLoadingCol.implicitHeight + 16
                        radius: Theme.radiusSm
                        color: Theme.accentSoft
                        border.width: 1
                        border.color: Theme.panelBorder

                        ColumnLayout {
                            id: latestLoadingCol
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6

                            RowLayout {
                                spacing: Theme.gapSm
                                BusyIndicator {
                                    running: app.latestBusy
                                    implicitWidth: 20
                                    implicitHeight: 20
                                }
                                Text {
                                    objectName: "latestLoadingLabel"
                                    Layout.fillWidth: true
                                    text: "正在联网取最近一景并读取影像…"
                                    wrapMode: Text.Wrap
                                    font.pixelSize: Theme.fontCaption
                                    font.bold: true
                                    color: Theme.accentPressed
                                }
                            }
                            Text {
                                text: "读取时间取决于网络；新影像就绪后替换。"
                                wrapMode: Text.Wrap
                                font.pixelSize: Theme.fontCaption
                                color: Theme.textSecondary
                            }
                        }
                    }

                    // 结果区：
                    //   a) 有观测但没量到面积（NaN） -> "面积没量到" + 原因
                    //   b) 正常                       -> 日期 / 距今天数 / 面积 / 湖泊数
                    Rectangle {
                        objectName: "latestPanel"
                        Layout.fillWidth: true
                        visible: !app.latestBusy && app.latestAgeDays >= 0
                        implicitHeight: latestCol.implicitHeight + 16
                        radius: Theme.radiusSm
                        color: Number.isNaN(app.latestAreaKm2) ? Theme.warningSoft
                                                               : Theme.footerBg
                        border.width: 1
                        border.color: Number.isNaN(app.latestAreaKm2) ? Theme.panelBorder
                                                                       : Theme.panelBorder

                        ColumnLayout {
                            id: latestCol
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 5

                            Text {
                                Layout.fillWidth: true
                                text: Number.isNaN(app.latestAreaKm2)
                                      ? "● 观测有效，但未量到湖面"
                                      : "● 已获取最新可用影像"
                                font.pixelSize: Theme.fontCaption
                                font.bold: true
                                color: Number.isNaN(app.latestAreaKm2)
                                       ? Theme.warning : Theme.textPrimary
                            }

                            Text {
                                objectName: "latestFreshnessLabel"
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                font.pixelSize: Theme.fontBody
                                color: Theme.textPrimary
                                text: "观测日期 " + app.latestDate
                                      + "　距今 " + app.latestAgeDays + " 天"
                            }

                            Text {
                                objectName: "latestAreaLabel"
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                font.pixelSize: Theme.fontBody
                                font.bold: true
                                // 面积没量到时绝不显示 0.00 km²。
                                color: Number.isNaN(app.latestAreaKm2)
                                       ? Theme.danger : Theme.textPrimary
                                text: Number.isNaN(app.latestAreaKm2)
                                      ? "面积没量到（无水面信号）"
                                      : "当前面积 " + Number(app.latestAreaKm2).toFixed(4)
                                        + " km²　湖泊 " + app.latestNLakes + " 个"
                            }

                            Text {
                                objectName: "latestMessageLabel"
                                Layout.fillWidth: true
                                visible: app.latestMessage !== ""
                                wrapMode: Text.Wrap
                                font.pixelSize: Theme.fontCaption
                                color: Theme.warning
                                text: app.latestMessage
                            }
                        }
                    }

                    // 未请求 / 无可用观测 / 检索失败：卡片永远可见。
                    Text {
                        objectName: "latestEmptyLabel"
                        Layout.fillWidth: true
                        visible: !app.latestBusy && app.latestAgeDays < 0
                        wrapMode: Text.Wrap
                        font.pixelSize: Theme.fontCaption
                        color: app.latestMessage === "" ? Theme.textMuted
                               : (app.lastError !== "" ? Theme.danger : Theme.textSecondary)
                        text: app.latestMessage !== ""
                              ? app.latestMessage
                              : "尚未刷新。点击左侧「刷新最新观测」后，会显示观测日期、距今天数，"
                                + "并在地图中显示该景影像。"
                    }


                        }
                    }
                }
            }
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom; anchors.bottomMargin: 0; width: parent.width; height: 28; visible: !window.homeVisible
        implicitHeight: 28; color: Theme.footerBg
        Rectangle { width: parent.width; height: 1; color: Theme.panelBorder }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14; spacing: 18
            Caption { objectName: "statusCoord"; text: window.coordText; Layout.maximumWidth: 310; elide: Text.ElideRight }
            Caption { objectName: "statusPoint"; text: window.pointText; Layout.maximumWidth: 260; elide: Text.ElideRight }
            Caption { objectName: "statusRisk"; text: app.selectedLakeLabel + " " + app.selectedLakeRisk; visible: app.selectedLakeId >= 0; Layout.maximumWidth: 220; elide: Text.ElideRight }
            Item { Layout.fillWidth: true }
            Caption { objectName: "statusProgress"; text: app.progressText; Layout.maximumWidth: 440; elide: Text.ElideRight }
        }
    }
    Rectangle {
        objectName: "banner"; z: 10; anchors.bottomMargin: 0; visible: app.lastError !== ""
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 42; color: Theme.dangerSoft
        RowLayout {
            anchors.fill: parent; anchors.margins: 8
            UiText { text: app.lastError; color: Theme.danger; Layout.fillWidth: true; elide: Text.ElideRight }
            StyledButton { text: "查看详情"; compact: true; onClicked: messagePopup.open() }
        }
    }
    Popup {
        id: messagePopup; x: Math.max(16, window.width - width - 24); y: 130
        width: Math.min(560, window.width - 48); padding: 18; closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle { color: Theme.panelBg; border.color: Theme.fieldBorder }
        contentItem: UiText { text: app.lastError; wrapMode: Text.Wrap; color: Theme.danger; lineHeight: 1.5 }
    }
    Connections {
        target: app
        function onExtractFinished(scene, records) { mapSourceCombo.currentIndex = 0 }
        function onLatestFinished(obs) { if (app.latestDate !== "") mapSourceCombo.currentIndex = 0 }
    }
    FileDialog {
        id: fileDialog
        property bool extractOnOpen: false
        objectName: "fileDialog"
        title: "选择 Sentinel-2 影像"
        // 起始目录落到契约素材旁边（见 AppState.defaultInputDir）。
        // Qt 6 的属性名是 currentFolder；Qt 5 的 folder 在这里不存在，
        // 写了会直接 "Cannot assign to non-existent property" 加载失败。
        currentFolder: app.defaultInputDir()
        nameFilters: [
            "Sentinel-2 / GeoTIFF 影像 (*.tif *.tiff *.vrt)",
            "所有文件 (*)"
        ]
        fileMode: FileDialog.OpenFile
        onAccepted: {
            // 转本地路径的活交给 Python：QML 自己删 "file://" 会留下
            // 中文/空格的百分号转义，rasterio 拿到的是个不存在的文件名。
            inputField.text = app.pathFromUrl(selectedFile)
            if (extractOnOpen) window.extractLocal()
            extractOnOpen = false
        }
        onRejected: extractOnOpen = false
    }

    // ------------------------------------------------------------------
    // 联动（回环防法见文件头注释）
    // ------------------------------------------------------------------

    // 地图 → 表格：悬停报坐标；点湖联动表格（selectRow 静默，不成环）
    Connections {
        target: app
        function onRestoredQuery(bounds, year0, year1) {
            x0Field.text = bounds[0]; y0Field.text = bounds[1]
            x1Field.text = bounds[2]; y1Field.text = bounds[3]
            year0Field.text = year0; year1Field.text = year1
        }
    }
    Connections {
        target: app.map
        function onMouseMoved(lon, lat) {
            window.coordText = (isNaN(lon) || isNaN(lat))
                ? "悬停：—"
                : "悬停：" + Number(lon).toFixed(5) + "°E, "
                            + Number(lat).toFixed(5) + "°N"
        }
        function onLakeClicked(lakeId) {
            // 点空白（-1）：清除地图高亮与表格选中色；点中湖：高亮多边形并把表格
            // 滚动到该行（selectRow 同时更新详情面板，且不发 lakeClicked）
            app.selectLake(lakeId)
            if (lakeId >= 0) {
                table.highlightedId = lakeId
                table.selectRow(lakeId)
            } else {
                table.highlightedId = -1
            }
        }
    }

    // 表格 → 地图：用户点行 → 高亮地图多边形。_activate 里已设 highlightedId，
    // 这里按装配契约再设一次（幂等），真正驱动地图的是 app.selectLake。
    Connections {
        target: table
        function onLakeClicked(lakeId) {
            app.selectLake(lakeId)
            table.highlightedId = lakeId
        }
    }

    // 曲线点选 → 状态栏显示该期面积（SeriesController.chartClicked → pointClicked）
    Connections {
        target: app.series
        function onPointClicked(date) {
            var pts = app.series.points
            for (var i = 0; i < pts.length; ++i) {
                if (pts[i].date === date) {
                    window.pointText = "点选 " + date + "：面积 "
                                       + Number(pts[i].areaKm2).toFixed(4) + " km²"
                    return
                }
            }
            window.pointText = "点选 " + date + "：不在当前序列"
        }
    }
    // A compact desktop system bar; status is derived from the current application.
    Rectangle {
        id: shellHeader
        anchors.top: parent.top; width: parent.width; height: 72; color: "white"
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.divider }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 28; anchors.rightMargin: 28; spacing: 22
            RowLayout {
                spacing: 10; Layout.preferredWidth: 210
                Canvas {
                    width: 32; height: 32
                    onPaint: {
                        var c=getContext("2d");c.reset();c.strokeStyle="#29292d";c.lineWidth=1.6;c.lineJoin="round"
                        c.beginPath();c.moveTo(2,22);c.lineTo(11,8);c.lineTo(18,19);c.lineTo(23,12);c.lineTo(30,22);c.stroke()
                        c.beginPath();c.moveTo(3,27);c.quadraticCurveTo(15,23,29,27);c.stroke()
                    }
                }
                Column {
                    spacing: 3
                    UiText { text: "喀什冰湖"; font.pixelSize: 17; font.bold: true }
                    UiText { text: "PAMIR OBSERVATORY"; font.family: "Segoe UI"; font.pixelSize: 9; font.letterSpacing: 1.2; color: Theme.textSecondary }
                }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                id: primaryNavigation
                objectName: "primaryNavigation"
                Layout.preferredWidth: 440; height: 42; radius: 12; color: "#f4f4f5"
                RowLayout {
                    anchors.fill: parent; anchors.margins: 3; spacing: 3
                    Repeater {
                        model: [
                            {name:"总览",glyph:"\ue80f",tab:-1},
                            {name:"观测分析",glyph:"\ue774",tab:1},
                            {name:"面积时序",glyph:"\ue9d2",tab:0},
                            {name:"三维回放",glyph:"\ue7c1",tab:2}
                        ]
                        Button {
                            id: navButton
                            required property var modelData
                            required property int index
                            objectName: "primaryNav" + index
                            property bool selected: modelData.tab < 0 ? window.homeVisible : !window.homeVisible && bottomBar.currentIndex === modelData.tab
                            Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; hoverEnabled: true
                            Accessible.name: modelData.name
                            Accessible.role: Accessible.PageTab
                            background: Rectangle { radius: 9; color: navButton.selected ? "white" : navButton.hovered ? "#e9e9ec" : "transparent"; border.width: navButton.visualFocus ? 2 : navButton.selected ? 1 : 0; border.color: navButton.visualFocus ? Theme.accent : "#dedee2" }
                            contentItem: Item {
                                Row {
                                    anchors.centerIn: parent; spacing: 7
                                    ModuleIcon { glyph: navButton.modelData.glyph; width: 16; height: 16; ink: navButton.selected ? Theme.textPrimary : Theme.textSecondary; anchors.verticalCenter: parent.verticalCenter }
                                    UiText { text: navButton.modelData.name; font.pixelSize: 12; font.bold: navButton.selected; color: navButton.selected ? Theme.textPrimary : Theme.textSecondary; anchors.verticalCenter: parent.verticalCenter }
                                }
                            }
                            onClicked: {
                                if(modelData.tab < 0)window.homeVisible=true
                                else {window.openWorkspace(modelData.tab);if(modelData.tab===2&&!app.lake3d.ready)app.build3D()}
                            }
                        }
                    }
                }
            }
            Item { Layout.fillWidth: true }
            RowLayout {
                spacing: 8
                Rectangle { width: 5; height: 5; radius: 3; color: window.idle && !app.terrainBusy ? "#77777e" : Theme.warning }
                UiText { text: window.idle && !app.terrainBusy ? "本地工作空间" : "任务处理中"; color: Theme.textSecondary; font.pixelSize: 11 }
            }
            StyledButton { text: "帮助"; glyph: "\ue897"; variant: "ghost"; compact: true; implicitHeight: 40; onClicked: helpDialog.open() }
        }
    }
    HomePage {
        id: homePage
        anchors.fill: parent; anchors.topMargin: 72
        visible: window.homeVisible; idle: window.idle
        onNavigate: tab => {window.openWorkspace(tab);if(tab===2)app.build3D()}
        onLoadExample: {mapSourceCombo.currentIndex=0;app.loadExample()}
        onQuery: window.showQuery()
        onOpenImage: {window.showParameters();fileDialog.open()}
        onRestore: {mapSourceCombo.currentIndex=0;app.restoreLastSeries()}
        onParameters: window.showParameters()
        onHelp: helpDialog.open()
    }

    }
}
