// Offline browser smoke tests for the static GitHub Pages build.
// Use the Playwright installation described in the README. No app server or account is needed.
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');

const site = new URL('https://macstats.harshith.com/');
const root = path.resolve(__dirname, '..', 'docs');
const screens = [[320, 680], [390, 844], [768, 1024], [1024, 768], [1280, 720], [1440, 960]];
const modes = ['light', 'dark'];
const panels = ['cpu', 'memory', 'disk', 'network'];
const version = '1.2.0';
const project = 'https://github.com/harshith-vaddiparthy/MacStats';
const download = `${project}/releases/download/v${version}/MacStats.dmg`;

async function check(browser, width, height, colorScheme) {
  const page = await browser.newPage({viewport: {width, height}, reducedMotion: 'reduce', colorScheme});
  page.setDefaultTimeout(6000);
  const errors = [];
  let failOneImage = false;
  page.on('pageerror', error => errors.push(error.message));
  if (!process.env.MACSTATS_CHECK_LIVE) {
    await page.route('**/*', async route => {
      const url = new URL(route.request().url());
      const file = path.resolve(root, '.' + (url.pathname === '/' ? '/index.html' : url.pathname));
      if (url.origin !== site.origin || !file.startsWith(root + path.sep) || route.request().method() !== 'GET') {
        errors.push(`Unexpected request: ${url.origin}`);
        return route.abort();
      }
      if (failOneImage && url.pathname.endsWith('network-light.webp')) {
        failOneImage = false;
        return route.abort();
      }
      await fs.access(file);
      return route.fulfill({path: file});
    });
  }
  const response = await page.goto(site.href);
  assert.equal(response.status(), 200);
  await page.evaluate(() => document.fonts.ready);
  const fit = async () => assert.ok(await page.evaluate(() => {
    const el = document.querySelector('dialog[open]') || document.documentElement;
    return el.scrollWidth <= el.clientWidth + 1;
  }), `Horizontal overflow: ${width}`);
  await fit();
  assert.equal(await page.locator('h1').count(), 1);
  const cta = await page.locator('.download').boundingBox();
  assert.ok(cta.y + cta.height < height, 'Download is outside first screen');
  assert.deepEqual(await page.locator('a[href$=".dmg"]').evaluateAll(list => list.map(a => a.href)), [download, download]);
  assert.equal(await page.locator('a[href$=".zip"]').getAttribute('href'), `${project}/archive/refs/tags/v${version}.zip`);
  assert.match(await page.locator('#gatekeeper').textContent(), /Gatekeeper/);
  assert.equal(await page.locator('[rel=canonical]').getAttribute('href'), site.href);
  assert.equal(JSON.parse(await page.locator('script[type="application/ld+json"]').textContent()).name, 'MacStats');
  const idle = () => page.waitForFunction(() => !document.querySelector('.instrument').hasAttribute('aria-busy'));
  const checkPanel = async (key, mode) => {
    await idle();
    assert.equal(await page.locator('[data-key][aria-pressed=true]').getAttribute('data-key'), key);
    assert.equal(await page.locator('.panel').getAttribute('src'), `screens/${key}-${mode}.webp`);
    await page.locator('.panel').evaluate(img => img.decode());
    assert.equal(await page.locator('.panel').evaluate(img => img.naturalWidth), 592);
  };
  await checkPanel('cpu', 'dark');
  if (!process.env.MACSTATS_CHECK_LIVE && width === 390) {
    await page.locator('#appearance').click();
    await checkPanel('cpu', 'light');
    failOneImage = true;
    await page.locator('[data-key=network]').click();
    await idle();
    assert.match(await page.locator('#sample-label').textContent(), /Try again/);
    await checkPanel('cpu', 'light');
    await page.locator('#appearance').click();
  }
  for (const appearance of ['dark', 'light']) {
    if (appearance === 'light') await page.locator('#appearance').click();
    await idle();
    for (const key of panels) {
      await page.locator(`[data-key=${key}]`).click();
      await checkPanel(key, appearance);
    }
  }
  await page.locator('#try-demo').click();
  await page.locator('#tour[open]').waitFor();
  await fit();
  await page.keyboard.press('Home');
  await checkPanel('cpu', 'light');
  await page.keyboard.press('ArrowRight');
  await checkPanel('memory', 'light');
  await page.locator('#next-reading').click();
  await checkPanel('disk', 'light');
  await page.locator('#panel-link').click();
  await page.locator('#zoom[open]').waitFor();
  await page.keyboard.press('Escape');
  assert.ok(await page.locator('#tour').isVisible());
  await page.keyboard.press('Escape');
  await page.locator('#demo .instrument').waitFor();
  assert.ok(await page.locator('#try-demo').evaluate(el => document.activeElement === el));
  await page.locator('#setup-next').click();
  assert.ok((await page.locator('#setup-link').getAttribute('href')).endsWith('options-light.webp'));
  for (const image of ['#setup-link','.installation .shot']) {
    await page.locator(image).click();
    await page.locator('#zoom-image').evaluate(img => img.decode());
    await page.locator('#zoom .close').click();
  }
  for (const id of ['features','install','changelog']) {
    await page.locator(`.mast a[href="#${id}"]`).click();
    assert.equal(new URL(page.url()).hash, '#' + id);
  }
  await page.goto(site.href + '#build');
  await page.locator('details[open]').waitFor();
  await fit();
  await page.locator('footer a[href="privacy.html"]').click();
  await page.waitForURL(site.href + 'privacy.html');
  await fit();
  assert.deepEqual(errors, []);
  await page.close();
  console.log(`PASS ${width}×${height} ${colorScheme}`);
}

(async () => {
  const browser = await chromium.launch({executablePath: process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE});
  try {
    for (const [width, height] of screens) {
      for (const mode of modes) await check(browser, width, height, mode);
    }
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
