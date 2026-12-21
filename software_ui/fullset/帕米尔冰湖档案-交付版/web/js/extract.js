/* 水体提取：NDWI = (绿 − 近红外) / (绿 + 近红外) > 阈值，8 邻域连通，最小面积过滤。
   与桌面版「本地影像与提取参数」的默认口径一致（阈值 0.15、最小面积 0.005 km²）。 */
const Extract = (() => {
  function run(nd, bright, opts) {
    const grid = Data.info().grid;
    const rows = grid.rows, cols = grid.cols, res = grid.res;
    const pxAreaKm2 = res * res / 1e6;
    const minPx = Math.max(1, Math.round(opts.minArea / pxAreaKm2));
    const cloudMax = opts.cloud ? Math.round(opts.cloudMax * 255) : 255;

    const n = rows * cols;
    const mask = new Uint8Array(n);
    for (let i = 0; i < n; i++) {
      if (nd[i] > opts.threshold && bright[i] <= cloudMax) mask[i] = 1;
    }

    // 连通域标记（迭代式 BFS，8 邻域）
    const label = new Int32Array(n);
    const stack = new Int32Array(n);
    const comps = [];
    let next = 0;
    for (let start = 0; start < n; start++) {
      if (!mask[start] || label[start]) continue;
      next++;
      let sp = 0;
      stack[sp++] = start;
      label[start] = next;
      const comp = { id: 0, px: 0, sum: 0, edges: 0, r0: rows, r1: -1, c0: cols, c1: -1, sr: 0, sc: 0 };
      while (sp > 0) {
        const i = stack[--sp];
        const r = (i / cols) | 0, c = i - r * cols;
        comp.px++;
        comp.sum += nd[i];
        comp.sr += r; comp.sc += c;
        if (r < comp.r0) comp.r0 = r;
        if (r > comp.r1) comp.r1 = r;
        if (c < comp.c0) comp.c0 = c;
        if (c > comp.c1) comp.c1 = c;
        for (let dr = -1; dr <= 1; dr++) {
          const rr = r + dr;
          if (rr < 0 || rr >= rows) continue;
          for (let dc = -1; dc <= 1; dc++) {
            if (!dr && !dc) continue;
            const cc = c + dc;
            if (cc < 0 || cc >= cols) continue;
            const j = rr * cols + cc;
            if (mask[j] && !label[j]) { label[j] = next; stack[sp++] = j; }
          }
        }
      }
      // 周长在下方统一统计（需要完整 label，避免跨连通域误判）
      comp.labelId = next;
      comps.push(comp);
    }

    // 周长与统计（需要完整 label 后再算，避免跨连通域误判）
    for (let i = 0; i < n; i++) {
      if (!mask[i]) continue;
      const r = (i / cols) | 0, c = i - r * cols;
      const lab = label[i];
      const comp = comps[lab - 1];
      if (r === 0 || !mask[i - cols] || label[i - cols] !== lab) comp.edges++;
      if (r === rows - 1 || !mask[i + cols] || label[i + cols] !== lab) comp.edges++;
      if (c === 0 || !mask[i - 1] || label[i - 1] !== lab) comp.edges++;
      if (c === cols - 1 || !mask[i + 1] || label[i + 1] !== lab) comp.edges++;
    }

    const lakes = [];
    for (const comp of comps) {
      if (comp.px < minPx) continue;
      const cr = comp.sr / comp.px, cc = comp.sc / comp.px;
      const ll = Data.lonLat(cr, cc);
      lakes.push({
        px: comp.px,
        area: comp.px * pxAreaKm2,
        perimeter: comp.edges * res / 1000,
        meanNdwi: comp.sum / comp.px,
        row: cr, col: cc,
        lon: ll[0], lat: ll[1],
        bbox: { r0: comp.r0, r1: comp.r1, c0: comp.c0, c1: comp.c1 },
        label: comp.labelId
      });
    }
    lakes.sort((a, b) => b.area - a.area);
    lakes.forEach((l, i) => { l.id = i + 1; });

    const total = lakes.reduce((s, l) => s + l.area, 0);
    return { mask, label, lakes, total, threshold: opts.threshold, minArea: opts.minArea };
  }

  /* 把提取结果画成覆盖层：蓝色半透明水体 + 白色轮廓，选中水体高亮 */
  function overlay(result, selectedId) {
    const grid = Data.info().grid;
    const rows = grid.rows, cols = grid.cols;
    const cv = document.createElement('canvas');
    cv.width = cols; cv.height = rows;
    const ctx = cv.getContext('2d');
    const img = ctx.createImageData(cols, rows);
    const d = img.data;
    const { mask, label } = result;
    let selLabel = 0;
    if (selectedId) {
      const l = result.lakes.find(x => x.id === selectedId);
      if (l) selLabel = l.label;
    }
    for (let i = 0; i < mask.length; i++) {
      if (!mask[i]) continue;
      const r = (i / cols) | 0, c = i - r * cols;
      const edge = r === 0 || c === 0 || r === rows - 1 || c === cols - 1 ||
        !mask[i - 1] || !mask[i + 1] || !mask[i - cols] || !mask[i + cols];
      const sel = selLabel && label[i] === selLabel;
      const o = i * 4;
      if (edge) {
        d[o] = sel ? 255 : 255; d[o + 1] = sel ? 214 : 255; d[o + 2] = sel ? 102 : 255; d[o + 3] = 235;
      } else if (sel) {
        d[o] = 255; d[o + 1] = 196; d[o + 2] = 61; d[o + 3] = 150;
      } else {
        d[o] = 40; d[o + 1] = 120; d[o + 2] = 255; d[o + 3] = 120;
      }
    }
    ctx.putImageData(img, 0, 0);
    return cv;
  }

  return { run, overlay };
})();
