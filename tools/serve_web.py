#!/usr/bin/env python3
"""局域网 Web 预览服务：gzip 预压缩 + 条件请求缓存 + HTTP/1.1。

用法：python3 tools/serve_web.py [--port 8008] [--bind 0.0.0.0] [--root build/web]
只依赖 Python 标准库。
"""
import argparse
import email.utils
import gzip
import json
import mimetypes
import os
import shutil
import socket
import ssl
import subprocess
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "build" / "web"
# 学科平台外部接口：/api/ext/stone* 由本服务同源转发，钥匙只在服务端注入，不下发到网页。
STONE_UPSTREAM = "http://127.0.0.1:8765"
STONE_PREFIX = "/api/ext/stone"
STONE_POINT_PATH = STONE_PREFIX + "/point"
STONE_REWARD_DELTA = 5  # 本代理只允许「击杀妖魔 +5 灵石」这一种加分，拒绝任意加减
DEFAULT_TOKEN_FILE = Path(__file__).resolve().parent.parent.parent / "学科复习法" / "data" / "ext_token.txt"

# 这些扩展名会被预压缩成 .gz（Godot 的 wasm/pck 都是文本友好型，压缩收益很大）
COMPRESSIBLE = {".html", ".js", ".wasm", ".pck", ".css", ".json", ".svg", ".txt"}
MIME = {
    ".html": "text/html; charset=utf-8",
    ".js": "text/javascript; charset=utf-8",
    ".wasm": "application/wasm",
    ".pck": "application/octet-stream",
    ".css": "text/css; charset=utf-8",
    ".json": "application/json; charset=utf-8",
    ".svg": "image/svg+xml",
    ".png": "image/png",
    ".ico": "image/x-icon",
    ".txt": "text/plain; charset=utf-8",
}

_lock = threading.Lock()


