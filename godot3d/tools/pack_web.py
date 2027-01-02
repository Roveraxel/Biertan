# build/ -> the folder given: the game file cut in pieces (GitHub takes at most 100 MB a file), and a page that reads them back as one. from godot3d/: python3 tools/pack_web.py OUT
import sys,os,shutil,hashlib,json
O=sys.argv[1]; shutil.rmtree(O,ignore_errors=True); os.makedirs(O); N=48*1024*1024
for f in os.listdir('build'):
    if f not in('.gdignore','index.pck','index.html'): shutil.copy('build/'+f,O)
b=open('build/index.pck','rb').read(); h=hashlib.sha1(b).hexdigest()[:10]; names=[]
for i in range(0,len(b),N): names.append(f'town-{h}-{i//N}.bin'); open(f'{O}/{names[-1]}','wb').write(b[i:i+N])
js='''<script>
// the game file comes in pieces; to the engine it is one
(() => { const parts = %s, size = %d, old = window.fetch.bind(window);
window.fetch = (u, o) => { if (!String(u && u.url || u).split('?')[0].endsWith('index.pck')) return old(u, o);
	let i = 0, r = null;
	const s = new ReadableStream({ async pull(c) { for (;;) {
		if (!r) { if (i >= parts.length) { c.close(); return; } const a = await old(parts[i++]); if (!a.ok) throw new Error('piece ' + i + ': ' + a.status); r = a.body.getReader(); }
		const q = await r.read(); if (q.done) { r = null; continue; } c.enqueue(q.value); return; } } });
	return Promise.resolve(new Response(s, { status: 200, headers: { 'Content-Length': String(size), 'Content-Type': 'application/octet-stream' } })); }; })();
</script>
'''%(json.dumps(names),len(b))
s=open('build/index.html').read(); assert '<head>' in s; s=s.replace('<head>','<head>\n'+js,1); open(O+'/index.html','w').write(s); print(len(names),'pieces',h)
