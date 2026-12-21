/* 数据载入：随包 2025 实测示例（由 export_data.py 从桌面版 _internal/data/demo2025 导出）
 *
 * 两条通道，任何一条能走通就用哪条：
 *   1. fetch   → 读 data/scenes.json 与 .bin（http:// 正常服务器）
 *   2. <script>→ 读 wrap_data.py 生成的 .js 包装（file:// 双击，或服务器不提供 .bin 时）
 *
 * 第 2 条不是只给 file:// 用的兜底：有些内置预览/静态托管不返回 .bin（404），
 * 这时页面会「载入示例没反应、影像和三维都出不来」。所以 http 下 fetch 失败也要退回脚本通道。
 */
const Data = (() => {
  let meta = null;
  const ndwiCache = {};
  const brightCache = {};
  const imgCache = {};
  let dem = null;
  let demMap = null;

  const IS_FILE = location.protocol === 'file:';

  /* file:// 下的 script 通道：__binCallback(url, base64) 由包装文件调用 */
  const pending = {};
  window.__binCallback = (url, b64) => { pending[url] = b64; };

  function script(src) {
    return new Promise((resolve, reject) => {
      const s = document.createElement('script');
      s.src = src + (src.indexOf('?') < 0 ? '?t=' : '&t=') + Date.now();
      s.onload = () => { s.remove(); resolve(); };
      s.onerror = () => { s.remove(); reject(new Error('无法读取 ' + src)); };
      document.head.appendChild(s);
    });
  }

  function b64ToBuffer(b64) {
    const bin = atob(b64);
    const out = new Uint8Array(bin.length);
    for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
    return out.buffer;
  }

  async function load() {
    if (!IS_FILE) {
      try {
        const res = await fetch('data/scenes.json');
        if (res.ok) { meta = await res.json(); return meta; }
      } catch (e) { /* 落到下面的脚本通道 */ }
    }
    await script('data/scenes.js');
    if (!window.__SCENES__) throw new Error('无法读取 data/scenes.js');
    meta = window.__SCENES__;
    return meta;
  }

  function info() { return meta; }
  function scenes() { return meta.scenes; }
  function sceneByDate(date) { return meta.scenes.find(s => s.date === date); }

  /* 一旦发现这台服务器不给 .bin，后面的请求直接走脚本通道，不再反复试 */
  let scriptOnly = IS_FILE;

  async function buffer(url) {
    if (!scriptOnly) {
      try {
        const res = await fetch(url);
        if (res.ok) return res.arrayBuffer();
      } catch (e) { /* 服务器不给 .bin，退回脚本通道 */ }
      scriptOnly = true;
    }
    await script(url + '.js');
    const b64 = pending[url];
    delete pending[url];
    if (!b64) throw new Error('无法读取 ' + url);
    return b64ToBuffer(b64);
  }

  async function ndwi(date) {
    if (ndwiCache[date]) return ndwiCache[date];
    const buf = await buffer(sceneByDate(date).ndwi);
    const q = new Uint16Array(buf);
    const out = new Float32Array(q.length);
    for (let i = 0; i < q.length; i++) out[i] = q[i] / 65535 * 2 - 1;
    ndwiCache[date] = out;
    return out;
  }

  async function bright(date) {
    if (brightCache[date]) return brightCache[date];
    const buf = await buffer(sceneByDate(date).bright);
    brightCache[date] = new Uint8Array(buf);
    return brightCache[date];
  }

  function image(date) {
    if (imgCache[date]) return imgCache[date];
    const img = new Image();
    img.src = sceneByDate(date).image;
    imgCache[date] = img;
    return img;
  }

  async function loadDem() {
    if (dem) return { dem, demMap };
    const [a, b] = await Promise.all([
      buffer('data/dem.bin'),
      buffer('data/demSceneMap.bin')
    ]);
    dem = new Float32Array(a);
    demMap = new Uint32Array(b);
    return { dem, demMap };
  }

  /* 影像行列 -> 经纬度（网格四角双线性插值，范围约 5.6 km × 6.8 km，误差可忽略） */
  function lonLat(row, col) {
    const g = meta.grid, c = g.corners;
    const u = col / (g.cols - 1), v = row / (g.rows - 1);
    const lon = (c.ul[0] * (1 - u) + c.ur[0] * u) * (1 - v) + (c.ll[0] * (1 - u) + c.lr[0] * u) * v;
    const lat = (c.ul[1] * (1 - u) + c.ur[1] * u) * (1 - v) + (c.ll[1] * (1 - u) + c.lr[1] * u) * v;
    return [lon, lat];
  }

  /* 经纬度 -> 影像行列（用于点击定位与范围定位） */
  function pixel(lon, lat) {
    const g = meta.grid, c = g.corners;
    let best = null, bestD = Infinity;
    for (let r = 0; r < g.rows; r += 4) {
      for (let cc = 0; cc < g.cols; cc += 4) {
        const p = lonLat(r, cc);
        const d = (p[0] - lon) * (p[0] - lon) + (p[1] - lat) * (p[1] - lat);
        if (d < bestD) { bestD = d; best = [r, cc]; }
      }
    }
    return best;
  }

  return { load, info, scenes, sceneByDate, ndwi, bright, image, loadDem, lonLat, pixel };
})();
