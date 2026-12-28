// node weigh.js "<query>" [cpu slowdown]   — how much a level downloads and how much memory the tab and the graphics take.
const puppeteer = require('puppeteer-core'); const { execSync } = require('child_process');
const BASE = process.env.SWEEP_URL || 'http://localhost:8799/index.html';
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const b = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: 'new', args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--window-size=1280,800'] });
  const p = await b.newPage(); await p.setViewport({ width: 1280, height: 800 });
  const c = await p.createCDPSession(); await c.send('Network.enable'); let window_done = false; const size = {}; const t0 = Date.now();
  const now = k => Math.max(...execSync('ps -eo rss,args').toString().split('\n').filter(l => l.includes('type=' + k)).map(l => parseInt(l) / 1024 | 0));
  p.on('console', m => { const t = m.text(); if (/TOUR done/.test(t)) window_done = true; if (/WEIGH eased|TOUR|SCRIPT ERROR|could not fetch/.test(t)) console.log(((Date.now() - t0) / 1000).toFixed(0) + 's', t.slice(0, 160), '| tab', now('renderer'), 'graphics', now('gpu-process')); });
  c.on('Network.responseReceived', e => { size[e.requestId] = e.response.url.split('/').pop().split('?')[0]; });
  const got = {}; c.on('Network.dataReceived', e => { const n = size[e.requestId]; got[n] = (got[n] || 0) + e.dataLength; });
  await p.evaluateOnNewDocument(() => { const i = WebAssembly.instantiateStreaming, j = WebAssembly.instantiate; const keep = r => { const e = (r.instance || r).exports; for (const k in e) if (e[k] instanceof WebAssembly.Memory) window.__heap = e[k]; return r; };
    WebAssembly.instantiateStreaming = (a, b) => i(a, b).then(keep); WebAssembly.instantiate = (a, b) => j(a, b).then(keep); });
  await p.goto(BASE + '?' + process.argv[2], { waitUntil: 'load', timeout: 120000 }); await p.mouse.click(640, 700);
  let peak = { tab: [0, 0], graphics: [0, 0] }; const secs = +(process.env.SECS || 70);
  for (let i = 0; i < secs; i++) {
    if (window_done) break; await sleep(1000); peak.tab[1] = peak.graphics[1] = 0;
    for (const l of execSync('ps -eo rss,args').toString().split('\n')) {
      const k = /type=renderer/.test(l) ? 'tab' : /type=gpu-process/.test(l) ? 'graphics' : null; if (!k) continue;
      const v = Math.round(parseInt(l) / 1024); peak[k][0] = Math.max(peak[k][0], v); peak[k][1] = Math.max(peak[k][1], v);
    }
  }
  console.log('sound:', await p.evaluate(() => window.biertanTape && window.biertanTape.tell()));
  console.log('downloaded MB', Object.fromEntries(Object.entries(got).filter(x => x[1] > 2e5).map(x => [x[0], +(x[1] / 1e6).toFixed(1)])));
  console.log('game heap MB', await p.evaluate(() => window.__heap ? Math.round(window.__heap.buffer.byteLength / 1e6) : '?'), 'page heap MB', Math.round((await p.metrics()).JSHeapTotalSize / 1e6));
  await c.send('HeapProfiler.enable'); await c.send('HeapProfiler.collectGarbage'); await sleep(3000);
  console.log('after tidying MB', execSync('ps -eo rss,args').toString().split('\n').filter(l => /type=renderer/.test(l)).map(l => Math.round(parseInt(l) / 1024)).join(' '));
  console.log('memory MB [peak, now]', JSON.stringify(peak));
  if (process.env.SHOT) await p.screenshot({ path: process.env.SHOT });
  await b.close();
})();
