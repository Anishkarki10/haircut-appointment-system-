// US #43: an admin rejects a salon with a reason the owner can read.
// Runs only against the local Firestore emulator.
//
// firebase emulators:exec --only firestore --project demo-kapaltime-reviews \
//   --config firebase.local.json "node tool/admin_rejection_reason_rules_test.cjs"
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, deleteField } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-reviews', firestore: { rules } });
  async function deny(promise) {
    let error;
    await assertFails(promise.catch(e => { error = e; throw e; }));
    assert.ok(!/maximum of 1000 expressions/i.test(error?.message || ''), error?.message);
  }
  try {
    // Same keys as UserModel.toMap().
    const barber = id => ({ id, firstName: 'Test', lastName: 'Barber', name: 'Test Barber', contact: '',
      email: `${id}@example.test`, address: '', profilePhoto: null, appointmentReminders: true,
      bookingChanges: true, role: 'barber', shopName: 'Test Salon', title: '', about: '', specialties: '',
      acceptingClients: true, services: [], prices: {}, ownServices: { names: {}, minutes: {}, prices: {} },
      approvalStatus: 'pending' });
    const reset = async () => {
      await env.clearFirestore();
      await env.withSecurityRulesDisabled(async ctx => {
        await setDoc(doc(ctx.firestore(), 'users', 'b1'), barber('b1'));
      });
    };
    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const admin = env.authenticatedContext('a1', { email_verified: true, email: 'a1@example.test', admin: true }).firestore();
    const b1 = user('b1');
    const reasonOf = n => 'x'.repeat(n);

    // ---- Admin decisions ----
    await reset();
    await assertSucceeds(updateDoc(doc(admin, 'users', 'b1'),
      { approvalStatus: 'rejected', rejectionReason: 'Salon address is missing.' }));
    console.log('PASS: admin rejects a salon with a reason');

    await reset();
    await assertSucceeds(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: reasonOf(300) }));
    await reset();
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected' }));
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: '' }));
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: reasonOf(301) }));
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: 42 }));
    console.log('PASS: a rejection needs a 1-300 character reason');

    await assertSucceeds(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'approved' }));
    await reset();
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'approved', rejectionReason: 'Looks fine' }));
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: 'No', shopName: 'Other' }));
    console.log('PASS: approvals carry no reason, and admins change nothing else');

    // An approval after a rejection clears the old reason.
    await assertSucceeds(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: 'No photo' }));
    await deny(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'approved' }));
    await assertSucceeds(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'approved', rejectionReason: deleteField() }));
    console.log('PASS: approving a rejected salon removes the reason');

    // ---- Salon owner ----
    await reset();
    await deny(updateDoc(doc(b1, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: 'Self' }));
    await assertSucceeds(updateDoc(doc(admin, 'users', 'b1'), { approvalStatus: 'rejected', rejectionReason: 'No photo' }));
    await deny(updateDoc(doc(b1, 'users', 'b1'), { rejectionReason: 'Changed my mind' }));
    await deny(updateDoc(doc(b1, 'users', 'b1'), { rejectionReason: deleteField() }));
    await assertSucceeds(updateDoc(doc(b1, 'users', 'b1'), { about: 'Updated' }));
    console.log('PASS: owners can read but not write their rejection reason');

    await env.clearFirestore();
    const fresh = user('b2');
    await deny(setDoc(doc(fresh, 'users', 'b2'), { ...barber('b2'), rejectionReason: 'x' }));
    await assertSucceeds(setDoc(doc(fresh, 'users', 'b2'), barber('b2')));
    console.log('PASS: new sign ups start without a rejection reason');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
