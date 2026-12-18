// Runs macos/scripts/vault.js under Node with real file access (test only).
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const [script, ...args] = process.argv.slice(2);
const VaultCore = require(path.resolve(script));
const io = {
    read: (file) => (fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : ''),
    write: (file, text) => {
        fs.mkdirSync(path.dirname(file), { recursive: true });
        if (fs.existsSync(file)) fs.copyFileSync(file, `${file}.bak`);
        fs.writeFileSync(file, text);
    },
    randomByte: () => crypto.randomBytes(1)[0],
    now: () => Date.now(),
};
try {
    process.stdout.write(`${VaultCore.execute(args, io)}\n`);
} catch (error) {
    process.stderr.write(`${error.message}\n`);
    process.exit(1);
}
