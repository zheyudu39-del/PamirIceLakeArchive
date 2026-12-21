/* 点击水波：全站生效。
   监听 pointerdown，在点击坐标生成两圈扩散涟漪，动画结束后移除。
   涟漪层 pointer-events:none，不拦截任何点击，也不影响地图拖拽与三维旋转。 */
(function () {
  let layer = null;
  const reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  function ensureLayer() {
    if (layer) return layer;
    layer = document.createElement('div');
    layer.className = 'ripple-layer';
    layer.setAttribute('aria-hidden', 'true');
    document.body.appendChild(layer);
    return layer;
  }

  function spawn(x, y) {
    const host = ensureLayer();
    for (let i = 0; i < 2; i++) {
      const el = document.createElement('span');
      el.className = i === 0 ? 'ripple' : 'ripple ripple-2';
      el.style.left = x + 'px';
      el.style.top = y + 'px';
      el.addEventListener('animationend', () => el.remove(), { once: true });
      host.appendChild(el);
      // 兜底：动画被系统设置掐短时也要清掉，避免节点堆积
      setTimeout(() => el.remove(), 1500);
    }
  }

  document.addEventListener('pointerdown', e => {
    if (reduce) return;
    // Pixi 雨滴接管后（总览页），点击水波由 Pixi 的冲击波负责，这里不再叠加
    if (document.body.classList.contains('rain-on')) return;
    // 只响应主键 / 触摸 / 笔
    if (e.pointerType === 'mouse' && e.button !== 0) return;
    spawn(e.clientX, e.clientY);
  }, { passive: true });
})();
