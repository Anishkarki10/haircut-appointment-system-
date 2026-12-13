// Critical US27 security test. Only uses the local demo emulator.
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocFromServer, updateDoc, deleteDoc, writeBatch, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({projectId:'demo-kapaltime-us27', firestore:{rules:fs.readFileSync('firestore.rules','utf8')}});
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
    const idDay2 = new Date(dayMs+86400000).toISOString().slice(0,10);
    const otherDay = db=>doc(db,'bookingDays','b1','dates',idDay2);
    const changes = (start, next=false, haircutOnly=false) => {
      const ms=dayMs+(next?86400000:0);
      const duration=haircutOnly?30:45;
      return {date:next?idDay2:date,day:Timestamp.fromMillis(ms),startMinute:start,
        startTime:ms-20700000+start*60000,endTime:ms-20700000+(start+duration)*60000,
        reservedUntil:ms-20700000+(start+(haircutOnly?30:60))*60000,
        blocks:haircutOnly?[start/30]:[start/30,start/30+1],durationMinutes:duration,
        ...(haircutOnly?{serviceIds:['haircut'],service:'Haircut',price:500}:{}),updatedAt:serverTimestamp()};
    };
    const move = (db, change, oldBlocks, newBlocks=null) => {
      const batch=writeBatch(db);
      batch.update(book(db,idA),change);
      batch.update(day(db),{occupied:oldBlocks,lastBookingId:idA});
      if(newBlocks!==null) batch.set(otherDay(db),{occupied:newBlocks,lastBookingId:idA});
      return batch.commit();
    };
    const occupancy=async ref=>(await getDocFromServer(ref)).data().occupied.slice().sort((x,y)=>x-y);
    await assertSucceeds(reserve(a,'c1',540,idA));
    await assertSucceeds(reserve(b,'c2',600,idB));
    await assertSucceeds(updateDoc(book(a,idA),{notes:'New notes'}));
    await deny(updateDoc(book(b,idA),{notes:'Not mine'}));
    await deny(updateDoc(book(a,idA),{notes:'x'.repeat(501)}));
    await deny(updateDoc(book(a,idA),{notes:'ok',price:1}));
    console.log('PASS: owner-only notes update');
    await deny(updateDoc(book(a,idA),changes(660)));
    await deny(move(a,changes(600),[20,21]));
    await deny(move(b,changes(660),[20,21,22,23]));
    await deny(move(a,changes(660,false,true),[20,21,22]));
    await assertSucceeds(move(a,changes(660),[20,21,22,23]));
    assert.deepEqual(await occupancy(day(a)),[20,21,22,23]);
    console.log('PASS: same-day move, conflicting slots and confirmed service edits protected');
    await deny(move(a,changes(540,true),[20,21]));
    await assertSucceeds(move(a,changes(540,true),[20,21],[18,19]));
    assert.deepEqual(await occupancy(day(a)),[20,21]);
    assert.deepEqual(await occupancy(otherDay(a)),[18,19]);
    assert.equal((await getDocFromServer(book(a,idA))).data().notes,'New notes');
    console.log('PASS: cross-day move preserves booking ID and releases old locks');
    // Seed a pending state only inside the isolated emulator, since US24 auto-confirms.
    await env.withSecurityRulesDisabled(ctx=>updateDoc(book(ctx.firestore(),idA),{status:'pending'}));
    const pending=writeBatch(a);
    pending.update(book(a,idA),changes(540,true,true));
    pending.update(otherDay(a),{occupied:[18],lastBookingId:idA});
    await assertSucceeds(pending.commit());
    assert.deepEqual(await occupancy(otherDay(a)),[18]);
    assert.equal((await getDocFromServer(book(a,idA))).data().status,'pending');
    console.log('PASS: pending service change releases extra lock');
    console.log('ALL US27 RESCHEDULING TESTS PASSED');
  } finally { await env.cleanup(); }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
