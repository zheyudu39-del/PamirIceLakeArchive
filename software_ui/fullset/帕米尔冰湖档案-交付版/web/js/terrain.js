/* 三维地形回放：Copernicus GLO-30 地形 + 当期实测水体（three.js） */
class Terrain3D {
  constructor(canvas) {
    this.canvas = canvas;
    this.built = false;
    this.az = -0.6;
    this.el = 0.72;
    this.dist = 1.0;
    this.exaggeration = 1.6;
    this._bind();
  }

  async build() {
    const info = Data.info();
    const { dem, demMap } = await Data.loadDem();
    const rows = info.dem.rows, cols = info.dem.cols;
    const zmin = info.dem.zmin, zmax = info.dem.zmax;
    const latMid = info.dem.lat0 - rows * info.dem.d / 2;
    const dx = info.dem.d * 111320 * Math.cos(latMid * Math.PI / 180);
    const dz = info.dem.d * 110574;
    this.dem = dem; this.demMap = demMap; this.rows = rows; this.cols = cols;
    this.dx = dx; this.dz = dz;
    this.width = cols * dx; this.depth = rows * dz;
    this.height = (zmax - zmin) * this.exaggeration;

    const n = rows * cols;
    const pos = new Float32Array(n * 3);
    const base = new Float32Array(n * 3);
    for (let r = 0; r < rows; r++) {
      for (let c = 0; c < cols; c++) {
        const i = r * cols + c;
        pos[i * 3] = (c - cols / 2) * dx;
        pos[i * 3 + 1] = (dem[i] - zmin) * this.exaggeration;
        pos[i * 3 + 2] = (r - rows / 2) * dz;
        const t = (dem[i] - zmin) / (zmax - zmin);
        // 低处偏灰绿，高处偏浅灰白
        base[i * 3] = 0.42 + 0.40 * t;
        base[i * 3 + 1] = 0.47 + 0.40 * t;
        base[i * 3 + 2] = 0.44 + 0.42 * t;
      }
    }
    this.base = base;

    const idx = new Uint32Array((rows - 1) * (cols - 1) * 6);
    let k = 0;
    for (let r = 0; r < rows - 1; r++) {
      for (let c = 0; c < cols - 1; c++) {
        const a = r * cols + c, b = a + 1, d = a + cols, e = d + 1;
        idx[k++] = a; idx[k++] = d; idx[k++] = b;
        idx[k++] = b; idx[k++] = d; idx[k++] = e;
      }
    }

    const geo = new THREE.BufferGeometry();
    geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    geo.setAttribute('color', new THREE.BufferAttribute(new Float32Array(base), 3));
    geo.setIndex(new THREE.BufferAttribute(idx, 1));
    geo.computeVertexNormals();

    const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
    this.mesh = new THREE.Mesh(geo, mat);

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x0d0e10);
    this.scene.add(this.mesh);
    this.scene.add(new THREE.AmbientLight(0xffffff, 0.72));
    const sun = new THREE.DirectionalLight(0xffffff, 1.15);
    sun.position.set(-0.6, 1.0, -0.45);
    this.scene.add(sun);

    this.camera = new THREE.PerspectiveCamera(38, 1, 10, 200000);
    this.renderer = new THREE.WebGLRenderer({ canvas: this.canvas, antialias: true });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));

    this.built = true;
    this.resize();
    this.resetView();
  }

  setMask(mask) {
    if (!this.built) return;
    const col = this.mesh.geometry.attributes.color;
    const arr = col.array;
    const { demMap, base } = this;
    for (let i = 0; i < demMap.length; i++) {
      const s = demMap[i];
      const water = s !== 0xFFFFFFFF && mask[s];
      const o = i * 3;
      if (water) { arr[o] = 0.20; arr[o + 1] = 0.72; arr[o + 2] = 1.0; }
      else { arr[o] = base[o]; arr[o + 1] = base[o + 1]; arr[o + 2] = base[o + 2]; }
    }
    col.needsUpdate = true;
    this.render();
  }

  resize() {
    if (!this.built) return;
    const r = this.canvas.getBoundingClientRect();
    const w = Math.max(50, r.width), h = Math.max(50, r.height);
    this.renderer.setSize(w, h, false);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.render();
  }

  resetView() {
    this.az = -0.6; this.el = 0.66;
    this.dist = Math.max(this.width, this.depth) * 1.08;
    this.render();
  }

  render() {
    if (!this.built) return;
    const cy = this.height * 0.35;
    const cx = Math.sin(this.az) * Math.cos(this.el) * this.dist;
    const cz = Math.cos(this.az) * Math.cos(this.el) * this.dist;
    const cyy = cy + Math.sin(this.el) * this.dist;
    this.camera.position.set(cx, cyy, cz);
    this.camera.lookAt(0, cy, 0);
    this.renderer.render(this.scene, this.camera);
  }

  _bind() {
    const cv = this.canvas;
    let drag = null;
    cv.addEventListener('mousedown', e => { drag = { x: e.clientX, y: e.clientY, az: this.az, el: this.el }; cv.style.cursor = 'grabbing'; });
    window.addEventListener('mousemove', e => {
      if (!drag) return;
      this.az = drag.az - (e.clientX - drag.x) * 0.008;
      this.el = Math.min(1.45, Math.max(0.12, drag.el + (e.clientY - drag.y) * 0.006));
      this.render();
    });
    window.addEventListener('mouseup', () => { drag = null; cv.style.cursor = 'grab'; });
    cv.addEventListener('wheel', e => {
      e.preventDefault();
      this.dist = Math.min(this.width * 4, Math.max(this.width * 0.25, this.dist * (e.deltaY > 0 ? 1.12 : 1 / 1.12)));
      this.render();
    }, { passive: false });
    window.addEventListener('resize', () => this.resize());
  }
}
