// US33: a salon may add up to 5 more shop photos ('1' to '5') under its
// listing. Customers can view them; nobody else can change them.
// Runs only against the local Firestore emulator (see firebase.local.json).
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, collection, deleteDoc, serverTimestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-photos', firestore: { rules: fs.readFileSync('firestore.rules', 'utf8') } });
  async function deny(promise) {
    let error;
    await assertFails(promise.catch(e => { error = e; throw e; }));
    assert.ok(!/maximum of 1000 expressions/i.test(error?.message || ''), error?.message);
  }
  try {
    await env.clearFirestore();
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'b1'), { role: 'barber', approvalStatus: 'approved' });
      await setDoc(doc(db, 'users', 'b2'), { role: 'barber', approvalStatus: 'approved' });
      await setDoc(doc(db, 'users', 'p1'), { role: 'barber', approvalStatus: 'pending' });
      await setDoc(doc(db, 'users', 'c1'), { role: 'customer' });
      await setDoc(doc(db, 'shops', 'b1'), { shopName: 'Salon One' });
      await setDoc(doc(db, 'shops', 'p1'), { shopName: 'Pending Salon' });
    });
    const user = (uid, verified = true) =>
      env.authenticatedContext(uid, { email_verified: verified, email: `${uid}@example.test` }).firestore();
    const b1 = user('b1'), b2 = user('b2'), c1 = user('c1');
    const photo = 'x'.repeat(1000);
    const save = (db, shop, id, data = { photo, updatedAt: serverTimestamp() }) =>
      setDoc(doc(db, 'shops', shop, 'photos', id), data);

    for (const id of ['1', '2', '3', '4', '5']) await assertSucceeds(save(b1, 'b1', id));
    await assertSucceeds(save(b1, 'b1', '3', { photo: 'y'.repeat(218456), updatedAt: serverTimestamp() }));
    console.log('PASS: a salon saves up to 5 more photos, up to the cover photo size');

    await deny(save(b1, 'b1', '6'));                                   // only 5
    await deny(save(b1, 'b1', 'cover'));
    await deny(save(b1, 'b1', '1', { photo: 'y'.repeat(218457), updatedAt: serverTimestamp() }));
    await deny(save(b1, 'b1', '1', { photo: '', updatedAt: serverTimestamp() }));
    await deny(save(b1, 'b1', '1', { photo: 5, updatedAt: serverTimestamp() }));
    await deny(save(b1, 'b1', '1', { photo }));                        // no time
    await deny(save(b1, 'b1', '1', { photo, updatedAt: serverTimestamp(), caption: 'hi' }));
    console.log('PASS: a 6th photo, too-large, empty, non-text or extra fields are refused');

    await deny(save(b2, 'b1', '1'));                                   // another salon
    await deny(save(c1, 'b1', '1'));                                   // a customer
    await deny(save(user('b1', false), 'b1', '1'));                    // email not verified
    await deny(save(user('p1'), 'p1', '1'));                           // not approved yet
    await deny(save(b2, 'b2', '1'));                                   // no listing yet
    await deny(deleteDoc(doc(c1, 'shops', 'b1', 'photos', '1')));
    console.log('PASS: only the approved, verified owner of a listed salon can add photos');

    await assertSucceeds(getDoc(doc(c1, 'shops', 'b1', 'photos', '2')));
    await assertSucceeds(getDocs(collection(c1, 'shops', 'b1', 'photos')));
    await deny(getDocs(collection(user('c1', false), 'shops', 'b1', 'photos')));
    await assertSucceeds(deleteDoc(doc(b1, 'shops', 'b1', 'photos', '1')));
    console.log('PASS: signed-in customers can view the photos; the salon can delete them');
    console.log('ALL SHOP PHOTO TESTS PASSED');
  } finally { await env.cleanup(); }
}
main().catch(e => { console.error(e); process.exitCode = 1; });