def ensure_gzip(path: Path) -> Path | None:
    """返回 path.gz；源文件比 .gz 新时重新压缩。非压缩类型返回 None。"""
    if path.suffix.lower() not in COMPRESSIBLE:
        return None
    gz = path.with_name(path.name + ".gz")
    with _lock:
        if not gz.exists() or gz.stat().st_mtime < path.stat().st_mtime:
            tmp = gz.with_name(gz.name + ".tmp")
            with open(path, "rb") as src, gzip.open(tmp, "wb", compresslevel=6) as dst:
                while True:
                    chunk = src.read(1 << 20)
                    if not chunk:
                        break
                    dst.write(chunk)
            os.replace(tmp, gz)
    return gz


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "GodotWebPreview/1.0"

    def log_message(self, fmt, *args):
        print(time.strftime("%H:%M:%S"), self.address_string(), fmt % args, flush=True)

    def _resolve(self) -> Path | None:
        url = urllib.parse.urlsplit(self.path)
        rel = urllib.parse.unquote(url.path)
        if rel in ("", "/"):
            rel = "/index.html"
        target = (self.server.root / rel.lstrip("/")).resolve()
        try:
            target.relative_to(self.server.root)
        except ValueError:
            return None
        return target if target.is_file() else None

    def _send(self, send_body: bool) -> None:
        path = self._resolve()
        if path is None:
            body = b"404 not found"
            self.send_response(404)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            if send_body:
                self.wfile.write(body)
            return

        gz = ensure_gzip(path)
        use_gz = gz is not None and "gzip" in (self.headers.get("Accept-Encoding") or "")
        served = gz if use_gz else path
        st = served.stat()
        etag = f'W/"{st.st_mtime_ns:x}-{st.st_size:x}"'

        # 条件请求：命中直接 304，避免重复下载 30MB 的 wasm/pck
        inm = self.headers.get("If-None-Match")
        ims = self.headers.get("If-Modified-Since")
        not_modified = False
        if inm is not None:
            not_modified = inm.strip() == etag
        elif ims is not None:
            try:
                not_modified = st.st_mtime <= email.utils.parsedate_to_datetime(ims).timestamp()
            except (TypeError, ValueError):
                not_modified = False

        self.send_response(304 if not_modified else 200)
        if not_modified:
            self.send_header("ETag", etag)
            self.send_header("Cache-Control", "no-cache")
            self.end_headers()
            return

        ctype = MIME.get(path.suffix.lower())
        if ctype is None:
            ctype = mimetypes.guess_type(path.name)[0] or "application/octet-stream"
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(st.st_size))
        self.send_header("Last-Modified", email.utils.formatdate(st.st_mtime, usegmt=True))
        self.send_header("ETag", etag)
        self.send_header("Cache-Control", "no-cache")
        if gz is not None:
            self.send_header("Vary", "Accept-Encoding")
            if use_gz:
                self.send_header("Content-Encoding", "gzip")
        self.end_headers()
        if send_body:
            with open(served, "rb") as f:
                while True:
                    chunk = f.read(1 << 20)
                    if not chunk:
                        break
                    self.wfile.write(chunk)

    def _is_stone(self) -> bool:
        return urllib.parse.urlsplit(self.path).path.startswith(STONE_PREFIX)

    def _send_json(self, status: int, obj: dict, send_body: bool, extra: dict | None = None) -> None:
        data = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if send_body:
            self.wfile.write(data)

    def _stone_proxy(self, send_body: bool) -> None:
        token = ""
        try:
            token = Path(self.server.stone_token_file).read_text(encoding="utf-8").strip()
        except OSError:
            token = ""
        cors = {"Access-Control-Allow-Origin": "*"}
        if not token:
            self._send_json(500, {"ok": False, "error": "no_key_file", "detail": "服务器上找不到外部接口钥匙文件"}, send_body, cors)
            return
        length = int(self.headers.get("Content-Length") or 0)
        req_body = self.rfile.read(length) if length > 0 else None
        path = urllib.parse.urlsplit(self.path).path
        if path == STONE_POINT_PATH:
            if self.command != "POST":
                self._send_json(405, {"ok": False, "error": "method_not_allowed"}, send_body, cors)
                return
            try:
                payload = json.loads((req_body or b"").decode("utf-8"))
            except Exception:
                self._send_json(400, {"ok": False, "error": "bad_json"}, send_body, cors)
                return
            delta = payload.get("delta") if isinstance(payload, dict) else None
            ref = payload.get("ref") if isinstance(payload, dict) else None
            if isinstance(delta, bool) or delta != STONE_REWARD_DELTA:
                self._send_json(403, {"ok": False, "error": "forbidden", "detail": "代理只允许 +5 灵石奖励"}, send_body, cors)
                return
            if not isinstance(ref, str) or not ref.startswith("wd-") or len(ref) > 80:
                self._send_json(403, {"ok": False, "error": "forbidden", "detail": "需要以 wd- 开头的 ref"}, send_body, cors)
                return
        elif self.command not in ("GET", "HEAD"):
            self._send_json(405, {"ok": False, "error": "method_not_allowed"}, send_body, cors)
            return
        url = STONE_UPSTREAM + self.path
        headers = {
            "X-XKF-Key": token,
            "Content-Type": self.headers.get("Content-Type") or "application/json",
        }
        req = urllib.request.Request(url, data=req_body, headers=headers, method=self.command if self.command in ("GET", "POST") else "GET")
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        try:
            with opener.open(req, timeout=8) as resp:
                status = resp.status
                data = resp.read()
        except urllib.error.HTTPError as e:
            status = e.code
            data = e.read()
        except Exception as e:  # 上游不可达
            self._send_json(502, {"ok": False, "error": "upstream_unreachable", "detail": str(e)[:200]}, send_body, cors)
            return
        try:
            json.loads(data.decode("utf-8"))
            ctype = "application/json; charset=utf-8"
        except Exception:
            ctype = "application/octet-stream"
        self.send_response(status)
        for k, v in cors.items():
            self.send_header(k, v)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        if send_body:
            self.wfile.write(data)

    def do_GET(self):
        if self._is_stone():
            self._stone_proxy(True)
            return
        self._send(True)

    def do_HEAD(self):
        if self._is_stone():
            self._stone_proxy(False)
            return
        self._send(False)

    def do_POST(self):
        if self._is_stone():
            self._stone_proxy(True)
            return
        self._send_json(405, {"ok": False, "error": "method_not_allowed"}, True)

    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, X-XKF-Key")
        self.send_header("Content-Length", "0")
        self.end_headers()


