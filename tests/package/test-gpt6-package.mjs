import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../..', import.meta.url));
const read = (filename) => JSON.parse(fs.readFileSync(filename, 'utf8'));
const hash = (filename) => createHash('sha256').update(fs.readFileSync(filename)).digest('hex');
const manifest = read(path.join(root, '.codex-plugin/plugin.json'));
const version = '7.1.0-gpt6.1';
const catalogPath = '.agents/plugins/marketplace.json';

function checkCatalog(directory, expectedPath) {
  const catalog = read(path.join(directory, catalogPath));
  assert.equal(catalog.name, 'bettergood');
  assert.equal(catalog.interface.displayName, 'BetterGood');
  assert.equal(catalog.plugins.length, 1);
  const [entry] = catalog.plugins;
  assert.equal(entry.name, 'superpowers-gpt6');
  assert.equal(entry.category, 'Developer Tools');
  assert.equal(Object.hasOwn(entry, 'pluginId'), false);
  assert.deepEqual(entry.source, {source: 'local', path: expectedPath});
  const plugin = path.resolve(directory, entry.source.path);
  assert.deepEqual(read(path.join(plugin, '.codex-plugin/plugin.json')), manifest);
  return plugin;
}

test('repository catalog resolves the BetterGood plugin with native skill discovery', () => {
  checkCatalog(root, './');
  assert.equal(manifest.name, 'superpowers-gpt6');
  assert.equal(manifest.version, version);
  assert.equal(manifest.skills, './skills/');
  assert.deepEqual(manifest.hooks, {});
  assert.equal(manifest.interface.displayName, 'Superpowers GPT-6 — BetterGood');
  for (const asset of [manifest.interface.logo, manifest.interface.composerIcon]) {
    assert.ok(fs.statSync(path.join(root, asset)).isFile(), asset);
  }
});

const skills = [
  'brainstorming', 'diagnosing-superpowers', 'dispatching-parallel-agents',
  'executing-plans', 'finishing-a-development-branch', 'receiving-code-review',
  'requesting-code-review', 'subagent-driven-development', 'systematic-debugging',
  'test-driven-development', 'using-git-worktrees', 'using-superpowers',
  'verification-before-completion', 'writing-plans', 'writing-skills',
];

const index = 'only-on-explicit-superpowers-request-in-this-chat';
const entries = [...skills, index].sort();
const trackedSkills = execFileSync('git', ['ls-tree', '--name-only', '-r', 'HEAD', '--', 'skills'],
  {cwd: root, encoding: 'utf8'}).trim().split(/\r?\n/);

test('all harnesses point at the private plugin and version', () => {
  const registry = read(path.join(root, '.version-bump.json'));
  const required = [
    'package.json', 'gemini-extension.json', '.hermes-plugin/plugin.yaml',
    ...['antigravity', 'claude', 'codex', 'cursor', 'devin', 'kimi', 'muse']
      .map(host => '.' + host + '-plugin/plugin.json'),
  ];
  assert.deepEqual(registry.files.filter(({field}) => field === 'version')
    .map(({path}) => path).sort(), required.sort());
  for (const entry of registry.files) {
    const file = path.join(root, entry.path);
    if (entry.path.endsWith('/marketplace.json')) {
      assert.equal(entry.field, 'plugins.0.version');
      const [local] = read(file).plugins;
      assert.equal(local.name, manifest.name, entry.path);
      assert.equal(local.version, version, entry.path);
      continue;
    }
    assert.equal(entry.field, 'version');
    if (file.endsWith('.yaml')) {
      const yaml = fs.readFileSync(file, 'utf8');
      assert.ok(yaml.split(/\r?\n/).includes('name: superpowers-gpt6'));
      assert.ok(yaml.split(/\r?\n/).includes('version: ' + version));
    } else {
      assert.equal(read(file).name, manifest.name, entry.path);
      assert.equal(read(file).version, version, entry.path);
    }
  }
});

