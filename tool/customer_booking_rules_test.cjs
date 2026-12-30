// Run only with a local Firestore emulator, using a demo project.
// This test does not access or mutate the live KapalTime database.
// Checks Firestore permissions and write rules for customer booking.
const fs = require('node:fs');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocFromServer, writeBatch, runTransaction, serverTimestamp, Timestamp, deleteField } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  console.log('Rules loaded from:', require('node:path').resolve('firestore.rules'));
  console.log('Rules SHA256:', crypto.createHash('sha256').update(rules).digest('hex'));
  if (!rules.includes('match /bookingDays/{barberId}/dates/{dateId}') ||
      !rules.includes('match /bookings/{bookingId}') || !rules.includes('validNewBooking')) {
    throw Error('The root firestore.rules does not contain the complete US24 rules.');
  }
  const env = await initializeTestEnvironment({projectId: 'demo-kapaltime-us24',
    firestore: {rules}});
  async function deny(promise) {
    let error;
    // The write should be rejected by the Firestore security rules.
    await assertFails(promise.catch(e => { error = e; throw e; }));
    assert.ok(!/maximum of 1000 expressions/i.test(error?.message || ''),
      'Denial exceeded rule expression budget: ' + error?.message);
    return error;
  }
  try {
    await env.clearFirestore();
    const nowNepal = new Date(Date.now() + 20700000);
    const dayMs = Date.UTC(nowNepal.getUTCFullYear(), nowNepal.getUTCMonth(), nowNepal.getUTCDate() + 1);
    const date = new Date(dayMs).toISOString().slice(0, 10);
    const weekday = ['sun','mon','tue','wed','thu','fri','sat'][new Date(dayMs).getUTCDay()];
    // Mirrors BarberScheduleModel.blockedBlocksByDay(). The server trusts
    // only the approved barber's published blockedBlocks, not display metadata.
    const weekdays=['mon','tue','wed','thu','fri','sat','sun'];
    function blockedWeek(breaks) {
      const map=Object.fromEntries(weekdays.map(d=>[d,new Set()]));
      for (const entry of breaks) {
        for (let n=Math.floor(entry.start/30); n*30<entry.end; n++) map[entry.day].add(n);
      }
      return Object.fromEntries(weekdays.map(d=>[d,[...map[d]].sort((a,b)=>a-b)]));
    }
    const initialBreaks=[{day:weekday,start:720,end:750}];
    const initialSchedule={barberId:'b1',weeklyHours:Object.fromEntries(
      weekdays.map(d=>[d,{open:540,close:1080}])),
      breaks:initialBreaks,daysOff:[],blockedBlocks:blockedWeek(initialBreaks),
      // Salon capacity fields, required by the schedules rules.
      teamSize:1,dayBarbers:{},staffChanges:{}};
    const shop = {barberId:'b1', barberName:'Test Barber', shopName:'Test Shop', title:'', specialties:'',
      acceptingClients:true, address:'Boudha', latitude:27.7, longitude:85.3, services:['haircut','hair_wash'], startingPrice:200};
    // Create the test records without applying the client security rules during setup.
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      for (const uid of ['c1','c2','c3']) await setDoc(doc(db,'users',uid), {name:uid,contact:'',role:'customer',approvalStatus:'approved'});
      await setDoc(doc(db,'users','b1'),{role:'barber',approvalStatus:'approved'});
      await setDoc(doc(db,'shops','b1'),shop);

    });
    const customer = uid => env.authenticatedContext(uid,{email_verified:true,email:`${uid}@example.test`}).firestore();
    const barberDb=customer('b1');
    const scheduleRef=db=>doc(db,'schedules','b1');
    // The permitted operation should pass the Firestore security rules.
    await assertSucceeds(setDoc(scheduleRef(barberDb),initialSchedule));
    console.log('PASS: approved barber can publish blocked slot map');
    await deny(setDoc(scheduleRef(customer('c1')),initialSchedule));
    // Out-of-range numbers like 48 can't match any booking, so only the list shape is checked.
    await deny(setDoc(scheduleRef(barberDb),{blockedBlocks:{[weekday]:'24'}},{merge:true}));
    await deny(setDoc(scheduleRef(barberDb),{blockedBlocks:{[weekday]:Array.from({length:49},(_,i)=>i)}},{merge:true}));
    await deny(setDoc(scheduleRef(barberDb),{blockedBlocks:{[weekday]:[24,24]}},{merge:true}));
    console.log('PASS: invalid block indices, duplicates and customer schedule writes rejected');
    const day = db => doc(db,'bookingDays','b1','dates',date);
    const payload = (uid,start,extra={}) => ({customerId:uid,customerName:uid,customerPhone:'',
      barberId:'b1',barberName:shop.barberName,shopName:shop.shopName,serviceIds:['haircut','hair_wash'],
      service:'Haircut, Hair wash',price:700,durationMinutes:45,date,day:Timestamp.fromMillis(dayMs),
      startMinute:start,startTime:dayMs-20700000+start*60000,endTime:dayMs-20700000+(start+45)*60000,
      reservedUntil:dayMs-20700000+(start+60)*60000,blocks:[start/30,start/30+1],status:'confirmed',notes:'',createdAt:serverTimestamp(),...extra});
    const reserve = (db,uid,start,id,extra={}) => runTransaction(db,async tx=>{
      let snapshot;
      try {
        snapshot = await tx.get(day(db));
      } catch (error) {
        console.error(`Transaction READ failed for ${uid}, ${day(db).path}:`, error.message);
        throw error;
      }
      const current=snapshot.data()?.occupied??[];
      const b=payload(uid,start,extra);
      if(b.blocks.some(n=>current.includes(n))) throw Error('occupied');
      tx.set(day(db),{occupied:[...current,...b.blocks],lastBookingId:id});
      tx.set(doc(db,'bookings',id),b);
    });
    const a=customer('c1'), b=customer('c2'), c=customer('c3');
    // Isolate read permissions before attempting concurrent writes.
    async function probe(label, ref, expectedExists) {
      try {
        const snapshot = await getDocFromServer(ref);
        assert.equal(snapshot.exists(), expectedExists);
        console.log(`PASS: ${label} (${ref.path}, exists=${snapshot.exists()})`);
      } catch (error) {
        console.error(`FAIL: ${label} (${ref.path}):`, error.message);
        throw error;
      }
    }
    await probe('Read own customer profile', doc(a,'users','c1'), true);
    await probe('Read published shop', doc(a,'shops','b1'), true);
    await probe('Read barber schedule', doc(a,'schedules','b1'), true);
    await probe('Read empty occupancy day as customer 1', day(a), false);
    await probe('Read empty occupancy day as customer 2', day(b), false);
    await deny(getDocFromServer(day(env.unauthenticatedContext().firestore())));
    console.log('PASS: anonymous occupancy read rejected');
    await deny(getDocFromServer(day(env.authenticatedContext('unverified', {email_verified:false}).firestore())));
    console.log('PASS: unverified occupancy read rejected');
    const idA='A'.repeat(20),idB='B'.repeat(20);
    // Two customers compete for overlapping 45-minute appointments.
    const race=await Promise.allSettled([reserve(a,'c1',540,idA),reserve(b,'c2',570,idB)]);
    // Print the full rejection message, not just the enumerable error fields.
    for (const [index, result] of race.entries()) {
      if (result.status === 'rejected') {
        assert.ok(!/maximum of 1000 expressions/i.test(result.reason?.message || ''));
        console.error(`Booking attempt ${index + 1}:`, result.reason?.message ?? result.reason);
      } else {
        console.log(`Booking attempt ${index + 1}: succeeded`);
      }
    }
    assert.equal(race.filter(r=>r.status==='fulfilled').length,1,JSON.stringify(race));
    assert.equal((await getDoc(day(c))).data().occupied.length,2);
    console.log('PASS: only one overlapping transaction succeeds');
    const winner=race[0].status==='fulfilled'?idA:idB;
    const winnerDb=winner===idA?a:b;
    await assertSucceeds(getDoc(doc(winnerDb,'bookings',winner)));
    await deny(getDoc(doc(c,'bookings',winner)));
    await assertSucceeds(getDoc(doc(customer('b1'),'bookings',winner)));
    console.log('PASS: public occupancy, private appointment');
    await assertSucceeds(reserve(c,'c3',630,'C'.repeat(20),{notes:'Please trim the sides.'}));
    assert.equal((await getDoc(doc(c,'bookings','C'.repeat(20)))).data().notes,'Please trim the sides.');
    await deny(reserve(c,'c3',780,'C'.repeat(20))); // existing booking ID cannot be reused
    console.log('PASS: note persisted and duplicate booking ID rejected');
    console.log('PASS: non-overlapping appointment succeeds');
    await deny(setDoc(doc(a,'bookings','D'.repeat(20)),payload('c1',780)));
    console.log('PASS: appointment without occupancy rejected');
    const occupied=(await getDoc(day(a))).data().occupied;
    async function illegal(start,id,extra={},overrideBlocks) {
      const batch=writeBatch(a), data=payload('c1',start,extra);
      batch.set(day(a),{occupied:overrideBlocks??[...occupied,...data.blocks],lastBookingId:id});
      batch.set(doc(a,'bookings',id),data);
      await deny(batch.commit());
    }
    await illegal(720,'E'.repeat(20)); // intersects lunch break
    await illegal(780,'F'.repeat(20),{price:1});
    await illegal(780,'G'.repeat(20),{},[...occupied,26]); // missing block
    await illegal(780,'H'.repeat(20),{customerId:'c3'});
    await illegal(540,'I'.repeat(20),{},[...new Set([...occupied,18,19])]);
    await deny(setDoc(day(a),{occupied:[],lastBookingId:'J'.repeat(20)}));
    console.log('PASS: break, tampered price, missing blocks, wrong customer and lock removal rejected');
    await illegal(780,'K'.repeat(20),{notes:'x'.repeat(501)});
    await illegal(780,'L'.repeat(20),{durationMinutes:15});
    await env.withSecurityRulesDisabled(async ctx => {
      await setDoc(doc(ctx.firestore(),'schedules','b1'),{daysOff:[date]},{merge:true});
    });
    await illegal(780,'M'.repeat(20));
    await env.withSecurityRulesDisabled(async ctx => {
      await setDoc(doc(ctx.firestore(),'schedules','b1'),{daysOff:[]},{merge:true});
      await setDoc(doc(ctx.firestore(),'users','b1'),{approvalStatus:'rejected'},{merge:true});
    });
    await illegal(780,'N'.repeat(20));
    await env.withSecurityRulesDisabled(async ctx => {
      await setDoc(doc(ctx.firestore(),'users','b1'),{approvalStatus:'approved'},{merge:true});
    });
    console.log('PASS: long notes, false duration, blocked date and rejected barber denied');
    // Exercise the full 35-break limit, not only the usual one-break schedule.
    const setBreaks = breaks => assertSucceeds(setDoc(scheduleRef(barberDb),
      {breaks,blockedBlocks:blockedWeek(breaks)},{merge:true}));
    // Legacy schedules must not permit writes without a published block map.
    await env.withSecurityRulesDisabled(async ctx => {
      await setDoc(scheduleRef(ctx.firestore()),{blockedBlocks:deleteField()},{merge:true});
    });
    await illegal(780,'T'.repeat(20));
    console.log('PASS: legacy schedule without blockedBlocks rejects reservation');
    const manyBreaks = Array.from({length:35}, (_,i)=>({day:weekday,start:720+i,end:721+i}));
    await setBreaks(manyBreaks);
    console.log('RUN: valid reservation with all 35 breaks (update existing day)');
    await assertSucceeds(reserve(c,'c3',780,'O'.repeat(20)));
    console.log('PASS: non-overlapping booking with all 35 breaks');
    const lastBreak = {...manyBreaks[34],start:840,end:870};
    // A denial must also leave occupancy unchanged. Check early and late breaks.
    const beforeBreakTest = (await getDoc(day(c))).data();
    const earlyBreaks = [...manyBreaks];
    earlyBreaks[19] = {...earlyBreaks[19],start:840,end:870};
    await setBreaks(earlyBreaks);
    await deny(reserve(c,'c3',840,'S'.repeat(20)));
    assert.deepEqual((await getDoc(day(c))).data(),beforeBreakTest);
    console.log('PASS: overlapping break at index 19 rejected without changing occupancy');
    await setBreaks([...manyBreaks.slice(0,34),lastBreak]);
    await deny(reserve(c,'c3',840,'P'.repeat(20)));
    assert.deepEqual((await getDoc(day(c))).data(),beforeBreakTest);
    console.log('PASS: overlapping break at index 34 rejected without changing occupancy');
    await assertSucceeds(setDoc(scheduleRef(barberDb),{
      breaks:[],blockedBlocks:blockedWeek([lastBreak])
    },{merge:true}));
    await deny(reserve(c,'c3',840,'U'.repeat(20)));
    console.log('PASS: canonical blocked slots enforced even if display metadata differs');
    await setBreaks([]);
    await assertSucceeds(reserve(c,'c3',840,'Q'.repeat(20)));
    console.log('PASS: same slot succeeds when break removed');
    // Verify the maximum service combination and exact nine-block reservation.
    const allIds=['haircut','beard','hair_wash','facial_wash','facial_treatment',
      'colouring','styling','other_grooming','shaving'];
    await env.withSecurityRulesDisabled(async ctx => {
      const db=ctx.firestore();
      await setDoc(doc(db,'shops','b1'),{services:allIds},{merge:true});
      await setDoc(doc(db,'schedules','b1'),{weeklyHours:{[weekday]:{open:0,close:1440}}},{merge:true});
    });
    await setBreaks(manyBreaks);
    const longStart=0, longMinutes=255;
    console.log('RUN: valid reservation with all nine services and all 35 breaks');
    await assertSucceeds(reserve(c,'c3',longStart,'R'.repeat(20),{
      serviceIds:allIds, service:'All nine services',price:4850,durationMinutes:longMinutes,
      endTime:dayMs-20700000+longMinutes*60000,
      reservedUntil:dayMs-20700000+270*60000,
      blocks:[0,1,2,3,4,5,6,7,8]
    }));
    console.log('PASS: all nine services reserve exactly nine blocks');
    // Existing photo writes must remain accepted.
    await assertSucceeds(setDoc(doc(customer('b1'),'shops','b1'),{...shop,shopPhoto:'YWJj'}));
    console.log('PASS: previously supported shop photo writes still work');
    console.log('ALL US24 BOOKING RULE TESTS PASSED');
  } finally {
    // Capture the local emulator's rule evaluation report before it shuts down.
    try {
      const response = await fetch('http://127.0.0.1:8080/emulator/v1/projects/demo-kapaltime-us24:ruleCoverage.html');
      if (!response.ok) throw Error(`HTTP ${response.status}`);
      fs.writeFileSync('booking-rule-coverage.html', await response.text());
      console.log('Saved booking-rule-coverage.html');
    } catch (error) {
      console.error('Could not save rule coverage:', error.message);
    } finally {
      // Clean up the test environment after the rule checks.
      await env.cleanup();
    }
  }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
