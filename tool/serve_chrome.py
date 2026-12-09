#!/usr/bin/env python3
"""Serve the Flutter web build and proxy the API to the Swapify deployment."""

import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parent.parent
UPSTREAM = 'https://muh-alfi-swapify.pws.cs.ui.ac.id'


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


class Handler(SimpleHTTPRequestHandler):
    protocol_version = 'HTTP/1.1'

    def _valid_host(self):
        return self.headers.get('Host') in {
            f'localhost:{self.server.server_port}',
            f'127.0.0.1:{self.server.server_port}',
        }

    def _handle(self):
        if not self._valid_host():
            self.send_error(400, 'Invalid host')
            return
        if not self.path.startswith(('/api/v1/', '/chat/rooms/')):
            if self.command == 'GET':
                super().do_GET()
            elif self.command == 'HEAD':
                super().do_HEAD()
            else:
                self.send_error(404)
            return

        host = self.headers['Host']
        if self.command not in ('GET', 'HEAD'):
            if self.headers.get('Origin') != f'http://{host}':
                self.send_error(403, 'Invalid origin')
                return
        length = int(self.headers.get('Content-Length', '0'))
        if length > 6 * 1024 * 1024:
            self.send_error(413)
            return
        data = self.rfile.read(length) if length else None
        headers = {}
        for name in ('Accept', 'Authorization', 'Content-Type', 'Cookie', 'X-CSRFToken'):
            if name in self.headers:
                headers[name] = self.headers[name]
        if self.command not in ('GET', 'HEAD'):
            headers['Origin'] = UPSTREAM
            headers['Referer'] = UPSTREAM + '/'
        request = urllib.request.Request(
            UPSTREAM + self.path, data=data, headers=headers, method=self.command
        )
        opener = urllib.request.build_opener(NoRedirect())
        try:
            response = opener.open(request, timeout=30)
        except urllib.error.HTTPError as error:
            response = error
        except (urllib.error.URLError, TimeoutError, OSError):
            self.send_error(502, 'Could not connect to the Swapify API')
            return
        with response:
            body = response.read()
            self.send_response(response.status)
            for name in ('Content-Type', 'Cache-Control', 'Allow', 'Retry-After'):
                for value in response.headers.get_all(name, []):
                    self.send_header(name, value)
            for cookie in response.headers.get_all('Set-Cookie', []):
                self.send_header('Set-Cookie', cookie)
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            if self.command != 'HEAD':
                self.wfile.write(body)

    do_GET = _handle
    do_HEAD = _handle
    do_POST = _handle
    do_PATCH = _handle
    do_PUT = _handle
    do_DELETE = _handle


def main():
    global UPSTREAM
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=8765)
    parser.add_argument('--skip-build', action='store_true')
    parser.add_argument(
        '--upstream',
        default=UPSTREAM,
        help='backend to forward API requests to, e.g. http://127.0.0.1:8000',
    )
    args = parser.parse_args()
    UPSTREAM = args.upstream.rstrip('/')
    if not args.skip_build:
        command = 'flutter build web' if sys.platform == 'win32' else [
            'flutter',
            'build',
            'web',
        ]
        subprocess.run(
            command,
            cwd=ROOT,
            check=True,
            shell=sys.platform == 'win32',
        )
    web_build = ROOT / 'build' / 'web'
    if not (web_build / 'index.html').exists():
        sys.exit('Web build not found. Run without --skip-build.')
    handler = partial(Handler, directory=str(web_build))
    server = ThreadingHTTPServer(('127.0.0.1', args.port), handler)
    print(f'Forwarding API requests to {UPSTREAM}')
    print(f'Open http://127.0.0.1:{args.port} in Chrome (Ctrl+C to stop).', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
