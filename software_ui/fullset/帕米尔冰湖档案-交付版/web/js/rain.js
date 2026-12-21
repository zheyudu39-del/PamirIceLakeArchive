/* 雨滴水波纹（PixiJS）
 *
 * 做法：把总览页背景图渲染进 Pixi 舞台，再叠三层效果——
 *   1. DisplacementFilter  整幅画面轻微晃动，像隔着一层水
 *   2. ShockwaveFilter     雨滴落点向外扩散的冲击波，把背景图真实扭曲
 *   3. Graphics 圆环       落点处淡淡一圈涟漪，保证在平坦天空区域也看得见
 * 点击页面任意位置，会在点击处落一滴"大雨滴"。
 *
 * 只在总览页启用（其他页没有背景图，扭曲白底看不出效果）。
 * 依赖：vendor/pixi.min.js、vendor/pixi-filters.min.js、assets/hero-data.js
 * 降级：WebGL 不可用 / 脚本加载失败 / 系统开启"减少动效"时，什么都不做，
 *       页面退回 CSS 背景图 + js/ripple.js 的 CSS 涟漪。
 */
(function () {
  'use strict';

  var host = document.getElementById('view-home');
  if (!host) return;
  if (!window.PIXI || !PIXI.filters || !PIXI.filters.ShockwaveFilter) return;
  if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

  var SRC = window.__HERO_DATA__;
  if (!SRC) return;

  /* ---- 可调参数 ---- */
  var CFG = {
    maxFps: 40,              // 限帧，降低全屏滤镜的开销
    maxResolution: 1.5,      // 高分屏最多按 1.5 倍渲染
    maxPixels: 4.2e6,        // 单帧像素预算，超了自动降分辨率
    wobble: 9,               // 水面晃动幅度（像素）
    wobbleTile: 2.6,         // 位移纹理放大倍数，越大波纹越宽
    rain: [                  // 三种雨滴：越大越慢越少
      { amplitude: 26, wavelength: 46, speed: 190, radius: 180, every: [0.5, 1.6] },
      { amplitude: 38, wavelength: 62, speed: 240, radius: 240, every: [0.9, 2.6] },
      { amplitude: 16, wavelength: 32, speed: 150, radius: 120, every: [0.3, 1.1] }
    ],
    click: { amplitude: 52, wavelength: 78, speed: 300, radius: 340 },
    ringAlpha: 0.62
  };

  var app = null, view = null;
  var bgWrap = null, bg = null, disp = null, ringGfx = null;
  var rains = [], rings = [], clickWave = null;
  var ready = false;

  function rand(a, b) { return a + Math.random() * (b - a); }
  function vp() { return { w: window.innerWidth, h: window.innerHeight }; }

  /* 拆掉雨滴层，页面退回 CSS 背景图 */
  function teardown() {
    if (app) { try { app.ticker.stop(); } catch (e) {} }
    if (view && view.parentNode) view.parentNode.removeChild(view);
    document.body.classList.remove('rain-on');
    ready = false;
  }

  /* 位移纹理：用整数倍周期的正弦叠加，天然可无缝平铺 */
  function makeDisplacementTexture(size) {
    var c = document.createElement('canvas');
    c.width = c.height = size;
    var ctx = c.getContext('2d');
    var img = ctx.createImageData(size, size);
    var d = img.data, TAU = Math.PI * 2;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        var u = x / size * TAU, v = y / size * TAU;
        var nx = Math.sin(u * 2 + v) * 0.5 + Math.sin(u * 3 - v * 2 + 1.3) * 0.3 + Math.sin(u * 5 + v * 4 + 2.1) * 0.2;
        var ny = Math.cos(u - v * 2) * 0.5 + Math.cos(u * 2 + v * 3 + 0.7) * 0.3 + Math.cos(u * 4 - v * 5 + 1.9) * 0.2;
        var i = (y * size + x) * 4;
        d[i] = Math.round((nx * 0.5 + 0.5) * 255);
        d[i + 1] = Math.round((ny * 0.5 + 0.5) * 255);
        d[i + 2] = 128;
        d[i + 3] = 255;
      }
    }
    ctx.putImageData(img, 0, 0);
    return PIXI.Texture.from(c);
  }

  /* 复刻 CSS 的 `background: center 40% / cover` */
  function fit() {
    var s = vp(), t = bg.texture;
    var k = Math.max(s.w / t.width, s.h / t.height);
    bg.scale.set(k);
    bg.x = (s.w - t.width * k) * 0.5;
    bg.y = (s.h - t.height * k) * 0.4;
  }

  function addRing(x, y, strength) {
    rings.push({ x: x, y: y, age: 0, life: 0.9 + strength * 0.5, r0: 3, r1: 46 + strength * 70 });
    if (rings.length > 40) rings.shift();
  }

  function drop(wave, strength) {
    var s = vp();
    var x = rand(0, s.w), y = rand(0, s.h);
    wave.f.center = [x, y];
    wave.f.time = 0;
    wave.wait = rand(wave.every[0], wave.every[1]);
    addRing(x, y, strength);
  }

  function build(tex) {
    var s = vp();
    var res = Math.min(window.devicePixelRatio || 1, CFG.maxResolution);
    /* 超大屏上按像素预算降分辨率，避免滤镜开销失控 */
    if (s.w * s.h * res * res > CFG.maxPixels) res = Math.max(1, Math.sqrt(CFG.maxPixels / (s.w * s.h)));

    app = new PIXI.Application({
      width: s.w, height: s.h,
      backgroundAlpha: 0,
      resolution: res,
      autoDensity: true,
      antialias: false,
      powerPreference: 'low-power'
    });
    app.ticker.maxFPS = CFG.maxFps;

    view = app.view;
    view.className = 'rain-canvas';
    view.setAttribute('aria-hidden', 'true');
    document.body.appendChild(view);

    /* WebGL 上下文丢失（集显驱动崩溃、内置浏览器回收显存）时画布会变成一整块黑，
       直接铺满视口盖住背景。这里立刻拆掉，退回 CSS 背景图。 */
    view.addEventListener('webglcontextlost', function (e) {
      e.preventDefault();
      teardown();
    });

    /* 背景图 + 位移贴图放进同一个容器，滤镜挂在容器上 */
    bg = new PIXI.Sprite(tex);
    fit();

    var dtex = makeDisplacementTexture(256);
    dtex.baseTexture.wrapMode = PIXI.WRAP_MODES.REPEAT;
    disp = new PIXI.Sprite(dtex);
    disp.scale.set(CFG.wobbleTile);
    disp.anchor.set(0);

    bgWrap = new PIXI.Container();
    bgWrap.addChild(bg);
    bgWrap.addChild(disp);   // DisplacementFilter 会自己把它设为不可渲染

    var filters = [new PIXI.DisplacementFilter(disp, CFG.wobble)];
    CFG.rain.forEach(function (cfg) {
      var f = new PIXI.filters.ShockwaveFilter([s.w / 2, s.h / 2], cfg, 0);
      filters.push(f);
      var wave = { f: f, every: cfg.every, wait: rand(0, cfg.every[1]) };
      rains.push(wave);
    });
    clickWave = new PIXI.filters.ShockwaveFilter([-9999, -9999], CFG.click, 0);
    filters.push(clickWave);
    bgWrap.filters = filters;

    /* 圆环单独一层，不参与扭曲 */
    ringGfx = new PIXI.Graphics();
    app.stage.addChild(bgWrap);
    app.stage.addChild(ringGfx);

    app.ticker.add(update);
    ready = true;
    document.body.classList.add('rain-on');   // 关掉 CSS 背景图，避免两层叠加
    sync();
  }

  function update() {
    var dt = app.ticker.deltaMS / 1000;
    if (dt > 0.1) dt = 0.1;   // 切回标签页时别一步跳太远

    /* 位移贴图缓慢漂移 → 水面晃动 */
    disp.x += dt * 9;
    disp.y += dt * 5;

    /* 雨滴：冲击波扩散到 radius 后，换个随机位置重新落下 */
    for (var i = 0; i < rains.length; i++) {
      var w = rains[i];
      w.f.time += dt;
      if (w.f.time * w.f.speed > w.f.radius) {
        w.wait -= dt;
        if (w.wait <= 0) drop(w, i === 2 ? 0.45 : 0.8);
      }
    }

    /* 点击的冲击波播完就停 */
    if (clickWave.time * clickWave.speed < clickWave.radius) clickWave.time += dt;

    /* 圆环 */
    if (rings.length) {
      ringGfx.clear();
      for (var j = rings.length - 1; j >= 0; j--) {
        var r = rings[j];
        r.age += dt;
        var k = r.age / r.life;
        if (k >= 1) { rings.splice(j, 1); continue; }
        var e = 1 - Math.pow(1 - k, 2);            // ease-out
        ringGfx.lineStyle(2 - k * 1.4, 0xffffff, CFG.ringAlpha * (1 - k));
        ringGfx.drawCircle(r.x, r.y, r.r0 + (r.r1 - r.r0) * e);
      }
    } else if (ringGfx.geometry.graphicsData.length) {
      ringGfx.clear();
    }
  }

  /* 只在总览页且标签页可见时渲染，其他时候停表省电 */
  function sync() {
    if (!ready) return;
    var on = host.classList.contains('active') && !document.hidden;
    view.style.display = on ? 'block' : 'none';
    if (on) app.ticker.start(); else app.ticker.stop();
  }

  /* 点击落一滴大雨滴 */
  document.addEventListener('pointerdown', function (e) {
    if (!ready || !host.classList.contains('active')) return;
    if (e.pointerType === 'mouse' && e.button !== 0) return;
    clickWave.center = [e.clientX, e.clientY];
    clickWave.time = 0;
    addRing(e.clientX, e.clientY, 1.2);
  }, { passive: true });

  window.addEventListener('resize', function () {
    if (!ready) return;
    var s = vp();
    app.renderer.resize(s.w, s.h);
    fit();
  });

  if (typeof MutationObserver !== 'undefined') {
    new MutationObserver(sync).observe(host, { attributes: true, attributeFilter: ['class'] });
  }
  document.addEventListener('visibilitychange', sync);

  /* 载入背景图。用 data URI，避免 file:// 下纹理被判跨域 */
  var img = new Image();
  img.onload = function () {
    try {
      build(PIXI.Texture.from(img));
    } catch (err) {
      console.warn('[rain] 初始化失败，退回 CSS 背景：', err);
      teardown();
    }
  };
  img.onerror = function () { console.warn('[rain] 背景图载入失败，退回 CSS 背景'); };
  img.src = SRC;
})();