class Server(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True
    protocol_version = "HTTP/1.1"
    tls_context = None

    def finish_request(self, request, client_address):
        """同一端口兼容 HTTP 与 HTTPS：先窥探首字节，0x16 即 TLS 握手。"""
        conn = request
        try:
            if self.tls_context is not None:
                request.settimeout(2.0)
                first = request.recv(1, socket.MSG_PEEK)
                if first == b"\x16":
                    conn = self.tls_context.wrap_socket(request, server_side=True)
            conn.settimeout(None)
            self.RequestHandlerClass(conn, client_address, self)
        except (ssl.SSLError, OSError):
            pass
        finally:
            try:
                conn.close()
            except OSError:
                pass


def _lan_ips() -> list[str]:
    ips: list[str] = ["127.0.0.1"]
    for iface in ("en0", "en1"):
        try:
            out = subprocess.run(["ipconfig", "getifaddr", iface], capture_output=True, text=True, timeout=2).stdout.strip()
        except Exception:
            out = ""
        if out and out not in ips:
            ips.append(out)
    try:
        resolved = socket.gethostbyname(socket.gethostname())
        if resolved and resolved not in ips:
            ips.append(resolved)
    except OSError:
        pass
    return ips


def _local_names() -> list[str]:
    names = ["localhost"]
    try:
        host = socket.gethostname()
    except OSError:
        host = ""
    if host:
        if host not in names:
            names.append(host)
        if "." not in host and (host + ".local") not in names:
            names.append(host + ".local")
    return names


def _cert_covers(cert_path: Path, ips: list[str], names: list[str]) -> bool:
    try:
        out = subprocess.run(
            ["openssl", "x509", "-in", str(cert_path), "-noout", "-ext", "subjectAltName"],
            capture_output=True, text=True, timeout=5,
        ).stdout
    except Exception:
        return False
    if not out:
        return False
    for ip in ips:
        if f"IP Address:{ip}" not in out:
            return False
    for n in names:
        if f"DNS:{n}" not in out:
            return False
    return True


def ensure_tls_cert(cert_dir: Path) -> tuple[Path, Path] | None:
    """首次启动时生成本机自签证书（带当前局域网 IP 的 SAN）；IP 变化时自动重签。"""
    if shutil.which("openssl") is None:
        return None
    try:
        cert_dir.mkdir(parents=True, exist_ok=True)
    except OSError:
        return None
    cert = cert_dir / "server.crt"
    key = cert_dir / "server.key"
    ips = _lan_ips()
    names = _local_names()
    if cert.exists() and key.exists() and _cert_covers(cert, ips, names):
        return cert, key
    san = ",".join([f"IP:{ip}" for ip in ips] + [f"DNS:{n}" for n in names])
    cn = ips[1] if len(ips) > 1 else "localhost"
    cmd = [
        "openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-sha256", "-days", "825",
        "-keyout", str(key), "-out", str(cert), "-subj", f"/CN={cn}",
        "-addext", f"subjectAltName={san}",
    ]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
    except Exception as e:
        print("TLS 证书生成失败:", e, flush=True)
        return None
    if r.returncode != 0:
        print("TLS 证书生成失败:", (r.stderr or "").strip()[:300], flush=True)
        return None
    try:
        os.chmod(key, 0o600)
    except OSError:
        pass
    print(f"已生成自签证书（{san}）", flush=True)
    return cert, key


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8008)
    ap.add_argument("--bind", default="0.0.0.0")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--stone-token-file", default=os.environ.get("XKF_TOKEN_FILE", str(DEFAULT_TOKEN_FILE)))
    ap.add_argument("--no-tls", action="store_true", help="关闭同端口的 HTTPS 兼容（只提供 HTTP）")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    if not (root / "index.html").is_file():
        raise SystemExit(f"{root} 下没有 index.html，请先执行 Web 导出")
    # 启动时先把可压缩文件压好，避免第一个访问者等压缩
    for p in root.iterdir():
        if p.is_file():
            ensure_gzip(p)

    tls_context = None
    if not args.no_tls:
        pair = ensure_tls_cert(Path(__file__).resolve().parent / "certs")
        if pair is not None:
            try:
                ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
                ctx.minimum_version = ssl.TLSVersion.TLSv1_2
                ctx.load_cert_chain(certfile=str(pair[0]), keyfile=str(pair[1]))
                tls_context = ctx
            except Exception as e:
                print("TLS 初始化失败，仅提供 HTTP:", e, flush=True)

    httpd = Server((args.bind, args.port), Handler)
    httpd.root = root
    httpd.stone_token_file = args.stone_token_file
    httpd.tls_context = tls_context
    scheme_note = "支持 HTTP 与 HTTPS（自签证书）" if tls_context is not None else "仅 HTTP"
    print(f"serving {root} on http://{args.bind}:{args.port}/（{scheme_note}）", flush=True)
    httpd.serve_forever()


if __name__ == "__main__":
    main()
