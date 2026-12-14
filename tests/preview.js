// Optional browser acceptance test. Install Playwright and Chromium, then run
//   node tests/preview.js [directory-for-pngs]
// BROWSER_LAUNCHER can name a module whose default export returns a Chromium
// Browser. No installed game, existing profile, or persistent account is used.
// PREVIEW_POWER_SAVE=1 runs on the game's low graphics preset for software GPUs.
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdir, mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { createGameServer } from '../server/server.js';
import { newGame } from '../src/farm.js';

const directory = process.argv[2] || process.env.PREVIEW_DIR;
const launcher = process.env.BROWSER_LAUNCHER;
const launch = launcher
  ? (await import(pathToFileURL(resolve(launcher)).href)).default
  : async () => (await import('playwright')).chromium.launch({
      headless: true, args: ['--enable-unsafe-swiftshader']
    });

const control = (page, action) => page.locator('[data-a="' + action + '"]');
const settle = page => page.evaluate(async () => {
  await document.fonts.ready;
  await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
});

async function snapshot(page, name, checkScene = false) {
  if (!directory && !checkScene) return;
  const image = await page.screenshot({
    path: directory ? join(directory, name + '.png') : undefined,
    animations: 'disabled', type: 'png'
  });
  if (!checkScene) return;
  // Read a downsampled screenshot of the world between the HUD controls.
  // The WebGL canvas discards frames, so reading it outside the game loop
  // would make a healthy scene look empty.
  const colours = await page.evaluate(async encoded => {
    const bytes = Uint8Array.from(atob(encoded), c => c.charCodeAt(0));
    const bitmap = await createImageBitmap(new Blob([bytes], { type: 'image/png' }));
    const canvas = document.createElement('canvas');
    canvas.width = 48;
    canvas.height = 30;
    const ctx = canvas.getContext('2d');
    const w = bitmap.width, h = bitmap.height;
    ctx.drawImage(bitmap, w * .2, h * .32, w * .6, h * .32, 0, 0, 48, 30);
    bitmap.close();
    const pixels = ctx.getImageData(0, 0, 48, 30).data;
    const seen = new Set();
    for (let i = 0; i < pixels.length; i += 4) {
      seen.add((pixels[i] >> 4) * 256 + (pixels[i + 1] >> 4) * 16 + (pixels[i + 2] >> 4));
    }
    return seen.size;
  }, image.toString('base64'));
  assert.ok(colours > 20, name + ' world looks blank (' + colours + ' distinct colours)');
}

async function hud(page, name, touch) {
  await settle(page);
  const issues = await page.evaluate(touch => {
    const issues = [];
    const get = s => document.querySelector(s);
    const rect = s => get(s).getBoundingClientRect();
    const visible = node => node.getClientRects().length && getComputedStyle(node).visibility === 'visible';
    const world = rect('#world');
    if (world.width !== innerWidth || world.height !== innerHeight) issues.push('canvas size');
    if (document.documentElement.scrollWidth > innerWidth || document.documentElement.scrollHeight > innerHeight)
      issues.push('page overflow');
    if (document.querySelectorAll('#slots .slot').length !== 8 ||
        document.querySelectorAll('#slots [aria-pressed=true]').length !== 1) issues.push('toolbar');
    for (const s of ['#status', '.rightTop', '#goal', '#slots', touch ? '#joystick' : '#radar',
                     touch ? '.touchAction' : '#tips']) {
      if (!visible(get(s))) issues.push(s + ' hidden');
    }
    if (visible(get(touch ? '#radar' : '#joystick'))) issues.push('incorrect input mode');
    for (const node of document.querySelectorAll('#hud button, #joystick, #slots, #tips')) {
      if (!visible(node)) continue;
      const r = node.getBoundingClientRect(), id = node.dataset.a || node.id;
      if (r.left < -1 || r.top < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 1)
        issues.push(id + ' outside viewport');
      if (node.matches('button, #joystick') &&
          !node.contains(document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2)))
        issues.push(id + ' blocked');
    }
    const pairs = [['#status', '.rightTop'], ['#goal', '#slots'],
      ...(touch ? [['#joystick', '#slots'], ['.touchAction', '#slots'], ['.jump', '#slots']] : [['#radar', '#slots']])];
    for (const [a, b] of pairs) {
      const x = rect(a), y = rect(b);
      if (x.left < y.right && x.right > y.left && x.top < y.bottom && x.bottom > y.top)
        issues.push(a + ' overlaps ' + b);
    }
    return issues;
  }, touch);
  assert.deepEqual(issues, [], name);
  await snapshot(page, name, true);
  console.log('PASS', name, page.viewportSize());
}

