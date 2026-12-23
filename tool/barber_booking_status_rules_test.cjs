// Local Firestore emulator only. Never run against the live project.
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, getDocFromServer, writeBatch, collection, query, where, getDocs } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-status',
    firestore: { rules: fs.readFileSync('firestore.rules', 'utf8') } });
  const booking = (db, id) => doc(db, 'bookings', id);
  const day = db => doc(db, 'bookingDays', 'b1', 'dates', '2026-01-01_1');
  const user = (uid, verified = true) => env.authenticatedContext(uid,
    { email_verified: verified }).firestore();
  try {
    await env.clearFirestore();
    const startTime = Date.now() - 3600000;
    const fixture = { customerId: 'c1', barberId: 'b1', status: 'confirmed',
      date: '2026-01-01', chair: 1, blocks: [20, 21], price: 700, startTime,
      startMinute: 600, notes: '' };
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      for (const uid of ['b1','b2']) {
        await setDoc(doc(db, 'users', uid), { role: 'barber', approvalStatus: 'approved' });
      }
      await setDoc(doc(db, 'users', 'c1'), { role: 'customer', approvalStatus: 'approved' });
      await setDoc(doc(db, 'users', 'b3'), { role: 'barber', approvalStatus: 'pending' });
      for (const id of ['complete','absent','guard']) await setDoc(booking(db, id), fixture);
      await setDoc(booking(db, 'future'), { ...fixture, startTime: Date.now() + 3600000 });
      await setDoc(booking(db, 'pending'), { ...fixture, status: 'pending' });
      await setDoc(booking(db, 'cancelled'), { ...fixture, status: 'cancelled' });
      await setDoc(booking(db, 'unapproved'), { ...fixture, barberId: 'b3' });
      await setDoc(booking(db, 'notbarber'), { ...fixture, barberId: 'c1' });
      await setDoc(day(db), { occupied: [20, 21], lastBookingId: 'complete' });
    });
    const b = user('b1'), c = user('c1');
    const change = (db, id, status) => updateDoc(booking(db, id), { status });
    await assertFails(change(c, 'guard', 'completed'));
    await assertFails(change(user('b2'), 'guard', 'noShow'));
    await assertFails(change(user('b1', false), 'guard', 'completed'));
    await assertFails(change(env.unauthenticatedContext().firestore(), 'guard', 'completed'));
    await assertFails(change(user('b3'), 'unapproved', 'completed'));
    await assertFails(change(c, 'notbarber', 'completed'));
    await assertFails(change(b, 'future', 'completed'));
    await assertFails(change(b, 'future', 'noShow'));
    await assertFails(change(b, 'pending', 'completed'));
    await assertFails(change(b, 'cancelled', 'noShow'));
    await assertFails(change(b, 'guard', 'cancelled'));
    await assertFails(change(b, 'guard', 'pending'));
    for (const extra of [{ price: 1 }, { chair: 0 }, { blocks: [] },
      { customerId: 'other' }, { notes: 'changed' }, { startMinute: 1 }]) {
      await assertFails(updateDoc(booking(b, 'guard'), { status: 'completed', ...extra }));
    }
    const batch = writeBatch(b);
    batch.update(booking(b, 'guard'), { status: 'completed' });
    batch.update(day(b), { occupied: [], lastBookingId: 'guard' });
    await assertFails(batch.commit());
    await assertSucceeds(change(b, 'complete', 'completed'));
    await assertSucceeds(change(b, 'absent', 'noShow'));
    assert.equal((await getDocFromServer(booking(c, 'complete'))).data().status, 'completed');
    assert.equal((await getDocFromServer(booking(c, 'absent'))).data().status, 'noShow');
    await assertFails(change(b, 'complete', 'confirmed'));
    await assertFails(change(b, 'complete', 'noShow'));
    await assertFails(change(b, 'absent', 'completed'));
    await env.withSecurityRulesDisabled(async ctx => {
      assert.deepEqual((await getDocFromServer(day(ctx.firestore()))).data().occupied, [20,21]);
    });
    // A salon can list one customer's visits with it, but not another salon's.
    const visits = (db, barberId) => getDocs(query(collection(db, 'bookings'),
      where('barberId', '==', barberId), where('customerId', '==', 'c1')));
    assert.ok((await assertSucceeds(visits(b, 'b1'))).size >= 3);
    await assertFails(visits(b, 'b3'));
    await assertFails(getDocs(query(collection(b, 'bookings'), where('customerId', '==', 'c1'))));
    console.log('ALL BARBER STATUS PERSISTENCE RULES TESTS PASSED');
  } finally { await env.cleanup(); }
}
main().catch(error => { console.error(error); process.exitCode = 1; });