/* 影像查看器：缩放、平移、定位、点击拾取 */
class MapView {
  constructor(canvas) {
    this.canvas = canvas;
    this.ctx = canvas.getContext('2d');
    this.img = null;
    this.overlay = null;
    this.layers = { image: true, water: true };
    this.scale = 1;
    this.ox = 0;
    this.oy = 0;
    this.onMove = null;
    this.onClick = null;
    this.onViewChange = null;
    this._bind();
  }

  get grid() { return Data.info().grid; }

  resize() {
    const r = this.canvas.getBoundingClientRect();
    const dpr = window.devicePixelRatio || 1;
    this.canvas.width = Math.max(1, Math.round(r.width * dpr));
    this.canvas.height = Math.max(1, Math.round(r.height * dpr));
    this.dpr = dpr;
    this.w = r.width;
    this.h = r.height;
    // 首次可见（此前宽高为 0）时重新适配，避免沿用隐藏状态下的变换
    if (!this._fitted || !this.w || !this.h) { if (this.w && this.h) this.fit(); else this.draw(); }
    else this.draw();
  }

  setImage(img) { this.img = img; if (img && !img.complete) img.onload = () => this.draw(); this.draw(); }
  setOverlay(cv) { this.overlay = cv; this.draw(); }
  setLayer(name, on) { this.layers[name] = on; this.draw(); }

  fit(pad = 0.98) {
    const g = this.grid;
    const s = Math.min(this.w / g.cols, this.h / g.rows) * pad;
    this.scale = s;
    this.ox = (this.w - g.cols * s) / 2;
    this.oy = (this.h - g.rows * s) / 2;
    this._fitted = true;
    this.draw();
    if (this.onViewChange) this.onViewChange();
  }

  zoomAt(factor, cx, cy) {
    const ns = Math.min(40, Math.max(0.2, this.scale * factor));
    const k = ns / this.scale;
    this.ox = cx - (cx - this.ox) * k;
    this.oy = cy - (cy - this.oy) * k;
    this.scale = ns;
    this.draw();
    if (this.onViewChange) this.onViewChange();
  }

  /* 定位到影像像素范围 */
  locate(bbox, pad = 0.35) {
    const h = (bbox.r1 - bbox.r0 + 1) * (1 + pad * 2);
    const w = (bbox.c1 - bbox.c0 + 1) * (1 + pad * 2);
    const s = Math.min(this.w / Math.max(w, 8), this.h / Math.max(h, 8));
    this.scale = Math.min(40, Math.max(0.2, s));
    const cr = (bbox.r0 + bbox.r1) / 2, cc = (bbox.c0 + bbox.c1) / 2;
    this.ox = this.w / 2 - cc * this.scale;
    this.oy = this.h / 2 - cr * this.scale;
    this.draw();
    if (this.onViewChange) this.onViewChange();
  }

  toPixel(x, y) {
    const col = (x - this.ox) / this.scale;
    const row = (y - this.oy) / this.scale;
    return { row, col };
  }

  draw() {
    const ctx = this.ctx;
    if (!ctx) return;
    ctx.setTransform(this.dpr || 1, 0, 0, this.dpr || 1, 0, 0);
    ctx.fillStyle = '#17181b';
    ctx.fillRect(0, 0, this.w, this.h);
    const g = this.grid;
    ctx.imageSmoothingEnabled = this.scale < 3;
    if (this.img && this.layers.image && this.img.complete && this.img.naturalWidth) {
      ctx.drawImage(this.img, this.ox, this.oy, g.cols * this.scale, g.rows * this.scale);
    }
    if (this.overlay && this.layers.water) {
      ctx.imageSmoothingEnabled = false;
      ctx.drawImage(this.overlay, this.ox, this.oy, g.cols * this.scale, g.rows * this.scale);
    }
  }

  _bind() {
    const cv = this.canvas;
    let drag = null;
    cv.addEventListener('mousedown', e => {
      drag = { x: e.clientX, y: e.clientY, ox: this.ox, oy: this.oy, moved: false };
      cv.classList.add('dragging');
    });
    window.addEventListener('mousemove', e => {
      const r = cv.getBoundingClientRect();
      const inside = e.clientX >= r.left && e.clientX <= r.right && e.clientY >= r.top && e.clientY <= r.bottom;
      if (drag) {
        const dx = e.clientX - drag.x, dy = e.clientY - drag.y;
        if (Math.abs(dx) + Math.abs(dy) > 3) drag.moved = true;
        this.ox = drag.ox + dx;
        this.oy = drag.oy + dy;
        this.draw();
      }
      if (inside && this.onMove) {
        const p = this.toPixel(e.clientX - r.left, e.clientY - r.top);
        const g = this.grid;
        if (p.row >= 0 && p.col >= 0 && p.row < g.rows && p.col < g.cols) {
          const ll = Data.lonLat(p.row, p.col);
          this.onMove(ll, p);
        } else {
          this.onMove(null, p);
        }
      }
    });
    window.addEventListener('mouseup', e => {
      if (!drag) return;
      const moved = drag.moved;
      drag = null;
      cv.classList.remove('dragging');
      if (!moved && this.onClick) {
        const r = cv.getBoundingClientRect();
        const p = this.toPixel(e.clientX - r.left, e.clientY - r.top);
        this.onClick(p);
      }
    });
    cv.addEventListener('wheel', e => {
      e.preventDefault();
      const r = cv.getBoundingClientRect();
      this.zoomAt(e.deltaY < 0 ? 1.15 : 1 / 1.15, e.clientX - r.left, e.clientY - r.top);
    }, { passive: false });
    window.addEventListener('resize', () => this.resize());
  }
}
