import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import { existsSync } from 'node:fs';
import { test } from 'node:test';
import { pathToFileURL } from 'node:url';
import { readRepo, temp, write } from './helpers.mjs';

const edge = [process.env['ProgramFiles(x86)'], process.env.ProgramFiles]
  .map(p => `${p}\\Microsoft\\Edge\\Application\\msedge.exe`).find(existsSync);
const ui = (name, body) => test(name, { skip: !edge && 'Edge not found' }, body);

// Runs ui-audit.js on ui-audit.html in headless Edge and returns { raw, json }.
async function audit(options = '') {
  const page = readRepo('tests/ui-audit.html')
    .replace('/*OPTIONS*/', () => options)
    .replace('/*UI_AUDIT*/', () => readRepo('scripts/ui-audit.js'));
  const url = pathToFileURL(write(page, '.html')) + '?q=SECRET-query#SECRET-hash';
  const dom = await new Promise((resolve, reject) => {
    const child = spawn(edge, ['--headless=new', '--disable-gpu', '--no-first-run', '--disable-sync', '--disable-background-networking',
      `--user-data-dir=${temp()}`, '--dump-dom', url], { stdio: ['ignore', 'pipe', 'ignore'] });
    const stop = () => { try { execFileSync('taskkill', ['/T', '/F', '/PID', String(child.pid)], { stdio: 'ignore' }); } catch { /* already gone */ } };
    const timer = setTimeout(stop, 30000);
    let out = '';
    child.stdout.setEncoding('utf8').on('data', d => { out += d; if (out.includes('</html>')) stop(); });   // Edge may hang on exit, after the page
    child.on('error', reject).on('close', () => { clearTimeout(timer); resolve(out); });
  });
  const raw = (dom.match(/<pre id="out">([\s\S]*?)<\/pre>/)?.[1] ?? '')
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
  assert.ok(raw, 'the page returned no result');
  return { raw, json: JSON.parse(raw) };
}

let first;
const result = () => first ??= audit();

ui('no typed value or table data in the result', async () => {
  const { raw } = await result();
  assert.deepEqual([...new Set(raw.match(/SECRET-[\w-]+/g))], []);
});

ui('buttons, labels and table headers still show their text', async () => {
  const { json } = await result();
  for (const text of ['Save batch', 'Notes', 'Patient', 'Welcome']) assert.ok(json.texts.includes(text), text);
});

ui('a field is identified by id, name or placeholder', async () => {
  const { json } = await result();
  assert.deepEqual(json.unlabeled.map(u => u.el), ['input#person', 'input#pwd', 'textarea#notes', 'select#kind']);
});

ui('address has no query or hash', async () => {
  const { json } = await result();
  assert.match(json.url, /\.html$/);
});

ui('undefined options keep the defaults', async () => {
  const { json } = await audit('window.__devlineOpts = { root: undefined, tolerance: undefined, keyPattern: undefined, scale: null };');
  assert.ok(json.nearMissAlignment.length >= 1, 'near miss still found');
  assert.deepEqual(json.rawKeys, ['BATCH_SAVED_OK']);
});
