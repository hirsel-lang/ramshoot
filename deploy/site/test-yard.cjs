const assert = require('node:assert/strict');
const { chromium } = require('playwright-core');

// Wait for the actual construction and debris animation to finish. The
// reduced-motion rendering of the intact building supplies the reference.
async function intact(yard, reference) {
  const until = Date.now() + 10000;
  do {
    const frame = await yard.screenshot();
    if (!reference || reference.equals(frame)) return frame;
  } while (Date.now() < until);
  assert.fail('Hall A3 did not return to its intact appearance');
}

async function play(browser, width, deviceScaleFactor, touch, reference) {
  const reducedMotion = reference ? 'no-preference' : 'reduce';
  const page = await browser.newPage({
    viewport: { width, height: 900 },
    deviceScaleFactor,
    reducedMotion,
    hasTouch: touch,
    isMobile: touch,
  });
  const errors = [];
  page.on('pageerror', (err) => errors.push(err.message));
  await page.goto(process.argv[2], { waitUntil: 'domcontentloaded' });
  const yard = page.getByRole('button', { name: /Hall A3/ });
  await page.waitForFunction(() => Number(document.querySelector('#total').textContent) > 0);
  await yard.scrollIntoViewIfNeeded();
  await page.mouse.move(1, 1);
  // A native cursor never changes the rendered scene. Moving onto an intact
  // block used to add a second, red sight to the canvas under that cursor.
  const before = await intact(yard, reference);
  await yard.hover();
  assert.ok(before.equals(await yard.screenshot()), 'hover painted a second cursor over Hall A3');
  assert.equal(await yard.evaluate((el) => getComputedStyle(el).cursor), 'pointer');
  const removed = () => page.locator('#down').evaluate((el) => Number(el.textContent));
  assert.equal(await removed(), 0);
  if (touch) await yard.tap();
  else await yard.click();
  assert.ok((await removed()) > 0, 'pointer did not destroy the targeted block');
  assert.ok(!before.equals(await yard.screenshot()), 'the building did not change after a breach');
  await page.getByRole('button', { name: /Rebuild/ }).click();
  assert.equal(await removed(), 0);
  await intact(yard, before);
  await yard.press('Enter');
  assert.ok((await removed()) > 0, 'keyboard breach failed');
  assert.deepEqual(errors, []);
  await page.close();
  console.log(`Passed hover, ${touch ? 'tap' : 'click'}, rebuild and keyboard breach at ${width}px, DPR ${deviceScaleFactor}, motion ${reducedMotion}`);
  return before;
}

(async () => {
  const browser = await chromium.launch(process.env.CHROME_BIN
    ? { executablePath: process.env.CHROME_BIN } : { channel: 'chrome' });
  try {
    for (const [width, scale, touch] of [[1440, 1, false], [390, 2, true]]) {
      const reference = await play(browser, width, scale, touch);
      await play(browser, width, scale, touch, reference);
    }
  } finally {
    await browser.close();
  }
})().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
