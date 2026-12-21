/* 分享：弹出二维码 + 复制链接
   依赖 vendor/qrcode.min.js（qrcode-generator 1.4.4）。
   由 app.js 注入 modal / closeModal，避免重复实现弹窗。 */
window.Share = (() => {
  // 线上公开地址：必须带 sharecode，首次访问才不会被拦
  const ONLINE_URL = 'https://pamir-glacier-lake-workbench.app.workbuddy.host/?sharecode=76UM3JK6SO';
  let deps = {};

  /* 当前页面地址；file:// 无法分享，返回 null */
  function pageUrl() {
    if (location.protocol === 'file:') return null;
    const u = new URL(location.href);
    u.hash = '';
    // 本机服务地址不带参数；分享站要保留 sharecode
    if (!u.searchParams.has('sharecode')) u.search = '';
    return u.toString();
  }

  /* 二维码默认地址：能分享就用当前地址，否则退回线上地址 */
  function defaultUrl() { return pageUrl() || ONLINE_URL; }

  /* 画二维码到 canvas，返回像素边长；失败抛错 */
  function drawQR(canvas, text) {
    if (typeof qrcode !== 'function') throw new Error('二维码库未加载（vendor/qrcode.min.js）');
    const qr = qrcode(0, 'M');           // 0 = 自动选版本，M = 15% 纠错
    qr.addData(text);
    qr.make();
    const n = qr.getModuleCount();
    const quiet = 4;                      // 静区 4 格，扫码更稳
    const target = 512;
    const cell = Math.max(2, Math.floor(target / (n + quiet * 2)));
    const size = cell * (n + quiet * 2);
    canvas.width = canvas.height = size;
    const ctx = canvas.getContext('2d');
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, size, size);
    ctx.fillStyle = '#12161f';
    for (let r = 0; r < n; r++) {
      for (let c = 0; c < n; c++) {
        if (qr.isDark(r, c)) ctx.fillRect((c + quiet) * cell, (r + quiet) * cell, cell, cell);
      }
    }
    return size;
  }

  function copyText(text, input) {
    const done = ok => ok;
    if (navigator.clipboard && window.isSecureContext) {
      return navigator.clipboard.writeText(text).then(() => true, () => fallback());
    }
    return Promise.resolve(fallback());

    function fallback() {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.setAttribute('readonly', '');
      ta.style.cssText = 'position:fixed;left:-9999px;top:0;opacity:0';
      document.body.appendChild(ta);
      ta.select();
      let ok = false;
      try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
      ta.remove();
      if (!ok && input) { input.focus(); input.select(); }
      return ok;
    }
  }

  function contextNote() {
    const h = location.hostname;
    if (location.protocol === 'file:') {
      return '当前是直接双击打开的本地文件，只有这台电脑能看。二维码默认指向线上地址；想给别人看本机服务，请先运行「启动局域网服务」。';
    }
    if (h === 'localhost' || h === '127.0.0.1' || /^10\./.test(h) || /^192\.168\./.test(h) || /^172\.(1[6-9]|2\d|3[01])\./.test(h)) {
      return '当前是本机/局域网地址，只有与这台电脑在同一网络下的设备能扫码打开。要让外网的人访问，请换成线上地址。';
    }
    if (h.indexOf('workbuddy.host') >= 0) {
      return '这是线上地址。首次访问必须带完整参数，二维码里已经包含；浏览器拿到凭证后约 30 天内可直接打开裸域名。';
    }
    return '二维码内容就是上面的地址，可直接修改，二维码会实时更新。';
  }

  function open() {
    const url = defaultUrl();
    const page = pageUrl();
    const body =
      '<div class="share">' +
        '<div class="share-qr"><canvas id="shareCanvas" width="512" height="512" aria-label="分享二维码"></canvas>' +
        '<div class="share-scan">手机相机 / 微信扫一扫</div></div>' +
        '<div class="share-side">' +
          '<label class="share-label" for="shareUrl">分享地址（可改成任意地址，二维码实时更新）</label>' +
          '<input class="share-input" id="shareUrl" type="text" spellcheck="false" autocomplete="off">' +
          '<div class="share-btns">' +
            '<button class="btn btn-outline" id="shareCopy">复制链接</button>' +
            '<button class="btn btn-outline" id="sharePng">保存二维码图片</button>' +
          '</div>' +
          '<div class="share-btns">' +
            (page && page !== ONLINE_URL ? '<button class="btn btn-ghost" id="shareOnline">换成线上地址</button>' : '') +
            (page && page !== ONLINE_URL ? '<button class="btn btn-ghost" id="sharePage">换成本页地址</button>' : '') +
          '</div>' +
          '<p class="share-note" id="shareNote"></p>' +
          '<p class="share-tip" id="shareTip"></p>' +
        '</div>' +
      '</div>';

    deps.modal('分享这个网页', body,
      '<button class="btn btn-outline" data-close>关闭</button>' +
      '<button class="btn btn-primary" id="shareCopyFoot">复制链接</button>');

    const cv = document.getElementById('shareCanvas');
    const input = document.getElementById('shareUrl');
    const note = document.getElementById('shareNote');
    const tip = document.getElementById('shareTip');
    input.value = url;
    tip.textContent = contextNote();

    function refresh(text) {
      const t = (text || '').trim();
      if (!t) { note.textContent = '地址为空，无法生成二维码。'; note.className = 'share-note err'; return; }
      try {
        drawQR(cv, t);
        note.textContent = '二维码已更新，共 ' + t.length + ' 个字符。';
        note.className = 'share-note ok';
      } catch (e) {
        note.textContent = '二维码生成失败：' + (e && e.message ? e.message : e) + '。地址太长时请换一个更短的地址。';
        note.className = 'share-note err';
      }
    }
    refresh(url);

    let timer = null;
    input.addEventListener('input', () => { clearTimeout(timer); timer = setTimeout(() => refresh(input.value), 180); });

    const doCopy = () => {
      const t = input.value.trim();
      copyText(t, input).then(ok => {
        const b = document.getElementById('shareCopy');
        if (ok) { note.textContent = '链接已复制到剪贴板。'; note.className = 'share-note ok'; if (b) b.textContent = '已复制 ✓'; }
        else { note.textContent = '浏览器不允许自动复制，已选中地址，请按 Ctrl+C 复制。'; note.className = 'share-note err'; }
      });
    };
    document.getElementById('shareCopy').onclick = doCopy;
    const foot = document.getElementById('shareCopyFoot');
    if (foot) foot.onclick = doCopy;

    document.getElementById('sharePng').onclick = () => {
      try {
        const a = document.createElement('a');
        a.href = cv.toDataURL('image/png');
        a.download = '喀什冰湖-分享二维码.png';
        document.body.appendChild(a);
        a.click();
        a.remove();
        note.textContent = '二维码图片已保存。';
        note.className = 'share-note ok';
      } catch (e) {
        note.textContent = '保存失败：' + (e && e.message ? e.message : e);
        note.className = 'share-note err';
      }
    };

    const on = document.getElementById('shareOnline');
    if (on) on.onclick = () => { input.value = ONLINE_URL; refresh(ONLINE_URL); };
    const pg = document.getElementById('sharePage');
    if (pg) pg.onclick = () => { input.value = page; refresh(page); };
  }

  function init(d) { deps = d || {}; }

  return { init, open, defaultUrl, pageUrl, ONLINE_URL };
})();