async function dialog(page, title) {
  await page.waitForFunction(t => document.querySelector('#paneTitle')?.textContent === t, title);
  const issues = await page.evaluate(() => {
    const section = document.querySelector('[role=dialog]');
    const body = document.querySelector('#bodyPanel');
    const r = section.getBoundingClientRect();
    const result = [];
    if (!document.querySelector('#hud').inert) result.push('HUD not inert');
    if (r.left < -1 || r.top < -1 || r.right > innerWidth + 1 || r.bottom > innerHeight + 1)
      result.push('dialog outside viewport');
    if (body.scrollWidth > body.clientWidth + 1) result.push('horizontal overflow');
    if (body.clientHeight < 40) result.push('collapsed body');
    return result;
  });
  assert.deepEqual(issues, [], title);
}

async function close(page, method = 'keyboard') {
  if (method === 'keyboard') await page.keyboard.press('Escape');
  else await control(page, 'close')[method]();
  await page.waitForFunction(() => document.querySelector('#overlay').hidden &&
    !document.querySelector('#hud').inert && !document.querySelector('[role=dialog]'));
}

async function desktop(page) {
  await hud(page, 'desktop', false);
  const press = key => page.keyboard.press(key);
  const goal = page.locator('#goal strong');
  assert.equal(await goal.textContent(), '0/3');
  await press('f');
  await page.waitForFunction(() => document.querySelector('#goal strong').textContent === '1/3');
  await press('b');
  await dialog(page, '育种');
  await close(page);
  await press('Tab');
  await dialog(page, '背包');
  await close(page, 'click');

  await press('t');
  await dialog(page, '工坊');
  assert.ok(await control(page, 'make:fence').isDisabled());
  await control(page, 'make:plank').click();
  assert.ok(await control(page, 'make:fence').isEnabled(), 'planks missing after crafting');
  await close(page);

  const balance = async () => Number((await page.locator('#money').textContent()).replaceAll(',', ''));
  const before = await balance();
  await page.locator('.shortcut[data-a="open:market"]').click();
  await dialog(page, '集市');
  await control(page, 'choice:plank').click();
  await snapshot(page, 'desktop-market');
  await control(page, 'sell:plank:1').click();
  assert.equal(await control(page, 'choice:plank').locator('b').textContent(), '1');
  await close(page);
  assert.equal(await balance(), before + 3);
  console.log('PASS keyboard, harvest, close, craft, sale');

  // Round-trip the cloud UI against a disposable account on the local server.
  await press('Escape');
  await dialog(page, '设置');
  await control(page, 'open:cloud').click();
  await dialog(page, '云存档');
  await page.locator('input[name=username]').fill('测试农庄');
  await page.locator('input[name=password]').fill('sample-pass-2026');
  const button = name => page.getByRole('button', { name, exact: true }).first();
  await button('注册新账号').click();
  await button('上传当前进度').click();
  await button('读取').waitFor();
  await button('上传当前进度').click();
  await button('确认覆盖').waitFor();
  await button('取消').click();
  await button('读取').click();
  await button('确认读取').waitFor();
  await button('取消').click();
  await button('退出登录').click();
  await button('登录').waitFor();
  await close(page);
  console.log('PASS cloud registration, upload, confirmation gates and sign-out');
}

