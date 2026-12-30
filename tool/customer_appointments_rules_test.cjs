// This tests US25 reads only, in a separate local demo project.
// Checks Firestore permissions and write rules for customer appointments.
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { collection, doc, setDoc, getDocFromServer, getDocsFromServer, query, where } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-us25',
    firestore: { rules: fs.readFileSync('firestore.rules', 'utf8') } });
  try {
    await env.clearFirestore();
    // Create the test records without applying the client security rules during setup.
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      for (const uid of ['c1','c2']) {
        await setDoc(doc(db,'users',uid), {role:'customer',approvalStatus:'approved'});
      }
      for (const [id,owner,status] of [['a','c1','confirmed'],['b','c1','completed'],['c','c2','confirmed']]) {
        await setDoc(doc(db,'bookings',id), {customerId:owner,barberId:'b1',status});
      }
    });
    const customer = uid => env.authenticatedContext(uid,{email_verified:true,email:`${uid}@example.test`}).firestore();
    const a = customer('c1'), b = customer('c2');
    const mine = (db,uid) => query(collection(db,'bookings'),where('customerId','==',uid));
    const result = await assertSucceeds(getDocsFromServer(mine(a,'c1')));
    assert.deepEqual(result.docs.map(d=>d.id).sort(), ['a','b']);
    const other = await assertSucceeds(getDocsFromServer(mine(b,'c2')));
    assert.deepEqual(other.docs.map(d=>d.id), ['c']);
    console.log('PASS: each customer lists only their own appointments');
    // The write should be rejected by the Firestore security rules.
    await assertFails(getDocsFromServer(mine(a,'c2')));
    await assertFails(getDocsFromServer(collection(a,'bookings')));
    await assertFails(getDocFromServer(doc(a,'bookings','c')));
    console.log('PASS: other-customer queries and unfiltered queries rejected');
    await assertFails(getDocsFromServer(mine(env.unauthenticatedContext().firestore(),'c1')));
    await assertFails(getDocsFromServer(mine(env.authenticatedContext('c1',{email_verified:false}).firestore(),'c1')));
    console.log('PASS: anonymous and unverified reads rejected');
    console.log('ALL US25 APPOINTMENT READ TESTS PASSED');
  // Clean up the test environment after the rule checks.
  } finally { await env.cleanup(); }
}
main().catch(error=>{console.error(error);process.exitCode=1;});
