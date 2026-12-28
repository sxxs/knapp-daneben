// Uploads the exported app and hands it to the internal testers. testflight.sh calls it.
//   node testflight.mjs --pruefen                              only look: key, app, builds, groups. Changes nothing
//   node testflight.mjs <file.ipa> <version> <build>           upload, wait, "Zu testen" from TESTFLIGHT.md, internal group
//   node testflight.mjs --ohne-upload <version> <build>        the build is up already, only the rest
// Neither the key nor the team may appear in here or in the output: the repository is public.
import { execFileSync } from 'node:child_process';
import { createPrivateKey, sign } from 'node:crypto';
import { existsSync, readFileSync, readdirSync } from 'node:fs';
import { homedir } from 'node:os';
import { join } from 'node:path';

const BUNDLE = 'io.github.sxxs.knapp-daneben', GROUP = 'Intern', PAUSE = 20000;
const stop = (text) => { console.error(text); process.exit(1); };
const wait = () => new Promise((r) => setTimeout(r, PAUSE));

const home = join(homedir(), '.appstoreconnect'), keys = join(home, 'private_keys');
const ids = existsSync(keys) ? readdirSync(keys).map((f) => /^AuthKey_(\w+)\.p8$/.exec(f)?.[1]).filter(Boolean) : [];
const keyId = process.env.ASC_KEY_ID || (ids.length === 1 ? ids[0] : stop(ids.length ? 'Mehrere Schlüssel: ASC_KEY_ID setzen.' : `Kein Schlüssel in ${keys}.`));
if (!ids.includes(keyId)) stop(`Der Schlüssel aus ASC_KEY_ID liegt nicht in ${keys}.`);
const issuer = process.env.ASC_ISSUER_ID || (existsSync(join(home, 'issuer')) ? readFileSync(join(home, 'issuer'), 'utf8').trim() : stop(`ASC_ISSUER_ID oder ${join(home, 'issuer')} fehlt.`));
const key = createPrivateKey(readFileSync(join(keys, `AuthKey_${keyId}.p8`)));

function token() {
  const part = (o) => Buffer.from(JSON.stringify(o)).toString('base64url'), now = Math.floor(Date.now() / 1000);
  const text = `${part({ alg: 'ES256', kid: keyId, typ: 'JWT' })}.${part({ iss: issuer, iat: now, exp: now + 900, aud: 'appstoreconnect-v1' })}`;
  return `${text}.${sign('sha256', Buffer.from(text), { key, dsaEncoding: 'ieee-p1363' }).toString('base64url')}`;
}
async function api(method, path, data) {
  const r = await fetch('https://api.appstoreconnect.apple.com' + path, { method, headers: { Authorization: `Bearer ${token()}`, 'Content-Type': 'application/json' }, body: data && JSON.stringify({ data }) });
  const text = await r.text(), json = text ? JSON.parse(text) : {};
  if (!r.ok) throw new Error(`${method} ${path}: ${r.status} ${(json.errors ?? []).map((e) => e.detail || e.title).join(' ')}`);
  return json.data;
}
const q = (o) => new URLSearchParams(o).toString(), one = (type, id) => ({ data: { type, id } });

const app = (await api('GET', `/v1/apps?${q({ 'filter[bundleId]': BUNDLE })}`)).find((a) => a.attributes.bundleId === BUNDLE)
  ?? stop(`App Store Connect kennt ${BUNDLE} noch nicht, siehe TESTFLIGHT.md.`);
const groups = await api('GET', `/v1/apps/${app.id}/betaGroups?limit=50`);
const [what, version, build] = process.argv.slice(2);

if (what === '--pruefen') {
  const builds = await api('GET', `/v1/builds?${q({ 'filter[app]': app.id, sort: '-uploadedDate', limit: 5 })}`);
  console.log(`App: ${app.attributes.name} (${BUNDLE})`);
  console.log(`Fassungen: ${builds.map((b) => `${b.attributes.version} ${b.attributes.processingState}`).join(', ') || 'keine'}`);
  console.log(`Gruppen: ${groups.map((g) => `${g.attributes.name} (${g.attributes.isInternalGroup ? 'intern' : 'extern'})`).join(', ') || 'keine'}`);
  process.exit(0);
}
if (!what || !version || !build) stop('So geht es: node testflight.mjs <Datei.ipa | --ohne-upload> <Version> <Nummer>');

// The quoted block below "## Zu testen (<version>)", for this version only
const chapter = readFileSync(join(import.meta.dirname, '../TESTFLIGHT.md'), 'utf8').split(/^## /m).find((c) => c.startsWith(`Zu testen (${version})`));
const whatsNew = chapter?.split('\n').filter((l) => l.startsWith('>')).map((l) => l.replace(/^> ?/, '')).join('\n').trim();
if (!whatsNew) stop(`In TESTFLIGHT.md fehlt „Zu testen (${version})“.`);

if (what !== '--ohne-upload') {
  for (const step of ['--validate-app', '--upload-app']) {
    console.log(`altool ${step}`);
    try {
      execFileSync('xcrun', ['altool', step, '-f', what, '-t', 'ios', '--apiKey', keyId, '--apiIssuer', issuer], { stdio: 'inherit' });
    } catch { stop(`altool ${step} ist gescheitert, der Grund steht darüber.`); }   // the error itself would show the key ID
  }
}

console.log(`Apple verarbeitet ${version} (${build}) …`);
let done;
for (let i = 0; i < 135 && !done; i++) {                       // 45 minutes at most
  const found = (await api('GET', `/v1/builds?${q({ 'filter[app]': app.id, 'filter[version]': build, 'filter[preReleaseVersion.version]': version })}`))[0];
  const state = found?.attributes.processingState;
  if (state === 'VALID') done = found;
  else if (state === 'FAILED' || state === 'INVALID') stop(`Apple meldet ${state}. Der Grund kommt per Mail.`);
  else await wait();
}
if (!done) stop(`Apple ist noch nicht fertig. Später: node werkzeug/testflight.mjs --ohne-upload ${version} ${build}`);

const notes = (await api('GET', `/v1/builds/${done.id}/betaBuildLocalizations`)).find((n) => n.attributes.locale === 'de-DE');
if (notes) await api('PATCH', `/v1/betaBuildLocalizations/${notes.id}`, { type: 'betaBuildLocalizations', id: notes.id, attributes: { whatsNew } });
else await api('POST', '/v1/betaBuildLocalizations', { type: 'betaBuildLocalizations', attributes: { locale: 'de-DE', whatsNew }, relationships: { build: one('builds', done.id) } });

// A group with access to all builds gets each one by itself
const group = groups.find((g) => g.attributes.name === GROUP && g.attributes.isInternalGroup)
  ?? await api('POST', '/v1/betaGroups', { type: 'betaGroups', attributes: { name: GROUP, isInternalGroup: true, hasAccessToAllBuilds: true }, relationships: { app: one('apps', app.id) } });
if (!group.attributes.hasAccessToAllBuilds) await api('POST', `/v1/betaGroups/${group.id}/relationships/builds`, [{ type: 'builds', id: done.id }]);
const testers = await api('GET', `/v1/betaGroups/${group.id}/betaTesters?limit=50`);
console.log(`${version} (${build}) ist in der Gruppe „${GROUP}“, Tester darin: ${testers.length}.`);
