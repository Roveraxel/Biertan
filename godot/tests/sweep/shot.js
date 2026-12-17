// node shot.js <jobs.json> <outdir>
// jobs: [{"name": "sighisoara_spawn", "q": "level=sighisoara&at=4500,3300"}, ...]
// One browser; each job loads the game with ?<q>&fast&freeze, waits until game time is frozen, then saves <outdir>/<name>.png
// and appends the game's console (LAYOUT/WATCH/errors) to <outdir>/<name>.log.
const puppeteer = require('puppeteer-core');
const fs = require('fs');
const [,, jobsFile, outDir] = process.argv;
const jobs = JSON.parse(fs.readFileSync(jobsFile, 'utf8'));
const BASE = process.env.SWEEP_URL || 'http://localhost:8765/index.html';
(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  // the local server dies with the session: start it when nothing answers on :8765
  if (!process.env.SWEEP_URL) {
    const up = await fetch(BASE, { method: 'HEAD' }).then(() => true, () => false);
    if (!up) {
      const { spawn } = require('child_process');
      spawn('python3', ['-m', 'http.server', '8765'], { cwd: require('path').join(__dirname, '../../build/web'), detached: true, stdio: 'ignore' }).unref();
      await new Promise(r => setTimeout(r, 1500));
    }
  }
  const browser = await puppeteer.launch({
    executablePath: '/usr/bin/google-chrome', headless: 'new',
    args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--window-size=1280,800'],
  });
  for (const job of jobs) {
    const page = await browser.newPage();
    await page.setViewport({ width: 1280, height: 800 });
    const log = [];
    page.on('console', m => log.push(m.text()));
    page.on('pageerror', e => log.push('PAGEERROR ' + e.message));
    const t0 = Date.now();
    try {
      await page.goto(`${BASE}?${job.q}&fast&freeze&r=${Math.random()}`, { waitUntil: 'load', timeout: 120000 });
      await page.waitForFunction('window.__frozen === true', { timeout: 150000, polling: 500 });
      await new Promise(r => setTimeout(r, 1500));   // two more rendered frames after the freeze
      await page.screenshot({ path: `${outDir}/${job.name}.png` });
      console.log(`ok   ${job.name} ${((Date.now() - t0) / 1000).toFixed(0)}s`);
    } catch (e) {
      console.log(`FAIL ${job.name} ${e.message.split('\n')[0]}`);
      log.push('SWEEP FAIL ' + e.message);
      try { await page.screenshot({ path: `${outDir}/${job.name}.png` }); } catch (_) {}
    }
    fs.writeFileSync(`${outDir}/${job.name}.log`, log.join('\n'));
    await page.close();
  }
  await browser.close();
})();
