const assert = require('node:assert/strict');
const { chromium } = require('playwright-core');

async function play(browser, width, deviceScaleFactor) {
  const page = await browser.newPage({
    viewport: { width, height: 900 },
    deviceScaleFactor,
    reducedMotion: 'reduce',
  });
  const errors = [];
  page.on('pageerror', (err) => errors.push(err.message));
  await page.goto(process.argv[2], { waitUntil: 'domcontentloaded' });
  const yard = page.locator('#yard');
  await page.waitForFunction(() => Number(document.querySelector('#total').textContent) > 0);
  await yard.scrollIntoViewIfNeeded();
  await page.mouse.move(1, 1);
  // A native cursor never changes the rendered scene. Moving onto an intact
  // block used to add a second, red sight to the canvas under that cursor.
  const scene = () => yard.screenshot({ animations: 'disabled' });
  const before = await scene();
  await yard.hover();
  assert.ok(before.equals(await scene()), 'hover painted a second cursor over Hall A3');
  assert.equal(await yard.evaluate((el) => getComputedStyle(el).cursor), 'pointer');
  const removed = () => page.locator('#down').evaluate((el) => Number(el.textContent));
  assert.equal(await removed(), 0);
  await yard.click();
  assert.ok((await removed()) > 0, 'click did not destroy the targeted block');
  await page.getByRole('button', { name: /Rebuild/ }).click();
  assert.equal(await removed(), 0);
  await yard.press('Enter');
  assert.ok((await removed()) > 0, 'keyboard breach failed');
  assert.deepEqual(errors, []);
  await page.close();
  console.log(`Passed hover, click, rebuild and keyboard breach at ${width}px, DPR ${deviceScaleFactor}`);
}

(async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    await play(browser, 1440, 1);
    await play(browser, 390, 2);
  } finally {
    await browser.close();
  }
})().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
