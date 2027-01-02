// US83: a salon's sign up date is the server's time and can't be moved earlier.
// Runs only against the local Firestore emulator.
//
// firebase emulators:exec --only firestore --project demo-kapaltime-applied \
//   --config firebase.local.json "node tool/salon_applied_at_rules_test.cjs"
const fs = require('node:fs');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, deleteField, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-applied', firestore: { rules } });
  try {
    // Same keys as UserModel.toMap().
    const profile = (id, extra = {}) => ({ id, firstName: 'Test', lastName: 'Barber', name: 'Test Barber',
      contact: '', email: `${id}@example.test`, address: '', profilePhoto: null, appointmentReminders: true,
      bookingChanges: true, role: 'barber', shopName: 'Test Salon', title: '', about: '', specialties: '',
      acceptingClients: true, services: [], prices: {}, ownServices: { names: {}, minutes: {}, prices: {} },
      approvalStatus: 'pending', ...extra });
    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const admin = env.authenticatedContext('a1', { email_verified: true, email: 'a1@example.test', admin: true }).firestore();
    const old = Timestamp.fromMillis(1700000000000);
    const ref = (db, id) => doc(db, 'users', id);

    await assertSucceeds(setDoc(ref(user('b1'), 'b1'), profile('b1', { appliedAt: serverTimestamp() })));
    await assertSucceeds(setDoc(ref(user('b2'), 'b2'), profile('b2')));
    console.log('PASS: salons sign up with the server time, or without it from an older app');

    await assertFails(setDoc(ref(user('b3'), 'b3'), profile('b3', { appliedAt: old })));
    await assertFails(setDoc(ref(user('c1'), 'c1'), profile('c1',
      { role: 'customer', shopName: '', approvalStatus: 'approved', appliedAt: serverTimestamp() })));
    console.log('PASS: no made-up dates, and customers have none');

    await assertSucceeds(updateDoc(ref(user('b1'), 'b1'), { title: 'Barber' }));
    await assertFails(updateDoc(ref(user('b1'), 'b1'), { appliedAt: old }));
    await assertFails(updateDoc(ref(user('b1'), 'b1'), { appliedAt: deleteField() }));
    await assertSucceeds(setDoc(ref(user('b1'), 'b1'), profile('b1', { appliedAt: serverTimestamp() })));
    console.log('PASS: a salon can edit its profile or retry, but not jump the queue');

    await assertSucceeds(updateDoc(ref(admin, 'b1'), { approvalStatus: 'approved' }));
    await assertFails(updateDoc(ref(admin, 'b2'), { approvalStatus: 'approved', appliedAt: serverTimestamp() }));
    console.log('PASS: approving leaves the date alone');
  } finally {
    await env.cleanup();
  }
}

main().catch(e => { console.error(e); process.exitCode = 1; });
