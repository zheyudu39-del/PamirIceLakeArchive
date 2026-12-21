/* 面积时序曲线（Canvas 2D） */
const SeriesChart = (() => {
  function draw(canvas, points, opts = {}) {
    const dpr = window.devicePixelRatio || 1;
    const rect = canvas.getBoundingClientRect();
    const W = Math.max(200, rect.width), H = Math.max(120, rect.height);
    canvas.width = Math.round(W * dpr);
    canvas.height = Math.round(H * dpr);
    const ctx = canvas.getContext('2d');
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, W, H);

    const pad = { l: 46, r: 16, t: 12, b: 26 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;
    const maxArea = Math.max(...points.map(p => p.area_km2), 0.05);
    const yMax = niceCeil(maxArea * 1.12);
    const x = i => pad.l + (points.length === 1 ? pw / 2 : pw * i / (points.length - 1));
    const y = v => pad.t + ph - ph * v / yMax;

    // 网格与坐标轴
    ctx.strokeStyle = '#eaeaec';
    ctx.lineWidth = 1;
    ctx.fillStyle = '#727279';
    ctx.font = '11px "Microsoft YaHei UI", sans-serif';
    ctx.textAlign = 'right';
    ctx.textBaseline = 'middle';
    const ticks = 4;
    for (let i = 0; i <= ticks; i++) {
      const v = yMax * i / ticks;
      const yy = Math.round(y(v)) + 0.5;
      ctx.beginPath(); ctx.moveTo(pad.l, yy); ctx.lineTo(pad.l + pw, yy); ctx.stroke();
      ctx.fillText(v.toFixed(2), pad.l - 8, yy);
    }
    ctx.save();
    ctx.translate(12, pad.t + ph / 2);
    ctx.rotate(-Math.PI / 2);
    ctx.textAlign = 'center';
    ctx.fillText('面积 km²', 0, 0);
    ctx.restore();

    ctx.textAlign = 'center';
    ctx.textBaseline = 'top';
    const step = Math.max(1, Math.ceil(points.length / 6));
    points.forEach((p, i) => {
      if (i % step === 0 || i === points.length - 1) {
        ctx.fillText(p.date.slice(5), x(i), pad.t + ph + 8);
      }
    });

    // 满窗平台（最新一期面积）
    const last = points[points.length - 1];
    if (opts.plateau !== false && last.area_km2 > 0) {
      const yy = Math.round(y(last.area_km2)) + 0.5;
      ctx.strokeStyle = '#e08a2c';
      ctx.setLineDash([6, 4]);
      ctx.beginPath(); ctx.moveTo(pad.l, yy); ctx.lineTo(pad.l + pw, yy); ctx.stroke();
      ctx.setLineDash([]);
      ctx.fillStyle = '#e08a2c';
      ctx.textAlign = 'right';
      ctx.textBaseline = 'bottom';
      ctx.fillText('满窗平台 ' + fmt(last.area_km2) + ' km²', pad.l + pw - 4, yy - 4);
    }

    // 折线
    ctx.strokeStyle = '#202124';
    ctx.lineWidth = 1.6;
    ctx.beginPath();
    points.forEach((p, i) => { const px = x(i), py = y(p.area_km2); i ? ctx.lineTo(px, py) : ctx.moveTo(px, py); });
    ctx.stroke();

    // 点
    points.forEach((p, i) => {
      const px = x(i), py = y(p.area_km2);
      const active = opts.activeDate && p.date === opts.activeDate;
      ctx.beginPath();
      ctx.arc(px, py, active ? 5 : 3, 0, Math.PI * 2);
      ctx.fillStyle = active ? '#29292d' : '#ffffff';
      ctx.strokeStyle = '#202124';
      ctx.lineWidth = 1.6;
      ctx.fill(); ctx.stroke();
    });

    // 当前选中日期竖线
    if (opts.activeDate) {
      const i = points.findIndex(p => p.date === opts.activeDate);
      if (i >= 0) {
        ctx.strokeStyle = 'rgba(41,41,45,.25)';
        ctx.beginPath();
        ctx.moveTo(x(i) + 0.5, pad.t); ctx.lineTo(x(i) + 0.5, pad.t + ph);
        ctx.stroke();
      }
    }
  }

  function niceCeil(v) {
    const p = Math.pow(10, Math.floor(Math.log10(v)));
    const n = v / p;
    const s = n <= 1 ? 1 : n <= 2 ? 2 : n <= 2.5 ? 2.5 : n <= 5 ? 5 : 10;
    return s * p;
  }

  function fmt(v) { return v.toFixed(4); }

  function hit(canvas, points, clientX) {
    const rect = canvas.getBoundingClientRect();
    const pad = { l: 46, r: 16 };
    const pw = rect.width - pad.l - pad.r;
    const rel = (clientX - rect.left - pad.l) / pw;
    if (rel < -0.02 || rel > 1.02) return -1;
    return Math.round(rel * (points.length - 1));
  }

  return { draw, hit };
})();
