# 喀什冰湖 · 网页演示版

把桌面版「帕米尔冰湖档案 1.3.0」随包的 2025 年实测示例做成了可在浏览器里点击操作的网页，并附带桌面版 ZIP 便携包下载。

## 怎么打开

**直接双击 `index.html` 即可**，不需要安装任何东西。

也可以双击 `启动网页版.cmd`（需要本机有 Python 3），它会启动本地服务并打开 <http://127.0.0.1:8765/index.html>。两种方式功能完全一样。

> 整个 `web` 文件夹要完整拷贝，不能只拷 `index.html`——数据在 `data/` 里。
> `data/` 下每份数据都有两份：`.bin` / `.json` 供本地服务读取，同名的 `.bin.js` / `scenes.js` 供双击打开时读取（浏览器在 `file://` 下禁止 fetch 本地文件）。

## 目录

| 路径 | 内容 |
| --- | --- |
| `index.html` `css/` `js/` | 页面与逻辑（原生 JS，无构建步骤） |
| `help.html` | 完整帮助文档（打开方式、逐项界面说明、调参、二维码分享、桌面版安装、FAQ、术语表、快捷键） |
| `js/share.js` | 分享弹窗：二维码（`vendor/qrcode.min.js`）+ 复制链接 + 保存二维码 PNG；默认线上地址在文件顶部 `ONLINE_URL` |
| `js/config.js` | 版本开关 `showDownload`：`false` = 分享展示版（隐藏全部安装包入口），`true` = 完整版 |
| `vendor/three.min.js` | three.js r160，用于三维地形 |
| `vendor/pixi.min.js` `vendor/pixi-filters.min.js` | PixiJS 7.4.2 + pixi-filters 5.3.0（雨滴水波纹） |
| `vendor/qrcode.min.js` | qrcode-generator 1.4.4（本地存放，离线可用） |
| `assets/hero-data.js` | 背景图的 data URI（WebGL 不接受 file:// 图片当纹理） |
| `js/rain.js` | Pixi 雨滴水波纹；失败时自动退回 CSS 背景 + `js/ripple.js` |
| `assets/hero.jpg` `assets/hero-mobile.jpg` | 总览页背景图（已去水印并放大，1524×1004 / 900×1200） |
| `data/scenes.json` | 10 期影像元数据、时序点、检索窗口、网格与 DEM 地理信息 |
| `data/img/*.jpg` | 各期 SWIR/NIR/绿 假彩色影像 |
| `data/ndwi/*.bin` | 各期 NDWI（uint16 量化）与亮度（uint8），浏览器内实时提取用 |
| `data/dem.bin` `data/demSceneMap.bin` | GLO-30 地形与「地形像元 → 影像像元」映射 |
| `downloads/` | 桌面版 ZIP 便携包、SHA-256、`package.json`、`package.js` |

## 版本开关（完整版 / 分享展示版）

- 当前是**完整版**：`js/config.js` 里 `showDownload: true`，安装包入口全部显示，`web/` 约 265 MB。
- 改成 `false` 即为**分享展示版**：页面与帮助文档都不出现安装包入口——顶栏「下载安装包」、总览下载卡片、「总览」下拉里的「下载桌面版」、「关于」里提到安装包的那段、帮助文档第 10 节及相关 FAQ 全部隐藏，并且不再请求 `downloads/package.json`。
- 隐藏由 `<head>` 里的 `config.js` 在首屏渲染前完成，不会闪烁。
- 帮助文档在展示版下会自动重排章节编号（含子条目与正文里「第 N 节」的交叉引用）。
- 展示版建议同时把 `downloads/` 整个移出 `web/`，体积降到约 31 MB；恢复时放回并把开关改回 `true`。

数据若重新导出（运行根目录的 `export_data.py`），要再运行一次 `wrap_data.py` 重新生成 `.js` 包装。

## 数据来源

全部来自桌面版随包目录 `软件/_internal/data/demo2025`，未改动数值：

- 卫星观测：Copernicus Sentinel data / Microsoft Planetary Computer
- 地形：Copernicus DEM GLO-30

`export_data.py`（项目根目录）负责导出；影像与日期通过时序记录中的 `ndwi_max` 与缓存数组最大值一一对应。

