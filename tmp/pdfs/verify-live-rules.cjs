const fs = require('node:fs');
const path = require('node:path');
const base = path.resolve('backend/firebase/rules-tests/node_modules/firebase-tools/lib');
const auth = require(path.join(base, 'auth'));
const {requireAuth} = require(path.join(base, 'requireAuth'));
const {Client} = require(path.join(base, 'apiv2'));
(async () => {
  const options = {project: 'get-estimates-pk', nonInteractive: true};
  const account = auth.getGlobalDefaultAccount();
  if (account) auth.setActiveAccount(options, account);
  await requireAuth(options);
  const client = new Client({urlPrefix: 'https://firebaserules.googleapis.com'});
  const release = await client.get('/v1/projects/get-estimates-pk/releases/cloud.firestore');
  const rules = await client.get('/v1/' + release.body.rulesetName);
  const live = rules.body.source.files.find(f => f.name.endsWith('.rules'));
  const normalize = value => value.replace(/\r\n/g, '\n').trim();
  console.log(JSON.stringify({ruleset: release.body.rulesetName, matchesRoot: !!live && normalize(live.content) === normalize(fs.readFileSync('firestore.rules', 'utf8'))}));
})().catch(error => { console.error(error.message); process.exitCode = 1; });
