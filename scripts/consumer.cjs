// Run from the project root. No link to the development package is used.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const version = process.argv[2];
if (!['7.9.0', '8.0.2'].includes(version)) throw Error('Select 7.9.0 or 8.0.2');
const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'sfcheck-consumer-'));
console.log('Consumer directory', cwd);
const npm = (args, directory = cwd) =>
    execFileSync(process.execPath, [process.env.npm_execpath, ...args], {
        cwd: directory,
        stdio: 'inherit',
    });
for (const name of ['tests', 'examples', 'jest.config.js', 'sfdx-project.json']) {
    fs.cpSync(name, path.join(cwd, name), { recursive: true });
}
fs.mkdirSync(path.join(cwd, 'packages/apex'), { recursive: true });
const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
pkg.devDependencies['@salesforce/sfdx-lwc-jest'] = version;
if (process.argv[3] === '--artifact') {
    fs.copyFileSync('companion.tgz', path.join(cwd, 'companion.tgz'));
    pkg.devDependencies['@evan-hyer/lwc-jest'] = 'file:companion.tgz';
} else if (process.argv[3] === '--tarball') {
    const v = require('../packages/lwc-jest/package.json').version;
    pkg.devDependencies['@evan-hyer/lwc-jest'] =
        'https://registry.npmjs.org/@evan-hyer/lwc-jest/-/lwc-jest-' + v + '.tgz';
} else if (process.argv[3] === '--published') {
    pkg.devDependencies['@evan-hyer/lwc-jest'] =
        require('../packages/lwc-jest/package.json').version;
} else {
    npm(['pack', './packages/lwc-jest', '--pack-destination', cwd], process.cwd());
    pkg.devDependencies['@evan-hyer/lwc-jest'] =
        'file:' + fs.readdirSync(cwd).find((f) => f.endsWith('.tgz'));
}
fs.writeFileSync(path.join(cwd, 'package.json'), JSON.stringify(pkg));
npm(['install', '--no-audit', '--no-fund']);
npm(['test']);
