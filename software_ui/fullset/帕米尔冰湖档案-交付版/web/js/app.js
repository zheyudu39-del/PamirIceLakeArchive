/* 喀什冰湖 · 网页演示版 主程序 */
(() => {
  const $ = id => document.getElementById(id);
  const state = {
    loaded: false,
    sceneIndex: 0,
    result: null,
    selectedId: null,
    params: { threshold: 0.09, minArea: 0.005, cloud: true, cloudMax: 0.30 },
    view: 'home',
    tab: 'lakes',
    playing: false,
    playTimer: null,
    frame: 0
  };
  let map, terrain, pkg = null;

  // 版本开关（js/config.js）：展示版不提供安装包下载
  const SHOW_DOWNLOAD = !!(window.APP_CONFIG && window.APP_CONFIG.showDownload);

  const DEFAULT_DATE = '2025-09-10';

  /* ---------------- 工具 ---------------- */
  function fmt(v, d = 4) { return (v === null || v === undefined || isNaN(v)) ? '—' : Number(v).toFixed(d); }

  function showLoading(text) { $('loadingText').textContent = text || '正在载入…'; $('loading').hidden = false; }
  function hideLoading() { $('loading').hidden = true; }

  function modal(title, bodyHtml, footHtml) {
    $('modalTitle').textContent = title;
    $('modalBody').innerHTML = bodyHtml;
    $('modalFoot').innerHTML = footHtml || '<button class="btn btn-primary" data-close>知道了</button>';
    $('modalBackdrop').hidden = false;
    $('modalFoot').querySelectorAll('[data-close]').forEach(b => b.onclick = closeModal);
    $('modalBody').querySelectorAll('[data-close]').forEach(b => b.onclick = closeModal);
  }
  function closeModal() { $('modalBackdrop').hidden = true; }

  function desktopOnly(feature) {
    if (!SHOW_DOWNLOAD) {
      modal(feature + '（展示版不提供）',
        '<p>这是分享展示版，只包含随包的 2025 年实测示例，不提供「' + feature + '」。</p>' +
        '<p class="small muted">联网检索、打开本地影像等完整功能属于 Windows 桌面版，不在本次展示范围内。</p>',
        '<button class="btn btn-primary" data-close>知道了</button>');
      return;
    }
    modal(feature + '（桌面版功能）',
      '<p>网页演示版只载入随包的 2025 年实测示例，不提供「' + feature + '」。</p>' +
      '<p>联网检索、打开本地影像、完整 GIS 工作台请下载 Windows 桌面版安装包。</p>',
      '<button class="btn btn-outline" data-close>关闭</button>' +
      '<a class="btn btn-primary" href="' + downloadUrl() + '" download>下载安装包</a>');
  }

  function downloadUrl() {
    return 'downloads/' + encodeURIComponent('帕米尔冰湖档案-1.3.0-Windows.zip');
  }

  /* 下载前先探一下文件在不在。
   * 有些打开方式（例如内置预览）只提供 html/css/js/json，不提供 .zip，
   * 点了会静默失败、看起来像按钮坏了。这里探测到 404 就直接说明原因和办法。 */
  let probeCache = null;
  async function packageReachable(url) {
    if (location.protocol === 'file:') return true;      // 本地文件，浏览器自己能处理
    if (probeCache && probeCache.url === url) return probeCache.ok;
    let ok = false;
    try {
      const res = await fetch(url, { method: 'HEAD' });
      ok = res.ok;
    } catch (e) {
      ok = false;
    }
    probeCache = { url: url, ok: ok };
    return ok;
  }

  function downloadBlockedModal() {
    modal('当前打开方式提供不了安装包',
      '<p>页面探测到安装包文件（<code>downloads/帕米尔冰湖档案-1.3.0-Windows.zip</code>）在当前环境下<b>取不到</b>，所以点了没反应。</p>' +
      '<p>常见原因：你是在<b>内置预览面板</b>里打开的，这个预览只提供网页用到的 html / css / js / json，不提供 .zip 这类大文件。</p>' +
      '<p><b>两个办法：</b></p>' +
      '<ul>' +
      '<li>双击 <code>启动局域网服务.cmd</code>，再用 <code>http://127.0.0.1:8765/</code> 打开本页，然后下载（实测可用）。</li>' +
      '<li>或者不去下载——交付版里已经解压好了：<code>软件\\帕米尔冰湖档案-1.3.0-Windows\\软件\\帕米尔冰湖档案.exe</code>，双击 <code>启动工作台.cmd</code> 即可。</li>' +
      '</ul>',
      '<button class="btn btn-primary" data-close>知道了</button>');
  }

  async function guardDownload(e) {
    const a = e.target.closest && e.target.closest('a[download]');
    if (!a) return;
    const url = a.getAttribute('href');
    if (!url || !/downloads\//.test(url)) return;
    e.preventDefault();
    if (await packageReachable(url)) {
      // 探测到文件在：手动触发下载，避免 preventDefault 吞掉原本的下载行为
      const t = document.createElement('a');
      t.href = url;
      t.setAttribute('download', '');
      document.body.appendChild(t);
      t.click();
      t.remove();
      return;
    }
    downloadBlockedModal();
  }

  /* ---------------- 载入与提取 ---------------- */
  async function loadScene(index) {
    const scenes = Data.scenes();
    state.sceneIndex = index;
    const sc = scenes[index];
    showLoading('正在载入 ' + sc.date + ' 影像…');
    try {
      const [nd, bright] = await Promise.all([Data.ndwi(sc.date), Data.bright(sc.date)]);
      state.nd = nd; state.bright = bright;
      runExtract(false);
      map.setImage(Data.image(sc.date));
    } catch (e) {
      /* 以前这里出错会一直卡在「正在载入」，看起来就是点了没反应；现在明确报出来 */
      console.error(e);
      modal('这一期影像载入失败',
        '<p>读取 <code>' + sc.date + '</code> 的 NDWI / 亮度数据失败，所以影像和水体都画不出来。</p>' +
        '<p class="small muted">错误信息：' + (e && e.message ? e.message : e) + '</p>' +
        '<p class="small">请确认整个 <code>web</code> 文件夹完整（<code>data/</code> 目录要一起带上），不要只拷贝 <code>index.html</code>。</p>',
        '<button class="btn btn-outline" data-close>关闭</button>');
    }
    hideLoading();
  }

  function runExtract(announce = true) {
    const sc = Data.scenes()[state.sceneIndex];
    const res = Extract.run(state.nd, state.bright, state.params);
    state.result = res;
    if (state.selectedId && !res.lakes.find(l => l.id === state.selectedId)) state.selectedId = null;
    map.setOverlay(Extract.overlay(res, state.selectedId));
    if (terrain && terrain.built) terrain.setMask(res.mask);
    renderAll();
    if (announce) $('sbExtract').textContent = '提取完成：' + res.lakes.length + ' 个水体';
  }

  function renderAll() {
    const sc = Data.scenes()[state.sceneIndex];
    const res = state.result;
    // 地图角标
    $('mapBadge').textContent = sc.date + ' · SWIR / NIR / 绿 · 假彩色';
    // 右栏
    $('inspDate').textContent = sc.date;
    $('inspSource').textContent = 'Sentinel-2 L2A / Planetary Computer';
    $('inspArea').textContent = fmt(sc.area_km2);
    $('inspCloud').textContent = fmt(sc.cloud, 2) + '%';
    $('inspValid').textContent = fmt(sc.valid_frac * 100, 1) + '%';
    $('inspLakes').textContent = res.lakes.length + ' 个';
    // 首页
    $('statLakes').textContent = res.lakes.length;
    $('statScenes').textContent = Data.scenes().length;
    $('statArea').textContent = fmt(sc.area_km2);
    $('homeDate').textContent = sc.date;
    $('homeValid').textContent = fmt(sc.valid_frac * 100, 1) + '%';
    const img = Data.image(sc.date);
    $('homeImg').src = img.src;
    // 列表
    renderTable();
    renderSeries();
    renderReplay();
    $('sbExtract').textContent = '提取完成：' + res.lakes.length + ' 个水体';
  }

  function renderTable() {
    const res = state.result;
    const body = $('lakeBody');
    body.innerHTML = '';
    if (!res.lakes.length) {
      body.innerHTML = '<tr><td colspan="7" class="muted" style="padding:14px">当前参数下没有符合条件的水体。可在左侧调低 NDWI 阈值或最小面积后重新提取。</td></tr>';
    } else {
      res.lakes.forEach(l => {
        const tr = document.createElement('tr');
        if (l.id === state.selectedId) tr.className = 'selected';
        tr.innerHTML =
          '<td>' + l.id + '</td>' +
          '<td>' + fmt(l.area) + '</td>' +
          '<td>' + fmt(l.perimeter, 2) + '</td>' +
          '<td>' + fmt(l.meanNdwi) + '</td>' +
          '<td>' + fmt(l.lon) + '</td>' +
          '<td>' + fmt(l.lat) + '</td>' +
          '<td class="risk">待评估</td>';
        tr.onclick = () => selectLake(l.id, false);
        body.appendChild(tr);
      });
    }
    const sc = Data.scenes()[state.sceneIndex];
    $('lakeSummary').textContent = sc.date + ' Sentinel-2 实测影像（底图为 SWIR/NIR/绿假彩色）· 提取 ' +
      res.lakes.length + ' 个水体 · 合计 ' + fmt(res.total) + ' km²；点击行可定位或查看 3D。';
    // 检查器
    const sel = res.lakes.find(l => l.id === state.selectedId);
    $('btnLocateLake').disabled = !sel;
    $('btnLocateSelected').disabled = !sel;
    if (sel) {
      $('inspObj').textContent = '水体 ' + sel.id;
      $('inspObjNote').innerHTML = '#' + sel.id + ' · ' + fmt(sel.area) + ' km² · ' + fmt(sel.lon) + '°E ' + fmt(sel.lat) + '°N<br>（该湖无判别明细）';
    } else {
      $('inspObj').textContent = '未选择水体';
      $('inspObjNote').textContent = '当前栅格用于查看提取结果。资料不足时，不能据此作出安全结论。';
    }
  }

  function renderSeries() {
    const points = Data.info().scenes.map(s => ({ date: s.date, area_km2: s.area_km2 }));
    const cv = $('seriesCanvas');
    if (!cv.getBoundingClientRect().width) return;
    SeriesChart.draw(cv, points, { activeDate: Data.scenes()[state.sceneIndex].date });
    const warn = $('seriesWarnings');
    warn.innerHTML = '';
    (Data.info().warnings || []).forEach(w => {
      const d = document.createElement('div');
      d.textContent = w;
      warn.appendChild(d);
    });
  }

  function renderReplay() {
    const scenes = Data.scenes();
    const i = state.frame;
    $('replayDate').textContent = scenes[i].date;
    $('replayArea').textContent = '窗口水体总面积 ' + fmt(scenes[i].area_km2) + ' km²';
    $('replayIndex').textContent = (i + 1) + ' / ' + scenes.length;
    $('replaySlider').max = scenes.length - 1;
    $('replaySlider').value = i;
  }

  function selectLake(id, locate) {
    state.selectedId = id;
    const l = state.result.lakes.find(x => x.id === id);
    map.setOverlay(Extract.overlay(state.result, state.selectedId));
    renderTable();
    if (locate && l) map.locate(l.bbox);
  }

  /* ---------------- 视图切换 ---------------- */
  function switchView(view) {
    state.view = view;
    document.body.classList.toggle('mode-analysis', view !== 'home');
    $('view-home').classList.toggle('active', view === 'home');
    $('view-analysis').classList.toggle('active', view !== 'home');
    const navView = view === 'home' ? 'home' : view;
    document.querySelectorAll('#mainNav .nav-item').forEach(b =>
      b.classList.toggle('active', b.dataset.view === navView));
    if (view !== 'home') {
      switchTab(view === 'analysis' ? state.tab : view, true);
    } else {
      renderSeries();
    }
    if (view !== 'home') setTimeout(() => { map.resize(); if (terrain && terrain.built) terrain.resize(); }, 30);
    closeNav();
  }

  function switchTab(tab, keepView) {
    state.tab = tab;
    document.querySelectorAll('#bottomTabs .tab').forEach(b =>
      b.classList.toggle('active', b.dataset.tab === tab));
    ['series', 'lakes', 'replay'].forEach(t =>
      $('panel-' + t).classList.toggle('active', t === tab));
    if (tab === 'series') renderSeries();
    if (tab === 'replay') ensureTerrain();
  }

  async function ensureTerrain() {
    if (terrain && terrain.built) { terrain.resize(); return; }
    if (state._buildingTerrain) return;
    state._buildingTerrain = true;
    showLoading('正在生成地形…');
    try {
      if (!terrain) terrain = new Terrain3D($('terrainCanvas'));
      await terrain.build();
      if (state.result) terrain.setMask(state.result.mask);
    } catch (e) {
      console.error(e);
      $('terrainWrap').innerHTML = '<div style="color:#fff;padding:16px;font-size:12px">三维地形初始化失败：' + e.message + '</div>';
    }
    hideLoading();
    state._buildingTerrain = false;
  }

  /* ---------------- 回放 ---------------- */
  function setFrame(i) {
    const n = Data.scenes().length;
    state.frame = (i + n) % n;
    renderReplay();
    loadScene(state.frame);
  }

  function togglePlay() {
    state.playing = !state.playing;
    $('btnPlay').textContent = state.playing ? '暂停' : '播放';
    if (state.playing) {
      const step = () => {
        if (!state.playing) return;
        setFrame(state.frame + 1);
        state.playTimer = setTimeout(step, Number($('playSpeed').value));
      };
      step();
    } else {
      clearTimeout(state.playTimer);
    }
  }

  /* ---------------- 安装包信息 ---------------- */
  async function loadPackage() {
    if (!SHOW_DOWNLOAD) return;   // 展示版不读安装包信息，也不发任何下载相关请求
    try {
      if (location.protocol === 'file:') {
        await new Promise((resolve, reject) => {
          const s = document.createElement('script');
          s.src = 'downloads/package.js?t=' + Date.now();
          s.onload = () => { s.remove(); resolve(); };
          s.onerror = () => { s.remove(); reject(new Error('no package.js')); };
          document.head.appendChild(s);
        });
        pkg = window.__PACKAGE__;
        if (!pkg) throw new Error('no package.js');
      } else {
        const res = await fetch('downloads/package.json');
        if (!res.ok) throw new Error('no package.json');
        pkg = await res.json();
      }
      const mb = (pkg.size / 1048576).toFixed(1);
      $('downloadMeta').innerHTML =
        '<span>文件：' + pkg.file + '</span><span>大小：' + mb + ' MB</span>' +
        '<span>系统：Windows 10 / 11（64 位）</span><span>无需安装 Python</span>';
      $('homeDownload').href = downloadUrl();
    } catch (e) {
      $('downloadMeta').textContent = '安装包信息读取失败，请直接点击下载按钮。';
    }
  }

  function showDownloadModal() {
    if (!SHOW_DOWNLOAD) { desktopOnly('下载桌面版安装包'); return; }
    const mb = pkg ? (pkg.size / 1048576).toFixed(1) + ' MB' : '约 500 MB';
    const sha = pkg ? pkg.sha256 : '（未生成校验文件）';
    modal('下载桌面版安装包',
      '<p><b>帕米尔冰湖档案 1.3.0 · Windows 便携版</b>（' + mb + '）</p>' +
      '<ul>' +
      '<li>完整解压压缩包到任意文件夹。</li>' +
      '<li>双击「启动工作台.cmd」，或直接运行「软件\\帕米尔冰湖档案.exe」。</li>' +
      '<li>首次进入点击「载入实测示例」，即可查看随包附带的 2025 年真实卫星观测。</li>' +
      '<li>必须保留 exe 旁边的 <code>_internal</code> 文件夹，不能只拷贝 exe。</li>' +
      '<li>程序未使用商业代码签名，Windows 可能提示未知发布者，选择「更多信息 → 仍要运行」。</li>' +
      '</ul>' +
      '<p class="small muted">SHA-256：<code>' + sha + '</code></p>' +
      '<p class="small muted">数据来源：Copernicus Sentinel data / Microsoft Planetary Computer；地形 Copernicus DEM GLO-30。</p>',
      '<button class="btn btn-outline" data-close>关闭</button>' +
      '<a class="btn btn-primary" href="' + downloadUrl() + '" download>⬇ 下载 ZIP</a>');
  }

  function showHelp() {
    const foot =
      '<button class="btn btn-outline" data-close>关闭</button>' +
      '<a class="btn btn-outline" href="help.html" target="_blank" rel="noopener">完整帮助文档</a>' +
      (SHOW_DOWNLOAD ? '<a class="btn btn-primary" href="' + downloadUrl() + '" download>下载安装包</a>' : '');
    modal('网页演示版 · 使用说明',
      '<p>这是桌面版 1.3.0 随包 2025 年实测示例的网页演示，数据与桌面版完全一致（10 期 Sentinel-2 影像、GLO-30 地形、时序记录）。</p>' +
      '<div class="help-quick">' +
      '<div class="hq"><b>① 总览</b><span>当前观测摘要、6 项工具入口与数据说明。</span></div>' +
      '<div class="hq"><b>② 观测分析</b><span>左栏改参数、滚轮缩放拖动影像、点湖泊看面积与经纬度。</span></div>' +
      '<div class="hq"><b>③ 面积时序</b><span>10 期面积曲线，点数据点切换到该期影像。</span></div>' +
      '<div class="hq"><b>④ 三维回放</b><span>地形叠加当期实测水体，可播放、拖动旋转、滚轮缩放。</span></div>' +
      '<div class="hq"><b>⑤ 分享</b><span>右上角「分享」弹出二维码，手机扫码即可打开。</span></div>' +
      '</div>' +
      '<ul>' +
      '<li><b>提取参数</b>：NDWI 阈值（默认 0.09）与最小面积（默认 0.005 km²）可在左栏修改，浏览器内实时重新提取。</li>' +
      '<li><b>快捷键</b>：<code>F1</code> 打开本说明，<code>Esc</code> 关闭弹窗与菜单，<code>Alt+H</code> 回总览。</li>' +
      '</ul>' +
      (SHOW_DOWNLOAD
        ? '<p class="small muted">网页版不提供联网检索、打开本地影像；这两项请使用桌面版安装包。</p>'
        : '<p class="small muted">这是分享展示版：联网检索、打开本地影像等桌面版功能不在本次展示范围内。</p>') +
      '<p class="small muted">统计来自当前载入数据。窗口总面积不等于单湖连续档案；三维展示地形与观测轮廓，不是水深或溃决模拟。</p>' +
      '<p class="small"><a class="help-link" href="help.html" target="_blank" rel="noopener">📖 打开完整帮助文档（新窗口，含每一步操作与常见问题）</a></p>',
      foot);
  }

  /* ---------------- 顶栏导航：悬停呼出子菜单 ---------------- */
  let closeTimer = null;

  function openNav(group) {
    clearTimeout(closeTimer);
    document.querySelectorAll('#mainNav .nav-group').forEach(g => {
      const on = g === group;
      g.classList.toggle('open', on);
      const btn = g.querySelector('.nav-item');
      if (btn) btn.setAttribute('aria-expanded', on ? 'true' : 'false');
    });
  }

  function closeNav() {
    clearTimeout(closeTimer);
    document.querySelectorAll('#mainNav .nav-group').forEach(g => {
      g.classList.remove('open');
      const btn = g.querySelector('.nav-item');
      if (btn) btn.setAttribute('aria-expanded', 'false');
    });
    document.body.classList.remove('nav-open');
    const tg = $('navToggle');
    if (tg) tg.setAttribute('aria-expanded', 'false');
  }

  function scheduleClose() {
    clearTimeout(closeTimer);
    closeTimer = setTimeout(closeNav, 140);
  }

  /* 子菜单动作：统一入口 */
  function navAction(act) {
    switch (act) {
      // 总览
      case 'home-summary':
        switchView('home');
        $('homeStats').scrollIntoView({ behavior: 'smooth', block: 'start' });
        break;
      case 'home-tools':
        switchView('home');
        $('homeTools').scrollIntoView({ behavior: 'smooth', block: 'center' });
        break;
      case 'home-download':
        switchView('home');
        $('homeDownloadCard').scrollIntoView({ behavior: 'smooth', block: 'center' });
        break;
      case 'home-share':
        closeNav();
        Share.open();
        break;
      case 'home-help':
        closeNav();
        showHelp();
        break;

      // 观测分析
      case 'an-image':
        switchView('analysis'); switchTab('lakes');
        break;
      case 'an-lakes':
        switchView('analysis'); switchTab('lakes');
        setTimeout(() => $('lakeBody').scrollIntoView({ behavior: 'smooth', block: 'nearest' }), 60);
        break;
      case 'an-params': {
        switchView('analysis');
        const el = $('paramThreshold');
        setTimeout(() => { el.focus(); el.select(); el.scrollIntoView({ behavior: 'smooth', block: 'center' }); }, 60);
        break;
      }
      case 'an-range': {
        switchView('analysis');
        setTimeout(() => { $('bboxW').focus(); $('bboxW').select(); }, 60);
        break;
      }
      case 'an-fit':
        switchView('analysis'); map.fit();
        break;
      case 'an-open':
        desktopOnly('打开本地影像');
        break;

      // 面积时序
      case 'se-chart':
        switchView('series');
        break;
      case 'se-latest':
        switchView('series'); setFrame(Data.scenes().length - 1);
        break;
      case 'se-first':
        switchView('series'); setFrame(0);
        break;
      case 'se-query':
        desktopOnly('联网检索时序');
        break;

      // 三维回放
      case 'rp-view':
        switchView('replay');
        break;
      case 'rp-play':
        switchView('replay');
        setTimeout(togglePlay, 120);
        break;
      case 'rp-reset':
        switchView('replay');
        setTimeout(() => { if (terrain && terrain.built) terrain.resetView(); }, 200);
        break;
    }
    closeNav();
  }

  function bindNav() {
    const groups = document.querySelectorAll('#mainNav .nav-group');
    const toggle = $('navToggle');
    // 抽屉模式：汉堡按钮可见即为移动端布局。此时点击先展开子菜单，再点才跳转。
    const isDrawer = () => toggle && getComputedStyle(toggle).display !== 'none';
    const canHover = window.matchMedia('(hover:hover)').matches;

    groups.forEach(g => {
      const btn = g.querySelector('.nav-item');

      // 鼠标停留呼出（桌面）
      g.addEventListener('mouseenter', () => { if (canHover && !isDrawer()) openNav(g); });
      g.addEventListener('mouseleave', () => { if (canHover && !isDrawer()) scheduleClose(); });

      // 键盘可达：聚焦呼出（仅桌面；抽屉模式下由点击控制，避免 focusin 抢先展开）
      g.addEventListener('focusin', () => { if (!isDrawer()) openNav(g); });
      g.addEventListener('focusout', e => {
        if (!isDrawer() && !g.contains(e.relatedTarget)) scheduleClose();
      });

      // 点击主按钮：桌面直接进页面；抽屉模式第一次点展开子菜单，第二次点进入页面
      btn.addEventListener('click', e => {
        e.stopPropagation();
        if (isDrawer()) {
          if (!g.classList.contains('open')) { openNav(g); return; }
          switchView(btn.dataset.view);
          return;
        }
        switchView(btn.dataset.view);
      });
    });

    // 子菜单项
    document.querySelectorAll('#mainNav .drop-item').forEach(b => {
      b.addEventListener('click', e => {
        e.stopPropagation();
        navAction(b.dataset.act);
      });
    });

    // 移动端汉堡
    if (toggle) {
      toggle.addEventListener('click', e => {
        e.stopPropagation();
        const open = document.body.classList.toggle('nav-open');
        toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
        if (!open) {
          document.querySelectorAll('#mainNav .nav-group').forEach(g => g.classList.remove('open'));
        }
      });
    }

    // 点击外部或按 Esc 收起
    document.addEventListener('click', e => {
      if (!e.target.closest('#mainNav') && !e.target.closest('#navToggle')) closeNav();
    });
    document.addEventListener('keydown', e => {
      if (e.key === 'Escape') closeNav();
    });
  }

  /* ---------------- 事件绑定 ---------------- */
  function bind() {
    bindNav();
    if (window.Share) Share.init({ modal: modal, closeModal: closeModal });

    document.querySelectorAll('#bottomTabs .tab').forEach(b =>
      b.addEventListener('click', () => switchTab(b.dataset.tab)));

    $('modalClose').onclick = closeModal;
    $('modalBackdrop').addEventListener('click', e => { if (e.target === $('modalBackdrop')) closeModal(); });

    $('btnDownload').onclick = showDownloadModal;
    $('homeDownloadInfo').onclick = showDownloadModal;
    $('btnHelp').onclick = showHelp;
    document.addEventListener('click', guardDownload);
    const bs = $('btnShare');
    if (bs) bs.onclick = () => { if (window.Share) Share.open(); };
    $('homeQuery').onclick = () => desktopOnly('区域检索');
    $('homeExample').onclick = () => { switchView('analysis'); switchTab('lakes'); };
    $('homeEnter').onclick = () => switchView('analysis');
    $('btnExample').onclick = () => { switchView('analysis'); };
    $('btnExample2').onclick = () => { switchView('analysis'); };
    $('btnRestore').onclick = () => desktopOnly('恢复上次检索');

    document.querySelectorAll('[data-goto]').forEach(b => b.addEventListener('click', () => {
      const g = b.dataset.goto;
      if (g === 'analysis') { switchView('analysis'); switchTab('lakes'); }
      else if (g === 'lakes') { switchView('analysis'); switchTab('lakes'); }
      else if (g === 'series') { switchView('series'); }
      else if (g === 'replay') { switchView('replay'); }
      else if (g === 'params') { switchView('analysis'); const el = $('paramThreshold'); el.focus(); el.select(); }
      else if (g === 'query') desktopOnly('区域检索');
      else if (g === 'open') desktopOnly('导入本地影像');
      else if (g === 'restore') desktopOnly('恢复上次检索');
      else if (g === 'help') showHelp();
    }));

    document.querySelectorAll('[data-notice]').forEach(b =>
      b.addEventListener('click', () => desktopOnly(b.dataset.notice)));

    // 工具栏 / 菜单：网页版已移除，功能并入顶栏下拉菜单
    $('btnSeries').onclick = () => switchTab('series');
    $('btnSeriesRun').onclick = () => desktopOnly('联网检索时序');
    $('btnLake3d').onclick = () => switchTab('replay');
    $('btnTerrainView').onclick = () => switchTab('replay');

    // 图层
    $('layerImage').onchange = e => map.setLayer('image', e.target.checked);
    $('layerWater').onchange = e => map.setLayer('water', e.target.checked);

    // 提取参数
    const readParams = () => {
      const t = Number($('paramThreshold').value);
      const m = Number($('paramMinArea').value);
      const valid = isFinite(t) && t >= -1 && t <= 1 && isFinite(m) && m >= 0;
      $('extractHint').textContent = valid
        ? '网页版在浏览器内按 NDWI 阈值重新提取，与桌面版算法不完全一致，数值仅供演示。'
        : '请填写 NDWI −1 至 1，最小面积不小于 0。';
      $('extractHint').style.color = valid ? '' : 'var(--danger)';
      $('btnExtract').disabled = !valid;
      if (!valid) return null;
      return { threshold: t, minArea: m, cloud: $('paramCloud').checked, cloudMax: 0.30 };
    };
    ['paramThreshold', 'paramMinArea', 'paramCloud'].forEach(id =>
      $(id).addEventListener('input', () => {
        const p = readParams();
        if (p) { state.params = p; if (state.loaded) runExtract(true); }
      }));
    $('btnExtract').onclick = () => { const p = readParams(); if (p) { state.params = p; runExtract(true); } };

    // 定位
    $('btnLocateRange').onclick = () => {
      const w = Number($('bboxW').value), e = Number($('bboxE').value);
      const s = Number($('bboxS').value), n = Number($('bboxN').value);
      if (![w, e, s, n].every(isFinite) || w >= e || s >= n) { modal('范围无效', '<p>请填写有效的经纬度范围（西经度 &lt; 东经度，南纬度 &lt; 北纬度）。</p>'); return; }
      const a = Data.pixel(w, n), b = Data.pixel(e, s);
      map.locate({ r0: Math.min(a[0], b[0]), r1: Math.max(a[0], b[0]), c0: Math.min(a[1], b[1]), c1: Math.max(a[1], b[1]) }, 0.1);
    };
    $('btnRetry').onclick = () => { switchView('analysis'); loadScene(state.sceneIndex); };
    $('btnLocateLake').onclick = () => { const l = state.result.lakes.find(x => x.id === state.selectedId); if (l) map.locate(l.bbox); };
    $('btnLocateSelected').onclick = () => { const l = state.result.lakes.find(x => x.id === state.selectedId); if (l) map.locate(l.bbox); };
    $('zoomIn').onclick = () => map.zoomAt(1.25, map.w / 2, map.h / 2);
    $('zoomOut').onclick = () => map.zoomAt(0.8, map.w / 2, map.h / 2);
    $('zoomFit').onclick = () => map.fit();

    // 时序图点击切换期次
    $('seriesCanvas').addEventListener('click', e => {
      const pts = Data.info().scenes.map(s => ({ date: s.date, area_km2: s.area_km2 }));
      const i = SeriesChart.hit($('seriesCanvas'), pts, e.clientX);
      if (i >= 0 && i < pts.length) { state.frame = i; loadScene(i); }
    });

    // 回放
    $('btnGenTerrain').onclick = () => ensureTerrain();
    $('btnPrev').onclick = () => setFrame(state.frame - 1);
    $('btnNext').onclick = () => setFrame(state.frame + 1);
    $('btnPlay').onclick = togglePlay;
    $('btnResetView').onclick = () => terrain && terrain.resetView();
    $('replaySlider').oninput = e => { state.frame = Number(e.target.value); renderReplay(); loadScene(state.frame); };

    // 快捷键
    window.addEventListener('keydown', e => {
      if (e.key === 'F1') { e.preventDefault(); showHelp(); }
      if (e.altKey && (e.key === 'Home' || e.key === 'h')) { e.preventDefault(); switchView('home'); }
      if (e.key === 'Escape') closeModal();
    });
  }

  /* ---------------- 启动 ---------------- */
  async function init() {
    bind();
    showLoading('正在载入实测示例…');
    try {
      await Data.load();
    } catch (e) {
      hideLoading();
      modal('数据载入失败', '<p>无法读取示例数据（<code>data/</code>）。请确认 <code>data/scenes.js</code> 与 <code>data/ndwi/*.bin.js</code> 与 <code>index.html</code> 在同一目录下，且整个 <code>web</code> 文件夹完整拷贝。</p><p class="muted small">错误信息：' + (e && e.message ? e.message : e) + '</p>');
      return;
    }
    map = new MapView($('mapCanvas'));
    map.onMove = (ll) => {
      $('sbCoord').textContent = ll ? '坐标：' + fmt(ll[0]) + '°E, ' + fmt(ll[1]) + '°N' : '坐标：—';
    };
    map.onClick = p => {
      const g = Data.info().grid;
      const r = Math.round(p.row), c = Math.round(p.col);
      if (!state.result || r < 0 || c < 0 || r >= g.rows || c >= g.cols) { $('sbClick').textContent = '点击：—'; return; }
      const lab = state.result.label[r * g.cols + c];
      const lake = lab ? state.result.lakes.find(l => l.label === lab) : null;
      if (lake) { selectLake(lake.id, false); $('sbClick').textContent = '点击：#' + lake.id + ' · ' + fmt(lake.area) + ' km² · ' + fmt(lake.lon) + '°E ' + fmt(lake.lat) + '°N'; }
      else { selectLake(null, false); $('sbClick').textContent = '点击：—'; }
    };

    const scenes = Data.scenes();
    const startIndex = Math.max(0, scenes.findIndex(s => s.date === DEFAULT_DATE));
    state.frame = startIndex;
    state.loaded = true;
    map.resize();
    await loadScene(startIndex);
    loadPackage();
    // 预取其余期次，切换时无需等待
    scenes.forEach(s => {
      Data.ndwi(s.date).catch(() => {});
      Data.bright(s.date).catch(() => {});
      Data.image(s.date);
    });
    renderSeries();
    hideLoading();
  }

  window.addEventListener('DOMContentLoaded', init);
})();
