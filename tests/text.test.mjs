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
  has('README.md', /`\/devline:qa-run`/);
  has('.claude-plugin/plugin.json', /"version": "0\.5\.0"/);
  has('CHANGELOG.md', /^## 0\.5\.0/m);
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

test('git grep exclusion covers globs without a folder', () => {
  for (const f of ['agents/rule-evaluator.md', 'agents/finding-verifier.md', 'agents/spec-auditor.md', 'references/principles.md']) has(f, /without `\/` needs `\*\*\/` in front/);
});

test('a file the user had staged stays out of the commit', () => has('skills/implement/SKILL.md', /`git commit -m <message> -- <files>`/));

test('resuming at step start still creates the branch and measures the baseline', () => has('skills/implement/SKILL.md', /With `step: start`, do step 1 in full/));

test('what the plan or the run already says is not asked again', () => {
  has('skills/implement/SKILL.md', /neither the plan nor\s+`run\.covers` says it/);
  has('skills/spec-plan/SKILL.md', /not\s+saved in the profile goes to "Access and data"/);
  has('templates/work-item/plan.md', /\{\{Test writes\}\}/);
});

test('a decision taken at a stop is recognizable later', () => {
  for (const f of ['skills/decisions/SKILL.md', 'templates/work-item/decisions.md', 'skills/implement/SKILL.md', 'skills/status/SKILL.md']) has(f, /at a stop of the run/);
});

test('the run writes what a compaction would lose', () => {
  has('skills/implement/SKILL.md', /`run\.baseline`/);
  has('skills/implement/SKILL.md', /`run\.rounds`/);
  has('skills/implement/SKILL.md', /put its SHA in the task status/);
});

test('the run is offered only without arguments, and once when declined', () => {
  has('skills/implement/SKILL.md', /called without `T-xx`, `--next` or `--all`/);
  has('skills/implement/SKILL.md', /run declined for PR n/);
});

test('the check against the original is recorded in every approval', () => {
  has('skills/spec-plan/SKILL.md', /\*\*Approve only\*\*: approve both files, add the gate `spec and plan` \(quote, `source_check`\)/);
  has('skills/spec-plan/SKILL.md', /write the result in its gate/);
});

test('reports carry the commit in the name and in the tables', () => {
  has('skills/pr-review/SKILL.md', /reviews\/<date>-<pr or branch>-<short sha>\.md/);
  for (const f of ['skills/ui-check/SKILL.md', 'skills/pr-open/SKILL.md']) has(f, /reviews\/ui-<date>-<short sha>\.md/);
  has('templates/work-item/validation.md', /\{\{Item\}\} \| Ref \|/);
  has('templates/work-item/validation.md', /\{\{Scenario\}\} \| Ref \|/);
});

test('every text on test_writes knows that a run may already have the answer', () => {
  for (const f of ['skills/validate/SKILL.md', 'references/repo-profile.md']) has(f, /neither the plan nor\s+(# )?`?run\.covers`? says it/);
});

const qaSections = ['Now', 'How to operate', 'Environment', 'Test data', 'Cases', 'Failures', 'Divergences'];
const qaStatus = ['pending', 'ok', 'failed', 'blocked', 'known', 'not-applicable'];

test('qa-run: one file, fixed words, order of the sections', () => {
  const skill = 'skills/qa-run/SKILL.md', template = 'templates/work-item/qa.md';
  for (const s of qaStatus) has(skill, new RegExp('`' + s + '`'));
  let last = -1;
  for (const s of qaSections) {
    const at = readRepo(template).indexOf(`## {{${s}}}`);
    assert.ok(at > last, `${s} missing or out of order`);
    last = at;
  }
  has(template, /\| ID \| \{\{Steps\}\} \| \{\{Expected\}\} \| \{\{Source\}\} \| \{\{Needs\}\} \| Status \| \{\{Result\}\} \|/);
  has('references/work-item-folder.md', /^\s+qa\.md/m);
  for (const p of ['CT-xx', 'E-xx', 'M-xx', 'F-xx']) has('references/work-item-folder.md', new RegExp('`' + p + '`'));
});

test('qa-run: rules of the execution come first', () => {
  const t = readRepo('skills/qa-run/SKILL.md');
  assert.ok(t.indexOf('## Rules while running') > 0 && t.indexOf('## Rules while running') < t.indexOf('## 1.'));
  for (const r of [/read `qa\.md` again/, /Never stop because one case is blocked/, /in one message/, /production/, /[Nn]ever ask for a password/, /did not create/])
    has('skills/qa-run/SKILL.md', r);
});

test('qa-run: what the proof taught', () => {
  for (const r of [/every user role/, /asked \*\*once\*\*/, /more test\s+records of the same kinds/, /not `pending`: it is `blocked`/, /only the rows that are not `ok`/, /Say each thing once/])
    has('skills/qa-run/SKILL.md', r);
});

test('qa-run: a recorded decision is not reported as a defect', () => {
  const skill = 'skills/qa-run/SKILL.md';
  has(skill, /look for a decision\*\*/);
  has(skill, /It is\s+not a defect/);
  has(skill, /\| `known` \| [^|\n]*`open`, `to confirm` or `to fix`/);
  has(skill, /spec as changed by the valid decisions/);
});

test('qa-run: the yes is written down, and an unclear answer to a permission is a no', () => {
  const skill = 'skills/qa-run/SKILL.md';
  has(skill, /Write the yes\s+in \*\*Now\*\*/);
  has(skill, /No yes written in \*\*Now\*\*: ask the\s+question of section 4 before any write/);
  has(skill, /unclear answer to a \*\*permission\*\*[^.]*is\s+a\s+\*\*no\*\*/);
  has('templates/work-item/qa.md', /\{\{Authorized:/);
});

test('qa-run: without a profile there is still a list of files not to open', () => {
  has('skills/qa-run/SKILL.md', /No repository profile: [\s\S]*?`\*\*\/\.env\*`[\s\S]*?`CLAUDE\.md` forbids/);
  has('references/repo-profile.md', /except `\/devline:qa-run`/);
});

test('qa-run: the retest marks what it will repeat, the answered divergences included', () => {
  has('skills/qa-run/SKILL.md', /Before running, set to `pending`/);
  has('skills/qa-run/SKILL.md', /`known` ones whose `DIV-xx` was answered/);
});

test('validate does not write in the qa.md of another environment', () => {
  has('skills/validate/SKILL.md', /Do not change `qa\.md`/);
  not('skills/validate/SKILL.md', /write each result in its row/);
});

test('the changelog tells what weakens the numbers of qa-run', () => {
  has('CHANGELOG.md', /second round/);
  has('CHANGELOG.md', /Not tried:[^.]*`--retest`/);
});

test('qa.md is known by the neighbours', () => {
  for (const s of ['validate', 'qa-divergences', 'status']) has(`skills/${s}/SKILL.md`, /`\/devline:qa-run`/);
  for (const s of ['validate', 'status']) has(`skills/${s}/SKILL.md`, /`qa\.md`/);
  has('skills/validate/SKILL.md', /`CT-xx`/);
  has('skills/qa-divergences/SKILL.md', /^description: .*To run the QA as the tester, use qa-run instead\.$/m);
  has('skills/status/SKILL.md', /`qa` with `qa\.md` \|.*--retest/);
});
