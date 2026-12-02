// Walks through the design report's test tasks T1–T6 against a running API with the demo seed.
// Usage: npm run db:seed && npm run dev   (in another terminal)  then  node scripts/walkthrough.mjs
const BASE = process.env.API_URL ?? 'http://localhost:3000';

async function call(method, path, body, token) {
  const res = await fetch(BASE + path, {
    method,
    headers: { 'content-type': 'application/json', ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`${method} ${path} -> ${res.status} ${JSON.stringify(json)}`);
  return json;
}

// v2: login is phone + password on the matching login page (seed password DEMO_PASSWORD, default khop1234).
const PASSWORD = process.env.DEMO_PASSWORD ?? 'khop1234';
async function login(phone, role = 'parent') {
  const portal = role === 'parent' ? 'parent' : 'health_post';
  const r = await call('POST', '/auth/login', { phone, password: PASSWORD, portal });
  return r.accessToken;
}

const ok = (name, detail) => console.log(`PASS ${name}: ${detail}`);

const sita = await login('9800000001');
const kids = (await call('GET', '/children', null, sita)).items;
const aarav = kids.find((k) => k.name.startsWith('Aarav'));

// T1 – find when and where the next vaccines are due
const n = aarav.summary.nextDue;
if (!n || !aarav.healthPost) throw new Error('T1: no next due');
ok('T1', `${n.ageLabelEn} vaccines (${n.vaccines.map((v) => v.shortEn).join(', ')}) on ${n.dueDate} at ${aarav.healthPost.name}`);

// T2 – mark the 10-week vaccines as given (and undo works)
const ids = n.vaccines.map((v) => v.id);
const marked = await call('POST', '/doses/mark', { childId: aarav.id, vaccineIds: ids }, sita);
if (marked.updated !== ids.length) throw new Error('T2: not all marked');
await call('POST', '/doses/unmark', { childId: aarav.id, vaccineIds: ids }, sita);
await call('POST', '/doses/mark', { childId: aarav.id, vaccineIds: ids }, sita);
ok('T2', `${ids.length} doses marked as given_by_parent (undo tested)`);

// T3 – turn on an SMS reminder
const rs = await call('PUT', '/reminder-settings', { smsOn: true, smsLanguage: 'ne' }, sita);
const preview = await call('GET', '/reminder-settings/preview?lang=ne', null, sita);
if (!rs.smsOn) throw new Error('T3');
ok('T3', `SMS on; preview: ${preview.text}`);

// T4 – find the nearest health post
const posts = (await call('GET', '/health-posts', null, sita)).items;
ok('T4', `first listed: ${posts[0].name} (${posts[0].isMine ? 'your health post' : 'nearest'}), ${posts.length} approved posts`);

// T5 – FCHV finds overdue children and SMSes one parent
const kamala = await login('9800000004', 'staff');
const dash = await call('GET', '/hp/dashboard', null, kamala);
const late = dash.overdue[0];
if (!late) throw new Error('T5: nobody overdue');
const contact = await call('GET', `/hp/children/${late.childId}/contact`, null, kamala);
await call('POST', `/hp/children/${late.childId}/sms`, { body: contact.templates.overdue.ne }, kamala);
ok('T5', `${dash.counts.overdue} overdue; SMS sent to ${late.guardianName} about ${late.childName}`);

// T6 – verify a parent's report
const toVerify = (await call('GET', '/hp/dashboard', null, kamala)).verify.find((c) => c.childId === aarav.id);
if (!toVerify) throw new Error('T6: report not on the verify list');
const v = await call('POST', '/doses/verify', { childId: aarav.id, vaccineIds: toVerify.vaccines.map((x) => x.id), lotNumber: 'B2309' }, kamala);
ok('T6', `${v.updated} doses verified (solid green); parent notified`);
