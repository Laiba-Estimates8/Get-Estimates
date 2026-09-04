const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {spawnSync} = require('node:child_process');

const root = path.resolve(__dirname, '../../../..');
const config = JSON.parse(fs.readFileSync(path.join(root, 'firebase.json'), 'utf8'));
const project = JSON.parse(fs.readFileSync(path.join(root, '.firebaserc'), 'utf8')).projects.default;
const source = path.join(root, config.functions.source);
const names = ['listInspirationFeed', 'syncInspirationFeedFromGallery',
  'syncInspirationFeedFromProduct', 'backfillInspirationFeed'];
const selected = process.argv.slice(2);
if (!selected.length || selected.some(name => !names.includes(name))) {
  throw new Error('Specify only the carousel function names to deploy.');
}
const build = spawnSync('npm', ['run', 'build'], {cwd: source, stdio: 'inherit'});
if (build.status !== 0) process.exit(build.status || 1);
const staging = fs.mkdtempSync(path.join(os.tmpdir(), 'getestimates-carousel-'));
const target = path.join(staging, 'functions');
fs.mkdirSync(target);
fs.cpSync(path.join(source, 'lib'), path.join(target, 'lib'), {recursive: true});
const pkg = JSON.parse(fs.readFileSync(path.join(source, 'package.json'), 'utf8'));
pkg.main = 'lib/carousel_index.js';
fs.writeFileSync(path.join(target, 'package.json'), JSON.stringify(pkg, null, 2));
fs.copyFileSync(path.join(source, 'package-lock.json'), path.join(target, 'package-lock.json'));
const install = spawnSync('npm', ['ci', '--omit=dev'], {cwd: target, stdio: 'inherit'});
if (install.status !== 0) process.exit(install.status || 1);
const stagingConfig = path.join(staging, 'firebase.json');
fs.writeFileSync(stagingConfig, JSON.stringify({functions: {
  source: 'functions', codebase: config.functions.codebase,
  ignore: ['node_modules', '.git'],
}}));
const deploy = spawnSync('firebase', ['deploy', '--config', stagingConfig, '--project', project,
  '--only', selected.map(name => `functions:${config.functions.codebase}:${name}`).join(','),
  '--non-interactive', '--force'], {cwd: root, stdio: 'inherit', env: process.env});
process.exitCode = deploy.status ?? 1;
