"""把烘好的地形纹理写成 QML 能读的 file:// URL。

为什么不是 QQuickImageProvider：Qt Quick 3D 的 ``Texture.source`` 和
``HeightFieldGeometry.source`` 都不认 ``image://`` URL——实测（Qt 6.12，
真实 windows 平台）provider 的 ``requestImage`` 一次都没被调用（calls=0），
贴图是纯白；换 file:// 就正常（贴图 93257 绿色像素、高度图 280546 橙色像素）。

所以这里把 QImage 落成 PNG（``output/terrain_cache/``），返回带 ``?v=N`` 的
file:// URL——换地形后版本号变、URL 变，QML 才会重新读。
"""

from __future__ import annotations

from pathlib import Path

from PySide6.QtCore import QUrl
from PySide6.QtGui import QImage

__all__ = ["TerrainTextureProvider"]

# 不放 tempfile.gettempdir()：实测本机 Python 写不了 TEMP 时会退到 cwd，
# 把 PNG 写进仓库根（git status 立刻变脏）。output/ 是 .gitignore 的跑出来
# 目录，放这里不污染仓库。
_CACHE_DIR = Path(__file__).resolve().parents[2] / "output" / "terrain_cache"


class TerrainTextureProvider:
    """持有当前地形纹理，并把它们落成 PNG 的 file:// URL。"""

    def __init__(self) -> None:
        self._image = QImage()
        self._height_image = QImage()
        self._version = 0

    def set_image(self, image: QImage) -> None:
        self._image = image

    def set_height_image(self, image: QImage) -> None:
        """灰度高度图，供 ``HeightFieldGeometry.source`` 用。

        为什么需要单独一张：``HeightFieldGeometry`` 从图片读高程，
        亮度即高度。用 hillshade 彩图会得到错乱的地形——它读的是
        红通道，而 hillshade 的红通道已经混了明暗。
        """
        self._height_image = image

    def bump(self) -> None:
        """换一次地形就调用一次：版本号 +1，两个 URL 跟着变（QML 才会重读）。"""
        self._version += 1

    def texture_url(self) -> str:
        """山体阴影贴图的 file:// URL，给 ``Texture.source`` 用。"""
        return self._write(self._image, "glof_terrain_texture.png")

    def height_url(self) -> str:
        """高度图的 file:// URL，给 ``HeightFieldGeometry.source`` 用。"""
        return self._write(self._height_image, "glof_terrain_height.png")

    def _write(self, image: QImage, name: str) -> str:
        path = _CACHE_DIR / name
        path.parent.mkdir(parents=True, exist_ok=True)
        if not image.save(str(path), "PNG"):
            return ""
        url = QUrl.fromLocalFile(str(path))
        url.setQuery(f"v={self._version}")
        return url.toString()
