// US #85: an admin resolves a booking conflict by cancelling one booking
// with a reason. In an overlap the bookings share blocks, so the admin frees
// only the blocks nobody else still holds.
// Only uses the local demo emulator (see firebase.local.json).
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocFromServer, updateDoc, writeBatch, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({projectId:'demo-kapaltime-us85', firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});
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
    const admin = env.authenticatedContext('a1',{email_verified:true,email:'a1@example.test',admin:true}).firestore();
    const day = db => doc(db,'bookingDays','b1','dates',date);
    const book = (db,id) => doc(db,'bookings',id);
    const idA = 'A'.repeat(20), idB = 'B'.repeat(20), idC = 'C'.repeat(20);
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
    const adminCancel = {status:'cancelled',cancelledAt:serverTimestamp(),cancelledBy:'admin',cancelReason:'Two bookings at the same time'};
    const batchCancel = (db,id,occupied,fields=adminCancel) => {
      const batch=writeBatch(db);
      batch.update(book(db,id),fields);
      batch.update(day(db),{occupied,lastBookingId:id});
      return batch.commit();
    };
    const occupancy = async () => (await getDocFromServer(day(c1))).data().occupied.slice().sort((x,y)=>x-y);

    await assertSucceeds(reserve(540,idA));
    await assertSucceeds(reserve(600,idB));
    assert.deepEqual(await occupancy(),[18,19,20,21]);

    // ---- Who may cancel as admin ----
    await deny(batchCancel(c1,idA,[20,21]));
    await deny(batchCancel(salon,idA,[20,21]));
    await deny(batchCancel(user('x9'),idA,[20,21]));
    console.log('PASS: only admins can cancel as the admin');

    // ---- What the admin must send ----
    await deny(batchCancel(admin,idA,[20,21],{...adminCancel,cancelReason:'no'}));
    await deny(batchCancel(admin,idA,[20,21],{...adminCancel,cancelReason:'x'.repeat(201)}));
    await deny(batchCancel(admin,idA,[20,21],{...adminCancel,cancelledBy:'salon'}));
    await deny(batchCancel(admin,idA,[20,21],{...adminCancel,price:1}));
    await deny(batchCancel(admin,idA,[20,21],{status:'cancelled',cancelledAt:serverTimestamp()}));
    console.log('PASS: an admin cancellation needs cancelledBy admin and a 3-200 character reason');

    // ---- Which blocks may be freed ----
    await deny(batchCancel(admin,idA,[18,19,20,21,22])); // adds a lock
    await deny(batchCancel(admin,idA,[19]));            // frees another booking's blocks
    await assertSucceeds(batchCancel(admin,idA,[20,21]));
    assert.deepEqual(await occupancy(),[20,21]);
    const cancelled=(await getDocFromServer(book(c1,idA))).data();
    assert.equal(cancelled.cancelledBy,'admin');
    assert.equal(cancelled.cancelReason,'Two bookings at the same time');
    console.log('PASS: the admin cancels a booking and frees its blocks');

    await deny(batchCancel(admin,idA,[]));
    console.log('PASS: a cancelled booking can\'t be cancelled again');

    // ---- An overlap: two bookings sharing blocks 20-21 ----
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(book(db,idC),{...payload(600),customerId:'c1'});
    });
    assert.deepEqual(await occupancy(),[20,21]);
    // The rules only stop the admin freeing blocks the booking never held;
    // the app keeps the ones booking B still holds.
    await assertSucceeds(batchCancel(admin,idC,[20,21]));
    assert.deepEqual(await occupancy(),[20,21]);
    assert.equal((await getDocFromServer(book(c1,idB))).data().status,'confirmed');
    console.log('PASS: resolving an overlap keeps the remaining booking\'s blocks');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
