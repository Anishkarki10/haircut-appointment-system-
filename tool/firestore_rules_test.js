// Runs firestore.rules against the Firebase Rules API "test" endpoint (nothing is deployed).
// Usage (after `firebase login` with access to kapaltime):
//   firebase projects:list >/dev/null   # refreshes the CLI's access token
//   node tool/firestore_rules_test.js firestore.rules "$(node -e "process.stdout.write(require(require('os').homedir()+'/.config/configstore/firebase-tools.json').tokens.access_token)")"
const fs = require('fs');
const [,, rulesPath, token] = process.argv;
const D = '/databases/(default)/documents';
const auth = (uid, verified = true) => ({ uid, token: { email_verified: verified, email: `${uid}@test.com` } });
const userDoc = (uid, extra = {}) => ({ id: uid, firstName: 'Test', lastName: 'Barber', name: 'Test Barber',
  contact: '+9779800000000', email: `${uid}@test.com`, address: 'Boudha', profilePhoto: null,
  appointmentReminders: true, bookingChanges: true, role: 'barber', shopName: 'Test Shop', title: '', about: '',
  specialties: '', acceptingClients: true, services: [], approvalStatus: 'pending', ...extra });
const shop = (uid, extra = {}) => ({ barberId: uid, barberName: 'Test Barber', shopName: 'KapalTime Test Shop',
  title: 'Professional Barber', specialties: 'Haircut', acceptingClients: true, address: 'Boudha, Kathmandu',
  latitude: 27.72153, longitude: 85.36201, services: ['haircut', 'beard', 'hair_wash'], startingPrice: 200, ...extra });
