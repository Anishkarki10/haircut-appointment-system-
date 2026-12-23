// US37: a salon cancels a customer's booking with a reason.
// Only uses the local demo emulator (see firebase.local.json).
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocFromServer, updateDoc, writeBatch, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({projectId:'demo-kapaltime-us37', firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});
  async function deny(promise) {
    let error;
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
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db,'users','c1'),{name:'c1',contact:'',role:'customer'});
      await setDoc(doc(db,'users','b1'),{role:'barber',approvalStatus:'approved'});
      await setDoc(doc(db,'users','b2'),{role:'barber',approvalStatus:'approved'});
      await setDoc(doc(db,'shops','b1'),shop);
      await setDoc(doc(db,'schedules','b1'),schedule);
    });
    const user = (uid,verified=true) => env.authenticatedContext(uid,{email_verified:verified,email:`${uid}@example.test`}).firestore();
    const c1 = user('c1'), salon = user('b1');
    const day = db => doc(db,'bookingDays','b1','dates',date);
    const book = (db,id) => doc(db,'bookings',id);
    const idA = 'A'.repeat(20), idB = 'B'.repeat(20);
    const payload = start => ({customerId:'c1',customerName:'c1',customerPhone:'',barberId:'b1',barberName:shop.barberName,shopName:shop.shopName,
      serviceIds:['haircut','hair_wash'],service:'Haircut, Hair wash',price:700,durationMinutes:45,date,day:Timestamp.fromMillis(dayMs),
      startMinute:start,startTime:dayMs-20700000+start*60000,endTime:dayMs-20700000+(start+45)*60000,
      reservedUntil:dayMs-20700000+(start+60)*60000,blocks:[start/30,start/30+1],status:'confirmed',notes:'',createdAt:serverTimestamp()});
    // A real customer booking, made through the booking rules.
    const reserve = (start,id) => runTransaction(c1,async tx=>{
      const occupied=(await tx.get(day(c1))).data()?.occupied??[];
      tx.set(day(c1),{occupied:[...occupied,...payload(start).blocks],lastBookingId:id});
      tx.set(book(c1,id),payload(start));
    });
    const salonCancel = {status:'cancelled',cancelledAt:serverTimestamp(),cancelledBy:'salon',cancelReason:'Barber is ill today'};
    const batchCancel = (db,id,occupied,fields=salonCancel) => {
      const batch=writeBatch(db);
      batch.update(book(db,id),fields);
      batch.update(day(db),{occupied,lastBookingId:id});
      return batch.commit();
    };
    const occupancy = async () => (await getDocFromServer(day(c1))).data().occupied.slice().sort((x,y)=>x-y);

    await assertSucceeds(reserve(540,idA));
    await assertSucceeds(reserve(600,idB));
    assert.deepEqual(await occupancy(),[18,19,20,21]);
    console.log('PASS: two customer bookings created');

    const {cancelReason,...noReason} = salonCancel;
    await deny(batchCancel(salon,idA,[20,21],noReason)); // a salon must give a reason
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,cancelReason:'  '}));
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,cancelReason:'no'}));
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,cancelReason:'x'.repeat(201)}));
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,cancelReason:5}));
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,cancelledBy:'customer'}));
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,price:1}));
    await deny(batchCancel(salon,idA,[20,21],{...salonCancel,cancelledAt:Timestamp.fromMillis(0)}));
    await deny(batchCancel(salon,idA,[19,20,21])); // must free exactly its own time
    await deny(batchCancel(salon,idA,[]));         // must not free another booking's time
    await deny(updateDoc(book(salon,idA),salonCancel)); // without freeing the time
    await deny(batchCancel(user('b2'),idA,[20,21])); // another salon
    await deny(batchCancel(user('b1',false),idA,[20,21])); // email not verified
    await deny(batchCancel(c1,idA,[20,21])); // the customer can't pretend to be the salon
    assert.deepEqual(await occupancy(),[18,19,20,21]);
    console.log('PASS: missing, bad or tampered salon cancellations denied');

    // A salon waiting for approval again can't cancel.
    await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'users','b1'),{approvalStatus:'pending'}));
    await deny(batchCancel(salon,idA,[20,21]));
    await env.withSecurityRulesDisabled(ctx=>updateDoc(doc(ctx.firestore(),'users','b1'),{approvalStatus:'approved'}));
    console.log('PASS: an unapproved salon cannot cancel');

    const before=(await getDocFromServer(book(salon,idA))).data();
    await assertSucceeds(batchCancel(salon,idA,[20,21]));
    const after=(await getDocFromServer(book(c1,idA))).data();
    assert.equal(after.status,'cancelled');
    assert.equal(after.cancelledBy,'salon');
    assert.equal(after.cancelReason,'Barber is ill today');
    assert.ok(after.cancelledAt instanceof Timestamp);
    const {status,cancelledAt,cancelledBy,cancelReason:r,...rest}=after;
    const {status:s0,...oldRest}=before;
    assert.deepEqual(rest,oldRest);
    assert.deepEqual(await occupancy(),[20,21]);
    console.log('PASS: salon cancels with a reason; the customer can read it; only its time is freed');

    await deny(batchCancel(salon,idA,[20,21])); // cannot cancel twice / free time again
    await env.withSecurityRulesDisabled(ctx=>updateDoc(book(ctx.firestore(),idB),{startTime:Date.now()-60000}));
    await deny(batchCancel(salon,idB,[18,19])); // already started: use No-show instead
    for (const state of ['completed','noShow']) {
      await env.withSecurityRulesDisabled(ctx=>updateDoc(book(ctx.firestore(),idB),{status:state,startTime:dayMs}));
      await deny(batchCancel(salon,idB,[18,19]));
    }
    assert.deepEqual(await occupancy(),[20,21]);
    console.log('PASS: cancelled, started, completed and no-show bookings cannot be cancelled by the salon');
    console.log('ALL US37 SALON CANCELLATION TESTS PASSED');
  } finally { await env.cleanup(); }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