## 与桌面版的差别

- 网页版**不提供**联网检索、打开本地影像；这两项在页面上会提示并引导下载桌面版。

## 雨滴水波纹（PixiJS）

总览页背景图由 Pixi 渲染进一张全屏 canvas（`position:fixed; z-index:-1; pointer-events:none`），
叠三层效果：

| 层 | 作用 |
| --- | --- |
| `DisplacementFilter` | 位移贴图缓慢漂移，整幅画面像隔着一层水轻微晃动 |
| `ShockwaveFilter` × 4 | 3 路随机雨滴 + 1 路点击；冲击波扩散到 `radius` 后换随机位置重落 |
| `Graphics` 圆环 | 落点处淡淡一圈涟漪，保证在平坦天空区域也看得见 |

- 参数集中在 `js/rain.js` 顶部的 `CFG`（雨滴振幅/波长/速度/半径/间隔、限帧、像素预算）。
- 只在总览页且标签页可见时渲染，切到观测分析页自动停表隐藏。
- 降级：WebGL 不可用 / 脚本加载失败 / 系统开启「减少动效」时整段不执行，页面退回 CSS 背景图与 CSS 涟漪。
- `assets/hero-data.js` 由背景图转 base64 生成；换了背景图要重新生成。

## 界面说明

- 顶栏四个栏目支持**鼠标悬停呼出子菜单**（移开自动收起），也可键盘 Tab 聚焦呼出。
- 顶栏右侧「分享」与「总览」下拉里的「分享网页」都会弹出二维码：地址可改、二维码实时更新，可复制链接、保存 PNG，可在「线上地址 / 本页地址」间切换。
- 「帮助」弹窗给出五步速览，并可打开 `help.html` 完整文档。
- 窄屏（≤860px）自动切换为汉堡抽屉导航：点栏目先展开子菜单，再点一次进入页面。
- 总览页整页铺背景图（`#view-home` 上 `background-attachment: fixed`，随视口固定、卡片从图上滑过），卡片统一为**毛玻璃**：半透明白 50% + `backdrop-filter: blur(24px) saturate(1.5)` + 细高光边；`@supports not` 回落为 88% 白底。
- 底部链接条与说明小字也做成了毛玻璃条，避免文字直接压在图上读不清。
- 观测分析页不铺背景，保持中性底以免干扰读图。
- 底部空白做成**水面**：三层 SVG 波浪（周期 1440，宽度 200% + `translateX(-50%)` 无缝循环，速度 16s / 23s 反向 / 31s）+ 渐变水体，颜色取自背景图湖面，顶部 120px 用 `mask-image` 淡出与图片融合。
- **点击水波（CSS 版）**：全站 `pointerdown` 生成两圈扩散涟漪（`.ripple-layer` 为 `pointer-events:none`）；仅在 Pixi 雨滴未启用时作为兜底。
- **雨滴水波纹（Pixi 版，主用）**：见下节。
- 桌面软件式的菜单栏与工具栏已移除，功能并入顶栏下拉菜单。
- 水体提取在浏览器内按 `NDWI > 阈值`（默认 0.09）且排除高亮度云/雪像元（亮度 > 0.30）重新计算，**与桌面版算法不完全一致**，页面已标注「数值仅供演示」。
- 「窗口水体总面积」和面积时序曲线直接使用桌面版随包记录，未重新计算。

## 发布到线上

站点本体约 30 MB（`data` 含 `.js` 数据包装），可以直接发布；`downloads/` 里的 ZIP 有 234 MB，建议单独放到网盘或对象存储，再把页面里的下载地址改成外链（`js/app.js` 的 `downloadUrl()`）。

## 搜索引擎与自有域名

- `index.html` 已带 `description` / `keywords` / Open Graph / Twitter 卡片 / JSON-LD；总览页有静态「关于这个系统」文字区块（爬虫不执行 JS，必须有静态文字才抓得到）。
- 绑定自己的域名后，在**上一级目录**运行 `python make_seo.py https://你的域名.com --patch`，会生成 `robots.txt` / `sitemap.xml` 并把分享图、canonical 改成绝对地址。
- 部署平台选择、备案、域名解析、提交收录的完整步骤见上一级目录的 `部署与收录指南.md`。