// Mock the user document that isBarber() reads, and say nobody is in /admins.
const mocks = (uid, role, status) => [
  { function: 'get', args: [{ exactValue: `${D}/users/${uid}` }], result: { value: { data: { role, approvalStatus: status } } } },
  { function: 'exists', args: [{ anyValue: {} }], result: { value: false } },
];
const shopWrite = (name, expect, uid, data, { as = uid, role = 'barber', status = 'approved', verified = true, method = 'create' } = {}) => ({
  name, expectation: expect,
  request: { auth: auth(as, verified), method, path: `${D}/shops/${uid}`, resource: { data } },
  ...(method === 'update' ? { resource: { data: shop(uid) } } : {}),
  functionMocks: mocks(as, role, status),
});
const cases = [
  shopWrite('approved barber publishes own shop', 'ALLOW', 'b1', shop('b1')),
  shopWrite('approved barber updates own shop', 'ALLOW', 'b1', shop('b1', { latitude: 27.7, acceptingClients: false }), { method: 'update' }),
  shopWrite('shop with no services (startingPrice null)', 'ALLOW', 'b1', shop('b1', { services: [], startingPrice: null })),
  shopWrite('pending barber cannot publish', 'DENY', 'b1', shop('b1'), { status: 'pending' }),
  shopWrite('unverified barber cannot publish', 'DENY', 'b1', shop('b1'), { verified: false }),
  shopWrite('customer cannot publish', 'DENY', 'c1', shop('c1'), { role: 'customer' }),
  shopWrite("barber cannot write another barber's shop", 'DENY', 'b2', shop('b2'), { as: 'b1' }),
  shopWrite('barberId must match doc id', 'DENY', 'b1', shop('b2')),
  shopWrite('0,0 placeholder rejected', 'DENY', 'b1', shop('b1', { latitude: 0, longitude: 0 })),
  shopWrite('latitude out of range rejected', 'DENY', 'b1', shop('b1', { latitude: 89 })),
  shopWrite('coordinates as strings rejected', 'DENY', 'b1', shop('b1', { latitude: '27.7' })),
  shopWrite('acceptingClients "true" string rejected', 'DENY', 'b1', shop('b1', { acceptingClients: 'true' })),
  shopWrite('empty address rejected', 'DENY', 'b1', shop('b1', { address: '' })),
  shopWrite('unknown service id rejected', 'DENY', 'b1', shop('b1', { services: ['haircut', 'massage'], startingPrice: 500 })),
  shopWrite('duplicate service id rejected', 'DENY', 'b1', shop('b1', { services: ['haircut', 'haircut'], startingPrice: 500 })),
  shopWrite('wrong (cheaper) startingPrice rejected', 'DENY', 'b1', shop('b1', { startingPrice: 50 })),
  shopWrite('startingPrice as string rejected', 'DENY', 'b1', shop('b1', { startingPrice: '200' })),
  shopWrite('extra private field rejected', 'DENY', 'b1', shop('b1', { contact: '+9779800000000' })),
  // US96: an optional public phone, mobile or landline, saved as +977...
  shopWrite('shop with a mobile phone', 'ALLOW', 'b1', shop('b1', { phone: '+9779812345678' })),
  shopWrite('shop with a landline phone', 'ALLOW', 'b1', shop('b1', { phone: '+97714412345' }), { method: 'update' }),
  shopWrite('phone without +977 rejected', 'DENY', 'b1', shop('b1', { phone: '9812345678' })),
  shopWrite('phone with letters rejected', 'DENY', 'b1', shop('b1', { phone: '+977call me now' })),
  shopWrite('phone as a number rejected', 'DENY', 'b1', shop('b1', { phone: 9779812345678 })),
  shopWrite('too long phone rejected', 'DENY', 'b1', shop('b1', { phone: '+97798123456789' })),
  { name: 'verified customer reads shops', expectation: 'ALLOW', request: { auth: auth('c1'), method: 'list', path: `${D}/shops/b1` }, resource: { data: shop('b1') } },
  { name: 'signed-out user cannot read shops', expectation: 'DENY', request: { method: 'get', path: `${D}/shops/b1` }, resource: { data: shop('b1') } },
  { name: 'owner unpublishes (deletes) own shop', expectation: 'ALLOW', request: { auth: auth('b1'), method: 'delete', path: `${D}/shops/b1` }, resource: { data: shop('b1') } },
  { name: 'other user cannot delete shop', expectation: 'DENY', request: { auth: auth('b2'), method: 'delete', path: `${D}/shops/b1` }, resource: { data: shop('b1') } },
  { name: 'new barber registers as pending', expectation: 'ALLOW', request: { auth: auth('b1', false), method: 'create', path: `${D}/users/b1`, resource: { data: userDoc('b1') } }, functionMocks: mocks('b1', 'barber', 'pending') },
  { name: 'new barber cannot self-approve', expectation: 'DENY', request: { auth: auth('b1', false), method: 'create', path: `${D}/users/b1`, resource: { data: userDoc('b1', { approvalStatus: 'approved' }) } }, functionMocks: mocks('b1', 'barber', 'pending') },
  { name: 'barber saves catalog services', expectation: 'ALLOW', request: { auth: auth('b1'), method: 'update', path: `${D}/users/b1`, resource: { data: userDoc('b1', { approvalStatus: 'approved', services: ['haircut', 'shaving'] }) } }, resource: { data: userDoc('b1', { approvalStatus: 'approved' }) }, functionMocks: mocks('b1', 'barber', 'approved') },
  { name: 'barber cannot save unknown service', expectation: 'DENY', request: { auth: auth('b1'), method: 'update', path: `${D}/users/b1`, resource: { data: userDoc('b1', { approvalStatus: 'approved', services: ['free_cut'] }) } }, resource: { data: userDoc('b1', { approvalStatus: 'approved' }) }, functionMocks: mocks('b1', 'barber', 'approved') },
  { name: 'customer cannot become barber', expectation: 'DENY', request: { auth: auth('c1'), method: 'update', path: `${D}/users/c1`, resource: { data: userDoc('c1', { approvalStatus: 'approved' }) } }, resource: { data: userDoc('c1', { role: 'customer', shopName: '', approvalStatus: 'approved' }) }, functionMocks: mocks('c1', 'customer', 'approved') },
  { name: 'old customer doc without new fields can be re-saved in full', expectation: 'ALLOW', request: { auth: auth('c1'), method: 'update', path: `${D}/users/c1`, resource: { data: userDoc('c1', { role: 'customer', shopName: '', approvalStatus: 'approved' }) } }, resource: { data: { id: 'c1', firstName: 'Test', lastName: 'Barber', name: 'Test Barber', contact: '', email: 'c1@test.com', address: '', profilePhoto: null, appointmentReminders: true, bookingChanges: true } }, functionMocks: mocks('c1', 'customer', 'approved') },
];
(async () => {
  const body = { source: { files: [{ name: 'firestore.rules', content: fs.readFileSync(rulesPath, 'utf8') }] }, testSuite: { testCases: cases.map(({ name, ...c }) => c) } };
  const res = await fetch('https://firebaserules.googleapis.com/v1/projects/kapaltime:test', {
    method: 'POST', headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  const json = await res.json();
  if (!json.testResults) { console.log(JSON.stringify(json, null, 1).slice(0, 3000)); process.exit(1); }
  let fail = 0;
  json.testResults.forEach((r, i) => { const ok = r.state === 'SUCCESS'; if (!ok) fail++;
    console.log(`${ok ? 'PASS' : 'FAIL'}  ${cases[i].expectation.padEnd(5)} ${cases[i].name}${ok ? '' : '  -> ' + JSON.stringify(r.debugMessages || r.errorPosition || r)}`); });
  console.log(`\n${json.testResults.length - fail}/${json.testResults.length} passed`);
})();
