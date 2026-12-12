#!/usr/bin/env python3
import json, base64, secrets, sys
from http.server import HTTPServer, BaseHTTPRequestHandler
from minidex import ROOT, LIMIT, process
TOKEN=secrets.token_urlsafe(24)
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path!='/': self.send_error(404); return
        page=(ROOT/'web'/'index.html').read_text().replace('__LOCAL_TOKEN__',TOKEN).encode()
        self.send_response(200);self.send_header('Content-Type','text/html; charset=utf-8'); self.send_header('Cache-Control','no-store');self.send_header('Content-Security-Policy',"default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'");self.end_headers();self.wfile.write(page)
    def do_POST(self):
        if self.path!='/analyze' or self.headers.get('X-MiniDex-Token')!=TOKEN: self.send_error(403);return
        try:
            n=int(self.headers.get('Content-Length','0'))
            if not 0<n<2*LIMIT: raise ValueError('Limite de requisição.')
            d=json.loads(self.rfile.read(n)); data=base64.b64decode(d['data'],validate=True)
            result=process(data,d.get('mode','rename')); status=200
        except (ValueError,KeyError,RuntimeError,OSError,UnicodeError) as e: result={'error':str(e)}; status=400
        body=json.dumps(result,ensure_ascii=False).encode();self.send_response(status);self.send_header('Content-Type','application/json; charset=utf-8');self.send_header('Cache-Control','no-store');self.end_headers();self.wfile.write(body)
if __name__=='__main__':
    print('MiniDex++: http://127.0.0.1:8765',flush=True); HTTPServer(('127.0.0.1',8765),Handler).serve_forever()
