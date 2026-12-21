// node play.js <steps.json> <outdir>   — loads the game and plays it with the keyboard, taking screenshots.
// steps: [{"q": "level=sighisoara"}, {"wait": 30}, {"hold": "KeyW", "s": 2}, {"press": "KeyE"}, {"shot": "name"}]
const puppeteer = require('puppeteer-core');
const fs = require('fs');
const [,, stepsFile, outDir] = process.argv;
const steps = JSON.parse(fs.readFileSync(stepsFile, 'utf8'));
const BASE = process.env.SWEEP_URL || 'http://localhost:8765/index.html';
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  fs.mkdirSync(outDir, { recursive: true });
  const up = await fetch(BASE, { method: 'HEAD' }).then(() => true, () => false);
  if (!up) {
    require('child_process').spawn('python3', ['-m', 'http.server', '8765'], { cwd: require('path').join(__dirname, '../../build/web'), detached: true, stdio: 'ignore' }).unref();
    await sleep(1500);
  }
  const browser = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: 'new',
    args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--window-size=1280,800'] });
  let page = null;
  const log = [];
  for (const st of steps) {
    if (st.q) {   // a fresh tab for every start, so big levels do not pile up in memory
      if (page) await page.close();
      page = await browser.newPage();
      await page.setViewport({ width: 1280, height: 800 });
      page.on('console', m => log.push(m.text()));
      await page.goto(`${BASE}?${st.q}&r=${Math.random()}`, { waitUntil: 'load', timeout: 120000 }); await page.mouse.click(640, 400);
    }
    if (st.wait) await sleep(st.wait * 1000);
    if (st.hold) { for (const k of st.hold.split('+')) await page.keyboard.down(k); await sleep(st.s * 1000); for (const k of st.hold.split('+')) await page.keyboard.up(k); await sleep(300); }
    if (st.press) { await page.keyboard.press(st.press); await sleep((st.after || 1.2) * 1000); }
    if (st.shot) { await page.screenshot({ path: `${outDir}/${st.shot}.png` }); console.log('shot', st.shot); }
  }
  fs.writeFileSync(`${outDir}/console.log`, log.join('\n'));
  await browser.close();
})();
