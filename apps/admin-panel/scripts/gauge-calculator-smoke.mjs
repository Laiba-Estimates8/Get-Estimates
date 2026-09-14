/* global process */
// Local UI smoke test: substitutes only the repository with in-memory test data.
// It never reads or writes production Firebase. Run with PLAYWRIGHT_MODULE set.
import { createServer } from 'vite';
import react from '@vitejs/plugin-react';
import { createRequire } from 'node:module';
import { mkdir } from 'node:fs/promises';
import path from 'node:path';
import assert from 'node:assert/strict';
const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_MODULE || 'playwright');
const output = path.resolve('../../outputs/gauge-calculator-qa');
await mkdir(output, { recursive: true });
const mock = `
import { createGaugeCalculatorDefaults } from '/src/data/gaugeCalculatorDefaults.js';
import { calculateGaugePrice, validateGaugeConfig } from '/src/utils/gaugeCalculator.js';
let config = {...createGaugeCalculatorDefaults(),revision:1};
let notify; const history = [];
export function watchGaugeConfig(callback) { notify=callback; const timer=setTimeout(()=>callback(config),0); return ()=>clearTimeout(timer); }
export async function saveGaugeConfig(next) { validateGaugeConfig(next); config={...next,revision:next.revision+1}; notify(config); }
export async function saveGaugeCalculation(c,input,id) { if(!history.some(r=>r.id===id)) history.push({id,input,result:calculateGaugePrice(c,input)}); }
export async function loadGaugeHistory(){return [...history];}
`;
const server = await createServer({ configFile: false, appType: 'custom', root: process.cwd(), plugins: [
  { name: 'gauge-test-repository', enforce: 'pre', resolveId(id) { if (id.endsWith('/firebase/gaugeCalculator')) return '\0gauge-test-repository'; }, load(id) { if (id === '\0gauge-test-repository') return mock; } }, react(),
], server: { host: '127.0.0.1', port: 5198, strictPort: true } });
server.middlewares.use('/gauge-smoke', async (_req, res) => {
  res.setHeader('Content-Type', 'text/html');
  res.end(await server.transformIndexHtml('/gauge-smoke', `<html><head><style>body{margin:0;font-family:Arial,sans-serif}button,input,select{font-family:inherit}</style></head><body><div id="root"></div><script type="module">import React from 'react';import {createRoot} from 'react-dom/client';import Page from '/src/pages/GaugeCalculatorPage.jsx';createRoot(document.getElementById('root')).render(React.createElement(Page));</script></body></html>`));
});
await server.listen();
let browser;
try {
  browser = await chromium.launch({ channel: 'msedge', headless: true });
  const page = await browser.newPage({ viewport: { width: 1440, height: 1100 } });
  page.setDefaultTimeout(15000);
  const errors = []; page.on('pageerror', (err) => { errors.push(err.message); console.error(err.message); });
  await page.goto('http://127.0.0.1:5198/gauge-smoke');
  await page.getByRole('heading', { name: 'Gauge & Weight Calculator' }).waitFor();
  await page.locator('.gc-total').getByText('PKR 2,025.00', { exact: true }).waitFor();
  await page.getByText('Additional costs & discount', { exact: false }).click();
  await page.getByRole('spinbutton', { name: 'Labour / Fabrication amount', exact: true }).fill('1500');
  await page.getByRole('spinbutton', { name: 'Finishing amount', exact: true }).fill('800');
  await page.getByRole('spinbutton', { name: 'Accessories amount', exact: true }).fill('500');
  await page.locator('.gc-total').getByText('PKR 4,825.00', { exact: true }).waitFor();
  await page.locator('.gc-per-area').getByText('PKR 804.17', { exact: true }).waitFor();
  await page.getByRole('button', { name: 'Calculate Price', exact: true }).click();
  await page.getByText('Calculation complete. Your price breakdown is up to date.').waitFor();
  await page.evaluate(() => window.scrollTo(0, 0));
  await page.mouse.move(0, 0);
  await page.screenshot({ path: path.join(output, 'desktop.png'), fullPage: true });
  await page.getByRole('button', { name: 'Save calculation', exact: true }).click();
  await page.getByText('Calculation saved to history.', { exact: true }).waitFor();
  await page.getByRole('button', { name: 'Load history', exact: true }).click();
  await page.locator('.gc-history details').waitFor();
  await page.getByRole('button', { name: 'Manage gauges & rates' }).click();
  await page.locator('.gc-settings').getByLabel('Weight (kg/ft)', { exact: true }).first().fill('2');
  await page.getByRole('button', { name: 'Save settings', exact: true }).click();
  await page.locator('.gc-total').getByText('PKR 6,400.00', { exact: true }).waitFor();
  assert.match(await page.locator('.gc-history').innerText(), /4,825.00/);
  await page.getByRole('button', { name: 'Reset Calculator', exact: true }).click();
  await page.getByRole('spinbutton', { name: 'Running length per piece', exact: true }).fill('0');
  await page.getByText('Running length must be greater than zero.', { exact: true }).waitFor();
  assert.equal(await page.locator('.gc-total').count(), 0);
  await page.getByRole('spinbutton', { name: 'Running length per piece', exact: true }).fill('4');
  for (const width of [768, 390]) {
    await page.setViewportSize({ width, height: 900 });
    assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= window.innerWidth), `Overflow at ${width}px`);
    await page.screenshot({ path: path.join(output, `${width === 390 ? 'mobile' : 'tablet'}.png`), fullPage: true });
  }
  assert.deepEqual(errors, []);
  console.log('PASS browser UI with test repository: example, live updates, settings, immutable history, validation, reset, desktop/tablet/mobile overflow checks.');
} finally { await browser?.close(); await server.close(); }
