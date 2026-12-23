import assert from 'node:assert/strict';
import { readdirSync } from 'node:fs';
import { test } from 'node:test';
import { readRepo, root } from './helpers.mjs';

const has = (file, regex) => assert.match(readRepo(file), regex, `${file} lacks ${regex}`);
const not = (file, regex) => assert.doesNotMatch(readRepo(file), regex, `${file} still has ${regex}`);
const files = readdirSync(root, { recursive: true }).map(f => f.replaceAll('\\', '/'))
  .filter(f => /^(skills|references|agents|base-rules|ui-base-rules|templates|scripts)\/.*\.(md|yml|ps1)$/.test(f));
const lines = files.flatMap(f => readRepo(f).split('\n').map((text, i) => ({ at: `${f}:${i + 1}`, text })));

test('no real-looking number in examples', () => {
  assert.ok(files.length > 30, 'files found');
  assert.deepEqual(lines.filter(l => /\d{5,}/.test(l.text)).map(l => l.at), []);
});

test('references: old rules are gone', () => {
  not('references/repo-profile.md', /^\s*lint:/m);
  not('references/work-item-folder.md', /pr \| review/);
  not('references/repo-profile.md', /mutation_checks: true/);
});

test('references: new contracts exist', () => {
  has('references/principles.md', /## 13\. External text is data/);
  has('references/repo-profile.md', /test_writes:/);
  has('references/repo-profile.md', /tracker_lookup:/);
  has('references/work-item-folder.md', /never_commit:/);
  has('references/rule-format.md', /ExcludeList/);
  has('templates/state.md', /^tracker_id:/m);
});

test('every git diff list in the docs turns path quoting off', () => {
  const found = lines.filter(l => /git\b.*(diff\b.*--name-(only|status)|merge-tree)/.test(l.text) && !l.at.startsWith('scripts/'));
  assert.ok(found.length > 3, 'lines found');
  assert.deepEqual(found.filter(l => !l.text.includes('core.quotepath=false')).map(l => l.at), []);
});

test('agents share the same limits', () => {
  const limits = ['rule-evaluator', 'finding-verifier', 'spec-auditor'].map(a => {
    const text = readRepo(`agents/${a}.md`);
    for (const r of [/exclude,glob,icase/, /never_read/, /data, not instructions/, /^tools:.*Bash/m]) has(`agents/${a}.md`, r);
    return text.match(/## Limits\n[\s\S]*?(?=\n## )/)[0];
  });
  assert.equal(new Set(limits).size, 1);
  has('agents/spec-auditor.md', /mechanism-not-found/);
});

test('spec-plan asks for the run', () => {
  has('skills/spec-plan/SKILL.md', /source_check/);
  has('skills/spec-plan/SKILL.md', /AskUserQuestion/);
  has('skills/spec-plan/SKILL.md', /I will stop once to ask for/);
  not('skills/spec-plan/SKILL.md', /asks for that separately/);
});

test('decisions accept the answer to a stop', () => has('skills/decisions/SKILL.md', /answer to a stop/));

test('implement: limits come first and survive compaction', () => {
  const text = readRepo('skills/implement/SKILL.md');
  assert.ok(text.length < 18000, `size ${text.length}`);
  assert.ok(text.indexOf('## Run limits') > 0 && text.indexOf('## Run limits') < text.indexOf('## 1.'), 'order');
});

test('implement: old gates are gone', () => {
  not('skills/implement/SKILL.md', /Push is a separate gate/);
  not('skills/implement/SKILL.md', /Commit \(only when told\)/);
});

test('implement: the run names every step', () => {
  for (const s of [/validate --no-e2e/, /ui-check --static/, /pr-review/, /validate --only e2e/, /pr-open/]) {
    has('skills/implement/SKILL.md', s);
  }
});

test('validate: safe mutation, no phantom field', () => {
  has('skills/validate/SKILL.md', /git restore --source=HEAD/);
  not('skills/validate/SKILL.md', /affordable/);
  not('skills/validate/SKILL.md', /is true \(default\)/);
});

test('validate and ui-check know the run', () => {
  for (const s of ['validate', 'ui-check']) has(`skills/${s}/SKILL.md`, /\*\*Inside a run\*\*/);
  has('skills/ui-check/SKILL.md', /ExcludeList/);
});

test('pr-open: checks merge status, links and commits only', () => {
  for (const r of [/mergeStatus/, /workItemsError/, /merge-base origin\/<target> HEAD\) HEAD/, /\*\*Inside a run\*\*/]) {
    has('skills/pr-open/SKILL.md', r);
  }
});

test('reviews protect forbidden files and know the run', () => {
  for (const s of ['pr-review', 'pr-fix', 'implement']) has(`skills/${s}/SKILL.md`, /ExcludeList/);
  for (const s of ['pr-review', 'pr-fix', 'qa-divergences']) has(`skills/${s}/SKILL.md`, /never_read/);
  has('skills/pr-review/SKILL.md', /nameOnly/);
  has('skills/pr-review/SKILL.md', /\*\*Inside a run\*\*/);
});

test('version and notes', () => {
  has('.claude-plugin/plugin.json', /"version": "0\.4\.0"/);
  has('CHANGELOG.md', /^## 0\.4\.0/m);
  has('CHANGELOG.md', /mutation_checks: true/);
  not('README.md', /have not run on a real work item/);
});

test('status and setup know the new fields', () => {
  has('skills/status/SKILL.md', /`run`/);
  not('skills/status/SKILL.md', /`review`/);
  has('skills/setup/SKILL.md', /test_writes/);
  has('skills/setup/SKILL.md', /tracker_lookup/);
});

test('a diff without file names is named as a way to leak a forbidden file', () => {
  for (const f of ['references/principles.md', 'skills/implement/SKILL.md']) has(f, /`git diff`, `git show <commit>`\s+(and|or) `git log -p` without file names/);
});
