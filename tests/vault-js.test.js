// Unit tests for macos/scripts/vault.js (run: node --test tests/)
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const VaultCore = require('../macos/scripts/vault.js');

const fixture = fs.readFileSync(path.join(__dirname, 'fixtures', 'obsidian.json'), 'utf8');

function memoryIO(text) {
    const files = { '/cfg.json': text };
    let counter = 0;
    return {
        files,
        read: (file) => files[file] || '',
        write: (file, value) => { files[file] = value; },
        randomByte: () => (counter += 37),
        now: () => 42,
    };
}

test('finds a known vault, ignoring letter case and trailing slash', () => {
    const io = memoryIO(fixture);
    assert.strictEqual(VaultCore.execute(['find', '/cfg.json', '/notes/work/'], io), '1111111111111111');
    assert.strictEqual(VaultCore.execute(['find', '/cfg.json', '/notes/none'], io), '');
});

test('lists open vaults', () => {
    assert.strictEqual(VaultCore.execute(['open-ids', '/cfg.json'], memoryIO(fixture)), '1111111111111111');
});

test('adds a new vault and keeps every other setting', () => {
    const io = memoryIO(fixture);
    const id = VaultCore.execute(['add', '/cfg.json', '/notes/New ঘর/', '2222222222222222'], io);
    assert.match(id, /^[0-9a-f]{16}$/);
    const saved = JSON.parse(io.files['/cfg.json']);
    assert.deepStrictEqual(saved.vaults[id], { path: '/notes/New ঘর', ts: 42 });
    assert.strictEqual(saved.vaults['2222222222222222'].open, true);
    assert.strictEqual(saved.updateDisabled, true);
    assert.strictEqual(saved.frame, 'hidden');
});

test('adding a known vault does not write', () => {
    const io = memoryIO(fixture);
    assert.strictEqual(VaultCore.execute(['add', '/cfg.json', '/notes/Personal'], io), '2222222222222222');
    assert.strictEqual(io.files['/cfg.json'], fixture);
});

test('works when obsidian.json is missing or empty', () => {
    const io = memoryIO('');
    const id = VaultCore.execute(['add', '/cfg.json', '/x'], io);
    assert.strictEqual(JSON.parse(io.files['/cfg.json']).vaults[id].path, '/x');
});

test('rejects a file that is not a JSON object', () => {
    assert.throws(() => VaultCore.execute(['find', '/cfg.json', '/x'], memoryIO('[1]')));
});
