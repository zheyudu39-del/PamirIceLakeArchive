/* 版本开关（改完刷新页面即可生效）

   showDownload: true  → 完整版：顶栏「下载安装包」、总览下载卡片、帮助文档里的安装说明全部显示
   showDownload: false → 分享展示版：页面与帮助文档里不出现任何安装包下载入口

   安装包在 web/downloads/ 里（ZIP + SHA-256 + package.json + package.js）。
   如果把安装包移出 web/，记得同时把开关改成 false，否则下载按钮会失效。

   这个文件在 <head> 里加载，会在首屏渲染前给 <html> 加上 .no-download，
   所以隐藏是瞬间生效的，不会闪一下再消失。 */
window.APP_CONFIG = {
  showDownload: true
};

(function () {
  var show = !!(window.APP_CONFIG && window.APP_CONFIG.showDownload);
  document.documentElement.classList.toggle('no-download', !show);
})();
