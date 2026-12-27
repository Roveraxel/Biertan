# Serves a folder the way GitHub Pages does: .pck, .wasm, .js gzipped with Content-Encoding. usage: gzip_server.py port folder
import http.server,gzip,sys,os
os.chdir(sys.argv[2]); C={}
class H(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        p=self.path.split('?')[0].lstrip('/') or 'index.html'
        if p.endswith(('.pck','.wasm','.js')) and os.path.exists(p) and 'gzip' in self.headers.get('Accept-Encoding',''):
            k=(p,os.path.getmtime(p)); b=C.setdefault(k,gzip.compress(open(p,'rb').read(),1)); self.send_response(200); self.send_header('Content-Type',self.guess_type(p)); self.send_header('Content-Encoding','gzip'); self.send_header('Content-Length',str(len(b))); self.end_headers(); self.wfile.write(b)
        else: super().do_GET()
    def log_message(self,*a): pass
http.server.ThreadingHTTPServer(('',int(sys.argv[1])),H).serve_forever()
