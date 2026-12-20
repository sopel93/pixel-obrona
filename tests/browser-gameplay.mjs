import { chromium } from 'playwright';
import { createServer } from 'node:http';
import { readFile, mkdir, writeFile } from 'node:fs/promises';
import { extname, join, normalize } from 'node:path';

const root = process.cwd();
const mime = { '.html':'text/html', '.js':'text/javascript', '.css':'text/css', '.svg':'image/svg+xml', '.png':'image/png' };
const server = createServer(async (req,res) => {
  try {
    const pathname = decodeURIComponent(new URL(req.url, 'http://127.0.0.1').pathname);
    const file = normalize(join(root, pathname === '/' ? 'index.html' : pathname.slice(1)));
    if (!file.startsWith(root)) throw new Error('Invalid path');
    const data = await readFile(file);
    res.writeHead(200, {'content-type': mime[extname(file)] || 'application/octet-stream'});
    res.end(data);
  } catch { res.writeHead(404); res.end('Not found'); }
});
await mkdir('test-results', {recursive:true});
await new Promise(resolve => server.listen(4173, '127.0.0.1', resolve));
const browser = await chromium.launch({headless:true});
const page = await browser.newPage({viewport:{width:900,height:900}, deviceScaleFactor:1});
const pageErrors = [];
page.on('pageerror', e => pageErrors.push(e.message));
try {
  await page.goto('http://127.0.0.1:4173/?test=1', {waitUntil:'networkidle'});
  await page.locator('#lb button').first().click();
  await page.waitForFunction(() => !!window.__PIXEL_TEST__);
  const ranges = await page.evaluate(() => window.__PIXEL_TEST__.ranges());
  const expected = {archer:126,cannon:108,frost:114,bolt:120};
  for (const [kind,value] of Object.entries(expected)) {
    if (Math.abs(ranges[kind]-value) > 0.01) throw new Error(kind+' range '+ranges[kind]+' != '+value);
  }
  await page.locator('[data-k="archer"]').click();
  const candidates = [[3,2],[4,2],[2,2],[5,2],[3,3],[4,3],[2,3],[5,3],[3,0],[4,0]];
  const canvas = page.locator('#c');
  const rect = await canvas.boundingBox();
  let placed = false;
  for (const [col,row] of candidates) {
    const scale = Math.min(rect.width/432, rect.height/576);
    const offsetX = (rect.width-432*scale)/2, offsetY = (rect.height-576*scale)/2;
    const x = rect.x + offsetX + (col*48+24)*scale;
    const y = rect.y + offsetY + (row*48+24)*scale;
    await page.mouse.click(x,y);
    if (!(await page.locator('#place').isDisabled())) {
      await page.locator('#place').click();
      placed = true;
      break;
    }
  }
  if (!placed) throw new Error('No valid tower placement found on Meadow map');
  const placedState = await page.evaluate(() => window.__PIXEL_TEST__.snapshot());
  if (placedState.towerCount !== 1 || placedState.towers[0].range !== 126) throw new Error('Tower placement/state invalid: '+JSON.stringify(placedState));
  const hash = () => page.evaluate(() => {
    const c=document.querySelector('#c'), d=c.getContext('2d').getImageData(0,0,c.width,c.height).data;
    let h=2166136261; for(let i=0;i<d.length;i+=97){h^=d[i];h=Math.imul(h,16777619);} return h>>>0;
  });
  const frameA = await hash();
  await page.locator('#go').click();
  await page.locator('#sp').click();
  await page.waitForFunction(() => {
    const s=window.__PIXEL_TEST__.snapshot();
    return s.shots>0 && s.damageEvents>0;
  }, undefined, {timeout:15000});
  await page.waitForTimeout(250);
  const frameB = await hash();
  const combat = await page.evaluate(() => window.__PIXEL_TEST__.snapshot());
  if (frameA === frameB) throw new Error('Canvas animation/render frame did not change');
  if (combat.shots < 1 || combat.damageEvents < 1) throw new Error('Tower did not fire and damage an enemy');
  if (!combat.atlasLoaded) throw new Error('HD SVG sprite atlas did not load');
  if (pageErrors.length) throw new Error('Browser errors: '+pageErrors.join(' | '));
  await page.screenshot({path:'test-results/gameplay.png', fullPage:true});
  const report = {result:'PASS',ranges,placedTower:placedState.towers[0],combat,animationFramesDiffer:frameA!==frameB,atlasLoaded:combat.atlasLoaded,pageErrors};
  await writeFile('test-results/report.json',JSON.stringify(report,null,2));
  console.log(JSON.stringify(report,null,2));
} catch (error) {
  await page.screenshot({path:'test-results/gameplay-failure.png',fullPage:true}).catch(()=>{});
  console.error(error);
  process.exitCode=1;
} finally {
  await browser.close();
  await new Promise(resolve=>server.close(resolve));
}
