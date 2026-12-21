@echo off
chcp 65001 >nul
cd /d "%~dp0"
title 冰湖工作台 · 局域网服务

echo 正在启动局域网服务，请稍候...
echo.

where python >nul 2>nul
if not errorlevel 1 (
  python serve_lan.py --port 8765
  goto :fail
)

where py >nul 2>nul
if not errorlevel 1 (
  py -3 serve_lan.py --port 8765
  goto :fail
)

echo [错误] 没找到 Python，所以局域网服务没法启动。
echo.
echo 三条出路：
echo   1) 只想自己看：直接双击 web\index.html，功能完全一样。
echo   2) 想要 http:// 地址：安装 Python 3，安装时勾选 "Add python.exe to PATH"。
echo   3) 已经装了但没进 PATH：在这个窗口里手写 python.exe 的完整路径，例如
echo      "C:\Users\wxz36\AppData\Local\Programs\Python\Python312\python.exe" serve_lan.py
echo.
pause
exit /b 1

:fail
echo.
echo 服务已停止（窗口被关闭或按了 Ctrl+C）。要继续给别人访问，请重新双击本文件。
pause
