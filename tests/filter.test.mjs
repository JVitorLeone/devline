import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { test } from 'node:test';
import { powershell, root, temp, write } from './helpers.mjs';

const accented = 'db/alteração nova.sql';

// rules: { id: 'glob as written in the front matter' }
async function filter(files, rules, exclude) {
  const dir = temp();
  mkdirSync(dir);
  for (const [id, glob] of Object.entries(rules)) {
    writeFileSync(join(dir, `${id}.md`), `---\nid: ${id}\ntitle: ${id}\nglob: ${glob}\n---\n`);
  }
  const args = ['-RulesDir', dir, '-FileList', write(files.join('\n'))];
  if (exclude) args.push('-ExcludeList', write(exclude.join('\n')));
  return JSON.parse(await powershell(join(root, 'scripts/filter-rules.ps1'), args));
}

test('accented path keeps its rules', async () => {
  const r = await filter([accented], { sql: '["**/*.sql"]' });
  assert.deepEqual(r.applicable[0].files, [accented]);
});

test('documented git command feeds the filter: rename kept, deleted left out', async () => {
  const repo = temp();
  const list = temp('.txt');
  mkdirSync(join(repo, 'db'), { recursive: true });
  writeFileSync(join(repo, 'old.sql'), 'select 1\nselect 2\n');
  writeFileSync(join(repo, 'gone.sql'), 'drop\n');
  const git = (...a) => execFileSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@t', '-c', 'core.autocrlf=false',
    '-c', 'commit.gpgsign=false', ...a], { cwd: repo, stdio: 'pipe' });
  git('init', '-q');
  git('add', '.');
  git('commit', '-qm', 'a');
  git('mv', 'old.sql', accented);
  git('rm', '-q', 'gone.sql');
  git('commit', '-qm', 'b');
  git('-c', 'core.quotepath=false', 'diff', '--name-only', '--diff-filter=d', `--output=${list}`, 'HEAD~1', 'HEAD');
  const r = await filter(readFileSync(list, 'utf8').split('\n'), { sql: '["**/*.sql"]' });
  assert.equal(r.totalFiles, 1);
  assert.deepEqual(r.applicable[0].files, [accented]);
});

test('git-quoted path is refused', () =>
  assert.rejects(filter(['"db/altera\\303\\247\\303\\243o.sql"'], { sql: '["**/*.sql"]' }), /core\.quotepath/));

test('name-status line is refused', () =>
  assert.rejects(filter(['M\tsrc/a.cs'], { cs: '["**/*.cs"]' }), /name-status/));

test('forbidden file goes to nameOnly, whatever the case', async () => {
  const r = await filter(['Web.config', 'src/a.cs'], { all: '["**/*"]' }, ['**/web.config']);
  assert.deepEqual(r.applicable[0].files, ['src/a.cs']);
  assert.deepEqual(r.applicable[0].nameOnly, ['Web.config']);
  assert.deepEqual(r.forbidden, ['Web.config']);
});

test('exclusion glob with braces protects both extensions', async () => {
  const r = await filter(['certs/a.pem', 'certs/b.pfx'], { all: '["**/*"]' }, ['**/*.{pfx,pem}']);
  assert.equal(r.forbidden.length, 2);
  assert.deepEqual(r.applicable[0].files, []);
});

test('malformed exclusion glob stops the script', () =>
  assert.rejects(filter(['a.pem'], { all: '["**/*"]' }, ['**/*.{pfx']), /ExcludeList: /));

test('malformed rule glob goes to invalid and the others still run', async () => {
  const r = await filter(['src/a.cs'], { bad: '[**/*.{cs,js}]', good: '["**/*.cs"]' });
  assert.equal(r.applicable[0].id, 'good');
  assert.match(r.invalid[0].reason, /glob/);
});

test('without -ExcludeList nothing is forbidden, and an empty list is accepted', async () => {
  const r = await filter([], { cs: '["**/*.cs"]' });
  assert.deepEqual(r.forbidden, []);
});

test('exclusion list: a folder protects its files, a quoted line stops the script', async () => {
  const r = await filter(['secrets/a.txt', 'src/a.cs'], { all: '["**/*"]' }, ['/secrets/']);
  assert.deepEqual(r.forbidden, ['secrets/a.txt']);
  await assert.rejects(filter(['web.config'], { all: '["**/*"]' }, ['"**/web.config"']), /ExcludeList: /);
});