test('Codex discovers one guidance entry alongside all fifteen workflow IDs', () => {
  const installed = fs.readdirSync(path.join(root, 'skills')).filter((name) =>
    fs.existsSync(path.join(root, 'skills', name, 'SKILL.md')));
  assert.deepEqual(installed.sort(), entries);
  for (const name of entries) {
    const body = fs.readFileSync(path.join(root, 'skills', name, 'SKILL.md'), 'utf8');
    assert.match(body, new RegExp('^---\\r?\\nname: ' + name + '\\r?\\n'));
  }
});

test('only the guidance entry is eligible for implicit Codex invocation', () => {
  for (const name of skills) {
    const file = path.join(root, 'skills', name, 'agents/openai.yaml');
    assert.equal(fs.readFileSync(file, 'utf8').replaceAll('\r\n', '\n').trim(),
      'policy:\n  allow_implicit_invocation: false', name);
  }
  assert.ok(!fs.existsSync(path.join(root, 'skills', index, 'agents/openai.yaml')));
});

test('runtime skill references resolve in the private namespace', () => {
  const paths = [
    ...entries.map((name) => 'skills/' + name + '/SKILL.md'),
    ...trackedSkills.filter(file => file.endsWith('.md') && !file.endsWith('/SKILL.md')),
    'hooks/session-start', '.hermes-plugin/__init__.py', '.pi/extensions/superpowers.ts',
    '.opencode/plugins/superpowers.js', '.codex-plugin/plugin.json',
  ];
  for (const file of paths) {
    const text = fs.readFileSync(path.join(root, file), 'utf8');
    assert.equal(text.match(/\bsuperpowers:[a-z0-9-]+/)?.[0], undefined, file);
    for (const [, id] of text.matchAll(/\bsuperpowers-gpt6:([a-z0-9-]+)/g)) {
      assert.ok(id === 'skill-name' || entries.includes(id), file + ' uses ' + id);
    }
  }
});

function archiveHashes(filename) {
  // .NET is already available with the PowerShell build tool, including on Windows.
  const command = [
    '$ErrorActionPreference = "Stop"',
    '$archive = [IO.Compression.ZipFile]::OpenRead($env:GPT6_VERIFY_ARCHIVE)',
    'try {',
    '  $rows = foreach ($entry in $archive.Entries) {',
    '    $stream = $entry.Open()',
    '    try { [ordered]@{path=$entry.FullName;sha256=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)).ToLowerInvariant()} }',
    '    finally { $stream.Dispose() }',
    '  }',
    '  ConvertTo-Json -InputObject @($rows) -Compress',
    '} finally { $archive.Dispose() }',
  ].join('\n');
  const rows = JSON.parse(execFileSync('pwsh', ['-NoProfile', '-NonInteractive', '-Command', command], {
    encoding: 'utf8', env: {...process.env, GPT6_VERIFY_ARCHIVE: filename},
  }));
  const hashes = Object.fromEntries(rows.map(({path, sha256}) => [path, sha256]));
  assert.equal(Object.keys(hashes).length, rows.length, 'duplicate ZIP entries');
  return hashes;
}

