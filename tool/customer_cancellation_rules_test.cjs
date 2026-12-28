// Critical US26 security test. Only uses the local demo emulator.
// Checks Firestore permissions and write rules for customer cancellation.
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocFromServer, updateDoc, deleteDoc, writeBatch, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({projectId:'demo-kapaltime-us26', firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});
  async function deny(promise) {
    let error;
    // The write should be rejected by the Firestore security rules.
    await assertFails(promise.catch(e => { error = e; throw e; }));
    assert.ok(!/maximum of 1000 expressions/i.test(error?.message || ''), error?.message);
  }
  try {
    await env.clearFirestore();
    const local = new Date(Date.now()+20700000);
    const dayMs = Date.UTC(local.getUTCFullYear(),local.getUTCMonth(),local.getUTCDate()+1);
    const date = new Date(dayMs).toISOString().slice(0,10);
    const weekdays = ['mon','tue','wed','thu','fri','sat','sun'];
    const shop = {barberId:'b1',barberName:'Test Barber',shopName:'Test Shop',title:'',specialties:'',acceptingClients:true,address:'Boudha',latitude:27.7,longitude:85.3,services:['haircut','hair_wash'],startingPrice:200};
    const schedule = {barberId:'b1',weeklyHours:Object.fromEntries(weekdays.map(d=>[d,{open:540,close:1080}])),breaks:[],daysOff:[],blockedBlocks:Object.fromEntries(weekdays.map(d=>[d,[]]))};
    // Create the test records without applying the client security rules during setup.
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      for (const uid of ['c1','c2']) await setDoc(doc(db,'users',uid),{name:uid,contact:'',role:'customer',approvalStatus:'approved'});
      await setDoc(doc(db,'users','b1'),{role:'barber',approvalStatus:'approved'});
      await setDoc(doc(db,'shops','b1'),shop);
      await setDoc(doc(db,'schedules','b1'),schedule);
    });
    const user = (uid,verified=true) => env.authenticatedContext(uid,{email_verified:verified,email:`${uid}@example.test`}).firestore();
    const a = user('c1'), b = user('c2');
    const day = db => doc(db,'bookingDays','b1','dates',date);
    const book = (db,id) => doc(db,'bookings',id);
    const idA = 'A'.repeat(20), idB = 'B'.repeat(20), idC = 'C'.repeat(20);
    const payload = (uid,start) => ({customerId:uid,customerName:uid,customerPhone:'',barberId:'b1',barberName:shop.barberName,shopName:shop.shopName,
      serviceIds:['haircut','hair_wash'],service:'Haircut, Hair wash',price:700,durationMinutes:45,date,day:Timestamp.fromMillis(dayMs),
      startMinute:start,startTime:dayMs-20700000+start*60000,endTime:dayMs-20700000+(start+45)*60000,
      reservedUntil:dayMs-20700000+(start+60)*60000,blocks:[start/30,start/30+1],status:'confirmed',notes:'Keep the sides short',createdAt:serverTimestamp()});
    // Create real reservations through the US24 rules, not just test fixtures.
    const reserve = (db,uid,start,id) => runTransaction(db,async tx=>{
      const occupied=(await tx.get(day(db))).data()?.occupied??[];
      const data=payload(uid,start);
      if (data.blocks.some(n=>occupied.includes(n))) throw Error('occupied');
      tx.set(day(db),{occupied:[...occupied,...data.blocks],lastBookingId:id});
      tx.set(book(db,id),data);
    });
    const cancellation = {status:'cancelled',cancelledAt:serverTimestamp()};
    const batchCancel = (db,id,occupied,extra={}) => {
      const batch=writeBatch(db);
      batch.update(book(db,id),{...cancellation,...extra});
      batch.update(day(db),{occupied,lastBookingId:id});
      return batch.commit();
    };
    const cancel = (db,id) => runTransaction(db,async tx=>{
      const record=(await tx.get(book(db,id))).data();
      if (record.status==='cancelled') return;
      const occupied=(await tx.get(day(db))).data().occupied;
      tx.update(day(db),{occupied:occupied.filter(n=>!record.blocks.includes(n)),lastBookingId:id});
      tx.update(book(db,id),cancellation);
    });
    const occupancy = async () => (await getDocFromServer(day(a))).data().occupied.slice().sort((x,y)=>x-y);
    // The permitted operation should pass the Firestore security rules.
    await assertSucceeds(reserve(a,'c1',540,idA));
    await assertSucceeds(reserve(b,'c2',600,idB));
    assert.deepEqual(await occupancy(),[18,19,20,21]);
    console.log('PASS: two US24 reservations created');
    await deny(updateDoc(book(a,idA),cancellation)); // status without slot release
    await deny(updateDoc(day(a),{occupied:[20,21],lastBookingId:idA})); // slot release alone
    await deny(batchCancel(b,idA,[20,21])); // another customer
    await deny(batchCancel(user('b1'),idA,[20,21])); // barber has no cancellation permission in US26
    await deny(batchCancel(user('c1',false),idA,[20,21]));
    await deny(batchCancel(env.unauthenticatedContext().firestore(),idA,[20,21]));
    await deny(batchCancel(a,idA,[])); // removes another appointment too
    await deny(batchCancel(a,idA,[19,20,21])); // partial release
    await deny(batchCancel(a,idA,[20,21,22])); // adds a foreign lock
    await deny(batchCancel(a,idA,[20,20,21])); // duplicate lock
    await deny(batchCancel(a,idA,[20,21],{price:1}));
    await deny(batchCancel(a,idA,[20,21],{cancelledAt:Timestamp.fromMillis(0)}));
    await deny(deleteDoc(book(a,idA)));
    await deny(deleteDoc(day(a)));
    assert.deepEqual(await occupancy(),[18,19,20,21]);
    console.log('PASS: partial, unauthorized, tampered and destructive cancellations denied');
    const before=(await getDocFromServer(book(a,idA))).data();
    await assertSucceeds(cancel(a,idA));
    const after=(await getDocFromServer(book(a,idA))).data();
    assert.equal(after.status,'cancelled');
    assert.ok(after.cancelledAt instanceof Timestamp);
    const {status,cancelledAt,...rest}=after;
    const {status:oldStatus,...oldRest}=before;
    assert.deepEqual(rest,oldRest);
    assert.deepEqual(await occupancy(),[20,21]);
    assert.equal((await getDocFromServer(book(b,idB))).data().status,'confirmed');
    console.log('PASS: cancellation preserves history and releases only its two blocks');
    await assertSucceeds(reserve(b,'c2',540,idC));
    await assertSucceeds(cancel(a,idA)); // idempotent client retry
    await deny(batchCancel(a,idA,[20,21])); // malicious replay must not free rebooked slots
    assert.deepEqual(await occupancy(),[18,19,20,21]);
    console.log('PASS: released time can be rebooked; cancelled ID cannot release it again');
    // State-specific checks on the emulator only. Retain the real lock to
    // ensure denial comes from status/start restrictions, not a missing lock.
    for (const state of ['completed','noShow']) {
      await env.withSecurityRulesDisabled(ctx=>updateDoc(book(ctx.firestore(),idB),{status:state}));
      await deny(batchCancel(b,idB,[18,19]));
    }
    await env.withSecurityRulesDisabled(ctx=>updateDoc(book(ctx.firestore(),idB),{status:'confirmed',startTime:Date.now()-60000}));
    await deny(batchCancel(b,idB,[18,19]));
    assert.deepEqual(await occupancy(),[18,19,20,21]);
    console.log('PASS: completed, no-show and already-started appointments cannot be cancelled');
    console.log('ALL US26 CANCELLATION TESTS PASSED');
  // Clean up the test environment after the rule checks.
  } finally { await env.cleanup(); }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