async function joystick(page) {
  // Playwright's high-level touchscreen API only sends taps. Use Chromium's
  // touch sequence so real pointer capture, movement and release all run.
  const client = await page.context().newCDPSession(page);
  const stick = await page.locator('#joystick').boundingBox();
  const x = stick.x + stick.width / 2, y = stick.y + stick.height / 2;
  const send = (type, dx = 0) => client.send('Input.dispatchTouchEvent', {
    type, touchPoints: type === 'touchEnd' ? [] : [{ x: x + dx, y, id: 1 }]
  });
  const displaced = moved => page.waitForFunction(({ x, moved }) => {
    const r = document.querySelector('#knob').getBoundingClientRect();
    const d = r.x + r.width / 2 - x;
    return moved ? d > 6 : Math.abs(d) < 2;
  }, { x, moved });
  try {
    await send('touchStart');
    await send('touchMove', stick.width * .4);
    await displaced(true);
    // Give the simulation time to move even when software WebGL clamps dt.
    await page.evaluate(() => new Promise(resolve => {
      const start = performance.now();
      let frames = 0;
      function tick() {
        if (++frames >= 7 && performance.now() - start > 350) resolve();
        else requestAnimationFrame(tick);
      }
      requestAnimationFrame(tick);
    }));
  } finally {
    await send('touchEnd');
    await client.detach();
  }
  await displaced(false);
  await control(page, 'open:home').tap();
  await dialog(page, '农舍');
  const coords = (await page.locator('#bodyPanel').innerText()).match(/坐标\s*(-?\d+)[，,]\s*(-?\d+)/);
  assert.ok(coords && Number(coords[1]) > 0, 'touch did not move player east');
  await close(page, 'tap');
}

async function touch(page) {
  for (const [name, width, height] of [
    ['tablet-landscape', 1024, 768], ['tablet-portrait', 768, 1024],
    ['phone-landscape', 844, 390], ['phone-portrait', 390, 844]
  ]) {
    await page.setViewportSize({ width, height });
    await hud(page, name, true);
    if (name === 'phone-landscape') {
      await control(page, 'open:craft').tap();
      await dialog(page, '工坊');
      await close(page, 'tap');
    }
  }
  await control(page, 'slot:1').tap();
  assert.equal(await control(page, 'slot:1').getAttribute('aria-pressed'), 'true');
  await control(page, 'open:bag').tap();
  await dialog(page, '背包');
  await snapshot(page, 'phone-bag');
  await close(page, 'tap');
  await joystick(page);
  console.log('PASS touch selection, panels, joystick movement and release');
}

async function exercise(browser, url, mobile) {
  const context = await browser.newContext({
    viewport: mobile ? { width: 1024, height: 768 } : { width: 1366, height: 768 },
    isMobile: mobile, hasTouch: mobile, deviceScaleFactor: 1, locale: 'zh-CN',
    reducedMotion: 'reduce', serviceWorkers: 'block'
  });
  const page = await context.newPage();
  const errors = [];
  if (process.env.PREVIEW_POWER_SAVE === '1') {
    const fresh = newGame();
    fresh.settings.quality = 'low';
    await page.addInitScript(data => localStorage.setItem('pc.valley.2', JSON.stringify(data)), fresh);
  }
  page.setDefaultTimeout(30000);
  page.on('pageerror', error => errors.push(String(error)));
  page.on('response', response => {
    if (response.status() >= 400) errors.push(response.status() + ' ' + response.url());
  });
  try {
    await page.goto(url, { waitUntil: 'domcontentloaded' });
    await page.locator('#boot').waitFor({ state: 'hidden' });
    await page.locator('#slots .slot').first().waitFor();
    await (mobile ? touch : desktop)(page);
    assert.deepEqual(errors, []);
  } catch (error) {
    console.error(mobile ? 'Touch' : 'Desktop', errors, error.message);
    if (directory && error.name !== 'TimeoutError')
      await snapshot(page, mobile ? 'touch-failure' : 'desktop-failure').catch(() => {});
    throw error;
  } finally {
    await context.close();
  }
}

if (directory) await mkdir(directory, { recursive: true });
let browser, server, dataDir;
try {
  browser = await launch();
  dataDir = await mkdtemp(join(tmpdir(), 'farm-preview-'));
  server = await createGameServer({ dataDir, publicOrigin: '' });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const url = 'http://127.0.0.1:' + server.address().port;
  await exercise(browser, url, false);
  await exercise(browser, url, true);
} finally {
  if (server?.listening) {
    const closed = once(server, 'close');
    server.close();
    server.closeAllConnections?.();
    await closed;
  }
  await browser?.close();
  if (dataDir) await rm(dataDir, { recursive: true, force: true });
}
