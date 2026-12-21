@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo 正在启动冰湖工作台网页演示版...

where python >nul 2>nul
if not errorlevel 1 (
  start "" http://127.0.0.1:8765/index.html
  python -m http.server 8765 --bind 127.0.0.1
  goto :end
)

where py >nul 2>nul
if not errorlevel 1 (
  start "" http://127.0.0.1:8765/index.html
  py -3 -m http.server 8765 --bind 127.0.0.1
  goto :end
)

echo 没找到 Python。没关系：直接双击 index.html 就能打开网页版，功能完全一样。
echo 想要 http://127.0.0.1:8765/ 这种地址的话，先安装 Python 3，并勾选 "Add python.exe to PATH"。
pause
exit /b 1

:end
echo.
echo 本地服务已停止。
pause
