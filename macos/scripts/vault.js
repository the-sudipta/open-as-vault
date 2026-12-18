// Open as Vault for Obsidian (macOS)
// Reads and updates Obsidian's vault list (obsidian.json).
// Runs with the JavaScript engine that ships with every Mac:
//
//   osascript -l JavaScript vault.js find     CONFIG PATH
//   osascript -l JavaScript vault.js open-ids CONFIG
//   osascript -l JavaScript vault.js add      CONFIG PATH [REOPEN_ID ...]
//
// Only the "vaults" section is changed. Every other setting is kept, and a
// backup is written next to the file as obsidian.json.bak.

/* exported run */

const VaultCore = {
    normalize(path) {
        const trimmed = String(path).replace(/\/+$/, '');
        return trimmed || '/';
    },

    samePath(first, second) {
        if (!first || !second) return false;
        // Mac disks ignore letter case by default, so "Notes" and "notes" match.
        return VaultCore.normalize(first).toLowerCase() === VaultCore.normalize(second).toLowerCase();
    },

    parse(text) {
        let config = {};
        if (text && text.trim()) config = JSON.parse(text);
        if (config === null || typeof config !== 'object' || Array.isArray(config)) {
            throw new Error('obsidian.json does not contain a JSON object');
        }
        if (config.vaults === null || typeof config.vaults !== 'object' || Array.isArray(config.vaults)) {
            config.vaults = {};
        }
        return config;
    },

    findVaultId(config, vaultPath) {
        for (const id of Object.keys(config.vaults)) {
            const entry = config.vaults[id];
            if (entry && typeof entry === 'object' && VaultCore.samePath(entry.path, vaultPath)) return id;
        }
        return null;
    },

    openVaultIds(config) {
        return Object.keys(config.vaults).filter((id) => {
            const entry = config.vaults[id];
            return entry && typeof entry === 'object' && entry.open === true;
        });
    },

    newVaultId(config, randomByte) {
        let id;
        do {
            id = '';
            for (let i = 0; i < 8; i += 1) id += (randomByte() & 0xff).toString(16).padStart(2, '0');
        } while (Object.prototype.hasOwnProperty.call(config.vaults, id));
        return id;
    },

    addVault(config, vaultPath, reopenIds, randomByte, now) {
        const id = VaultCore.newVaultId(config, randomByte);
        config.vaults[id] = { path: VaultCore.normalize(vaultPath), ts: now };
        for (const other of reopenIds || []) {
            const entry = config.vaults[other];
            if (entry && typeof entry === 'object') entry.open = true;
        }
        return id;
    },

    // Runs one command. "io" supplies file access, so tests can run it too.
    execute(args, io) {
        const [command, configFile, vaultPath, ...rest] = args;
        const config = VaultCore.parse(io.read(configFile));

        if (command === 'find') return VaultCore.findVaultId(config, vaultPath) || '';
        if (command === 'open-ids') return VaultCore.openVaultIds(config).join('\n');
        if (command === 'add') {
            let id = VaultCore.findVaultId(config, vaultPath);
            if (!id) {
                id = VaultCore.addVault(config, vaultPath, rest, io.randomByte, io.now());
                io.write(configFile, JSON.stringify(config));
            }
            return id;
        }
        throw new Error(`Unknown command: ${command}`);
    },
};

function macIO() {
    ObjC.import('Foundation');
    const fileManager = $.NSFileManager.defaultManager;

    return {
        read(path) {
            if (!fileManager.fileExistsAtPath(path)) return '';
            const text = $.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null);
            return text.isNil() ? '' : ObjC.unwrap(text);
        },
        write(path, text) {
            const folder = $(path).stringByDeletingLastPathComponent;
            fileManager.createDirectoryAtPathWithIntermediateDirectoriesAttributesError(folder, true, $(), null);
            if (fileManager.fileExistsAtPath(path)) {
                const backup = `${path}.bak`;
                fileManager.removeItemAtPathError(backup, null);
                fileManager.copyItemAtPathToPathError(path, backup, null);
            }
            const ok = $(text).writeToFileAtomicallyEncodingError(path, true, $.NSUTF8StringEncoding, null);
            if (!ok) throw new Error(`Could not write ${path}`);
        },
        randomByte() {
            return Math.floor(Math.random() * 256);
        },
        now() {
            return Date.now();
        },
    };
}

function run(argv) {
    return VaultCore.execute(argv, macIO());
}

if (typeof module !== 'undefined') module.exports = VaultCore;
