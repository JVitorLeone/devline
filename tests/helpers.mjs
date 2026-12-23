import { execFile } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { after } from 'node:test';
import { fileURLToPath } from 'node:url';

export const root = dirname(dirname(fileURLToPath(import.meta.url)));
export const tmp = mkdtempSync(join(tmpdir(), 'devline-tests-'));
after(() => rmSync(tmp, { recursive: true, force: true, maxRetries: 5 }));

let n = 0;
export const temp = (ext = '') => join(tmp, `${++n}${ext}`);
export function write(text, ext) {
  const f = temp(ext);
  writeFileSync(f, text);
  return f;
}
export const readRepo = file => readFileSync(join(root, file), 'utf8').replace(/\r/g, '');

// Runs a .ps1 and returns the text it wrote to -Out. The console is not used for data: its code page
// breaks accents, and it wraps long error lines (joined back here).
export function powershell(script, args, env) {
  const out = temp('.json');
  return new Promise((resolve, reject) => {
    execFile('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', script, ...args, '-Out', out],
      { env: { ...process.env, ...env } },
      (error, stdout, stderr) => error
        ? reject(new Error((stderr || error.message).replace(/\r?\n/g, '')))
        : resolve(readFileSync(out, 'utf8')));
  });
}
