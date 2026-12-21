# -*- coding: utf-8 -*-
"""把 web/ 目录起成一个局域网可访问的静态服务。

用法：
    python serve_lan.py                 # 默认 8765 端口
    python serve_lan.py --port 9000

只对外提供 web/ 目录，不会暴露工作区里的其他文件。
停止服务：在窗口里按 Ctrl+C。
"""
import argparse
import functools
import os
import re
import socket
import subprocess
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_DIR = os.path.join(HERE, "web")

# 虚拟网卡 / 不可用地址，列出来只会让人困惑
SKIP_ADAPTER = re.compile(r"VMware|WSL|vEthernet|Loopback|蓝牙|Bluetooth|Teredo|ISATAP", re.I)


def lan_ips():
    """返回 [(网卡名, IP)]，只保留真实网卡的 IPv4。"""
    found = []
    try:
        out = subprocess.run(
            ["ipconfig"], capture_output=True, text=True, encoding="gbk", errors="replace"
        ).stdout
    except Exception:
        out = ""

    adapter = ""
    for line in out.splitlines():
        if line and not line[0].isspace() and line.rstrip().endswith(":"):
            adapter = line.strip().rstrip(":")
            continue
        m = re.search(r"IPv4[^:]*:\s*([\d.]+)", line)
        if m:
            ip = m.group(1)
            if ip.startswith("127.") or ip.startswith("169.254."):
                continue
            if SKIP_ADAPTER.search(adapter):
                continue
            found.append((adapter, ip))

    if not found:  # 解析失败时退回到主机名解析
        try:
            for ip in socket.gethostbyname_ex(socket.gethostname())[2]:
                if not ip.startswith(("127.", "169.254.")):
                    found.append(("本机", ip))
        except Exception:
            pass
    return found


class Handler(SimpleHTTPRequestHandler):
    # 内容常改，禁掉缓存，避免别人看到旧版本
    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()

    def log_message(self, fmt, *args):
        # 只记录访问者 IP 和路径，刷屏的静态资源不打印
        if self.path.startswith("/data/") or self.path.startswith("/vendor/") or self.path.startswith("/assets/"):
            return
        sys.stdout.write("  %s  %s\n" % (self.address_string(), fmt % args))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--dir", default=DEFAULT_DIR)
    a = ap.parse_args()

    try:
        sys.stdout.reconfigure(encoding="utf-8", errors="replace", line_buffering=True)
    except Exception:
        pass

    root = os.path.abspath(a.dir)
    if not os.path.isfile(os.path.join(root, "index.html")):
        sys.exit("找不到 index.html：%s" % root)

    handler = functools.partial(Handler, directory=root)

    port = a.port
    httpd = None
    for _ in range(20):  # 端口被占就自动往后找
        try:
            httpd = ThreadingHTTPServer(("0.0.0.0", port), handler)
            break
        except OSError:
            port += 1
    if httpd is None:
        sys.exit("端口都被占用，换一个：python serve_lan.py --port 9000")

    print("=" * 62)
    print("喀什冰湖观测工作台 · 局域网服务已启动")
    print("=" * 62)
    print("提供目录：%s" % root)
    print()
    print("本机访问：")
    print("    http://127.0.0.1:%d/" % port)
    print()
    ips = lan_ips()
    if ips:
        print("同一 WiFi / 局域网下的其他设备访问：")
        for name, ip in ips:
            print("    http://%s:%d/    (%s)" % (ip, port, name))
    else:
        print("没有找到可用的局域网 IP，请检查是否连上了 WiFi / 网线。")
    print()
    print("别人打不开时，按这个顺序排查：")
    print("  1. Windows 防火墙弹窗时选「允许访问」；没弹过就在管理员 PowerShell 里放行：")
    print("     New-NetFirewallRule -DisplayName \"冰湖工作台\" -Direction Inbound -Protocol TCP -LocalPort %d -Action Allow" % port)
    print("  2. 校园网 / 公司网常开「AP 隔离」，同 WiFi 设备互相访问会被直接拦掉。")
    print("     绕过办法：电脑开移动热点，别人连你的热点，再访问 http://192.168.137.1:%d/" % port)
    print("  3. 关掉这个窗口或电脑关机，服务就停了。")
    print()
    print("按 Ctrl+C 停止服务。")
    print("=" * 62)

    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n已停止。")
    finally:
        httpd.server_close()


if __name__ == "__main__":
    main()