const marketplace = process.env.GPT6_TEST_MARKETPLACE;
test('generated catalog, complete ZIP entries, source and archive digests agree', {skip: !marketplace}, () => {
  const plugin = checkCatalog(marketplace, './plugins/superpowers-gpt6');
  const record = read(path.join(plugin, 'PROVENANCE.json'));
  assert.equal(record.plugin, manifest.name);
  assert.equal(record.upstreamVersion, '7.1.0');
  assert.equal(record.upstreamRevision, '522986dabe61efd8bee711a6ffe30df679cf6195');
  assert.equal(record.priorCustomization, 'd93979d196ef78a15d60a2afc356f4a00555cb56');
  assert.match(record.candidate.baseRevision, /^[a-f0-9]{40}$/);
  assert.equal(record.candidate.kind, 'working-tree');
  assert.equal(record.version, version);
  const source = {};
  for (const row of record.candidate.sourceFiles) {
    assert.ok(path.resolve(root, row.path).startsWith(path.resolve(root) + path.sep), row.path);
    assert.equal(hash(path.join(root, row.path)), row.sha256, row.path);
    source[row.path] = row.sha256;
  }
  assert.equal(Object.keys(source).length, record.candidate.sourceFiles.length);
  for (const input of [catalogPath, '.version-bump.json', 'scripts/build-gpt6-package.ps1']) {
    assert.ok(source[input], input);
  }
  const expected = {};
  for (const row of record.packagedFiles) {
    assert.ok(path.resolve(plugin, row.path).startsWith(plugin + path.sep), row.path);
    assert.doesNotMatch(row.path, /(^|\/)(?:\.git|\.codex|\.superpowers|\.agents|auth\.json|config\.toml|credentials|\.env(?:\..+)?|tests|evals|dist|profiles?|node_modules|__pycache__|marketplace\.json)(?:\/|$)/i);
    assert.equal(hash(path.join(plugin, row.path)), row.sha256, row.path);
    assert.equal(source[row.path], row.sha256, row.path);
    expected[row.path] = row.sha256;
  }
  assert.equal(Object.keys(expected).length, record.packagedFiles.length);
  const pkg = read(path.join(plugin, 'package.json'));
  const muse = read(path.join(plugin, '.muse-plugin/plugin.json'));
  assert.deepEqual(muse.capabilities.skills.map(({id}) => id).sort(), skills);
  const runtime = [
    ...trackedSkills,
    'index.js', pkg.main, ...pkg.pi.extensions, 'GEMINI.md', '.hermes-plugin/__init__.py',
    'assets/antigravity-logo.png', manifest.interface.logo, manifest.interface.composerIcon,
    'hooks/session-start', 'hooks/run-hook.cmd', 'hooks/hooks.json', 'hooks/hooks-cursor.json',
    'LICENSE', 'README.md', 'docs/GPT6-RELEASE.md',
    ...muse.capabilities.skills.map(({path}) => path),
    ...read(path.join(root, '.version-bump.json')).files
      .filter(({field}) => field === 'version').map(({path}) => path),
    'skills/executing-plans/references/final-review.md',
    'skills/subagent-driven-development/references/plan-helpers.md',
    'skills/subagent-driven-development/references/review-snapshot.md',
  ];
  for (const [skill, names] of [
    ['executing-plans', ['task-start', 'task-done']],
    ['subagent-driven-development', ['sdd-repo', 'sdd-workspace', 'task-brief', 'review-package']],
  ]) {
    for (const name of names) {
      const file = 'skills/' + skill + '/scripts/' + name;
      runtime.push(file, file + '.ps1');
    }
  }
  for (const name of skills) {
    runtime.push('skills/' + name + '/SKILL.md');
    runtime.push('skills/' + name + '/agents/openai.yaml');
  }
  runtime.push('skills/' + index + '/SKILL.md');
  assert.equal(Object.keys(expected).filter(file => file.endsWith('/SKILL.md')).length, 16);
  assert.equal(Object.keys(expected).filter(file => file.endsWith('/agents/openai.yaml')).length, 15);
  const required = new Set(runtime.map(file => path.posix.normalize(file)));
  assert.deepEqual(Object.keys(expected).sort(), [...required].sort());
  expected['PROVENANCE.json'] = hash(path.join(plugin, 'PROVENANCE.json'));
  const dist = path.dirname(path.resolve(marketplace));
  const pluginZip = manifest.name + '-' + version + '.zip';
  const marketZip = 'bettergood-marketplace-' + version + '.zip';
  assert.deepEqual(archiveHashes(path.join(dist, pluginZip)), expected);
  const marketExpected = {[catalogPath]: hash(path.join(marketplace, catalogPath))};
  for (const [name, digest] of Object.entries(expected)) marketExpected['plugins/superpowers-gpt6/' + name] = digest;
  assert.deepEqual(archiveHashes(path.join(dist, marketZip)), marketExpected);
  const sums = fs.readFileSync(path.join(dist, 'SHA256SUMS.txt'), 'utf8').trim().split(/\r?\n/);
  assert.deepEqual(sums.sort(), [pluginZip, marketZip].map((name) => hash(path.join(dist, name)) + '  ' + name).sort());
});
