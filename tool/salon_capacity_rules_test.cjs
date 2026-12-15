// Salon capacity: several customers can book the same slot, one per barber
// ("chair"). Runs only against the local Firestore emulator, like the US24-27
// tests. Chair 0 uses bookingDays/{barber}/dates/{date}; chair n uses
// {date}_n. A chair is allowed only while it is below that day's barbers.
//
// firebase emulators:exec --only firestore --project demo-kapaltime-cap \
//   --config firebase.local.json "node tool/salon_capacity_rules_test.cjs"
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocFromServer, updateDoc, writeBatch, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-cap', firestore: { rules } });
  async function deny(promise) {
    let error;
    await assertFails(promise.catch(e => { error = e; throw e; }));
    assert.ok(!/maximum of 1000 expressions/i.test(error?.message || ''), error?.message);
  }
  try {
    await env.clearFirestore();
    const local = new Date(Date.now() + 20700000);
    const dayMs = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate() + 1);
    const date = new Date(dayMs).toISOString().slice(0, 10);
    const weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    const weekday = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'][new Date(dayMs).getUTCDay()];
    const shop = { barberId: 'b1', barberName: 'Test Barber', shopName: 'Test Salon', title: '', specialties: '',
      acceptingClients: true, address: 'Boudha', latitude: 27.7, longitude: 85.3, services: ['haircut', 'hair_wash'], startingPrice: 200 };
    const schedule = { barberId: 'b1', weeklyHours: Object.fromEntries(weekdays.map(d => [d, { open: 540, close: 1080 }])),
      breaks: [], daysOff: [], blockedBlocks: Object.fromEntries(weekdays.map(d => [d, []])),
      teamSize: 2, dayBarbers: {}, staffChanges: {} };
    const setSchedule = extra => env.withSecurityRulesDisabled(ctx =>
      setDoc(doc(ctx.firestore(), 'schedules', 'b1'), { ...schedule, ...extra }));
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      for (const uid of ['c1', 'c2', 'c3', 'c4']) {
        await setDoc(doc(db, 'users', uid), { name: uid, contact: '', role: 'customer', approvalStatus: 'approved' });
      }
      await setDoc(doc(db, 'users', 'b1'), { role: 'barber', approvalStatus: 'approved' });
      await setDoc(doc(db, 'shops', 'b1'), shop);
    });
    await setSchedule({});

    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const [a, b, c, d] = ['c1', 'c2', 'c3', 'c4'].map(user);
    const dayId = chair => chair === 0 ? date : `${date}_${chair}`;
    const day = (db, chair) => doc(db, 'bookingDays', 'b1', 'dates', dayId(chair));
    const book = (db, id) => doc(db, 'bookings', id);
    const occupancy = async (chair) => (await getDocFromServer(day(a, chair))).data()?.occupied ?? [];
    // 45 minutes (haircut + hair wash) takes two 30-minute blocks.
    const payload = (uid, start, chair) => ({ customerId: uid, customerName: uid, customerPhone: '',
      barberId: 'b1', barberName: shop.barberName, shopName: shop.shopName,
      serviceIds: ['haircut', 'hair_wash'], service: 'Haircut, Hair wash', price: 700, durationMinutes: 45,
      date, day: Timestamp.fromMillis(dayMs), startMinute: start,
      startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + 45) * 60000,
      reservedUntil: dayMs - 20700000 + (start + 60) * 60000, blocks: [start / 30, start / 30 + 1],
      status: 'confirmed', notes: '', createdAt: serverTimestamp(),
      ...(chair === undefined ? {} : { chair }) });
    // force: skip the app's own "occupied" check so the rules must refuse it.
    const reserve = (db, uid, start, id, chair, force = false) => runTransaction(db, async tx => {
      const ref = day(db, chair ?? 0);
      const occupied = (await tx.get(ref)).data()?.occupied ?? [];
      const data = payload(uid, start, chair);
      if (!force && data.blocks.some(n => occupied.includes(n))) throw Error('occupied');
      tx.set(ref, { occupied: [...occupied, ...data.blocks], lastBookingId: id });
      tx.set(book(db, id), data);
    });
    const id = ch => ch.repeat(20);

    // Team of 2: two customers at 10:00, one per chair.
    await assertSucceeds(reserve(a, 'c1', 600, id('A'), 0));
    await assertSucceeds(reserve(b, 'c2', 600, id('B'), 1));
    assert.deepEqual(await occupancy(0), [20, 21]);
    assert.deepEqual(await occupancy(1), [20, 21]);
    console.log('PASS: two customers book the same slot on chairs 0 and 1');

    await deny(reserve(c, 'c3', 600, id('C'), 1, true));
    await deny(reserve(c, 'c3', 600, id('C'), 2, true));
    await deny(reserve(c, 'c3', 600, id('C'), -1, true));
    await deny(reserve(c, 'c3', 600, id('C'), '1', true));
    console.log('PASS: a full chair, chair 2 of a 2-barber team, and bad chair values are rejected');

    // A free chair accepts the booking straight away, so it is saved as
    // confirmed. Any other starting status (e.g. completed) is refused.
    await deny(runTransaction(c, async tx => {
      await tx.get(day(c, 0));
      tx.set(day(c, 0), { occupied: [20, 21, 26, 27], lastBookingId: id('Z') });
      tx.set(book(c, id('Z')), { ...payload('c3', 780, 0), status: 'completed' });
    }));
    await deny(runTransaction(c, async tx => {
      await tx.get(day(c, 0));
      tx.set(day(c, 0), { occupied: [20, 21, 26, 27], lastBookingId: id('Z') });
      tx.set(book(c, id('Z')), { ...payload('c3', 780, 0), status: 'pending' });
    }));
    console.log('PASS: new bookings must start as confirmed');

    // A booking without "chair" (older app) still books chair 0.
    await assertSucceeds(reserve(c, 'c3', 660, id('C')));
    assert.deepEqual(await occupancy(0), [20, 21, 22, 23]);
    console.log('PASS: booking without a chair field still uses chair 0');

    // The booking must point at the chair document it wrote.
    await deny(runTransaction(d, async tx => {
      await tx.get(day(d, 0));
      tx.set(day(d, 0), { occupied: [20, 21, 22, 23, 24, 25], lastBookingId: id('D') });
      tx.set(book(d, id('D')), payload('c4', 720, 1));
    }));
    console.log('PASS: booking for chair 1 cannot lock chair 0');

    // Saturday-style weekday number: 3 barbers on this weekday.
    await setSchedule({ dayBarbers: { [weekday]: 3 } });
    await assertSucceeds(reserve(d, 'c4', 600, id('D'), 2));
    console.log('PASS: weekday barbers (3) allow chair 2 when the team is 2');

    // Staff change: only 1 barber that date, even though the team is 2.
    await setSchedule({ staffChanges: { [date]: { barbers: 1, reason: 'Holiday' } } });
    await deny(reserve(a, 'c1', 780, id('E'), 1));
    await assertSucceeds(reserve(a, 'c1', 780, id('E'), 0));
    console.log('PASS: staff change of 1 barber blocks chair 1 but keeps chair 0');

    await setSchedule({ staffChanges: { [date]: { barbers: 0, reason: 'Holiday' } } });
    await deny(reserve(b, 'c2', 840, id('F'), 0));
    await deny(reserve(b, 'c2', 840, id('F')));
    console.log('PASS: staff change of 0 barbers closes the day');
    await setSchedule({});

    // Cancelling a chair-1 booking frees chair 1 only.
    const cancellation = { status: 'cancelled', cancelledAt: serverTimestamp() };
    const cancelOn = (db, bookingId, chair, occupied) => {
      const batch = writeBatch(db);
      batch.update(book(db, bookingId), cancellation);
      batch.update(day(db, chair), { occupied, lastBookingId: bookingId });
      return batch.commit();
    };
    await deny(cancelOn(b, id('B'), 0, [22, 23, 26, 27]));
    await assertSucceeds(cancelOn(b, id('B'), 1, []));
    assert.deepEqual(await occupancy(1), []);
    assert.deepEqual(await occupancy(0), [20, 21, 22, 23, 26, 27]);
    console.log('PASS: cancelling a chair-1 booking releases chair 1, not chair 0');

    // Moving chair 0 -> chair 1 at a new time, same day.
    const moveTo = (start, chair) => ({ startMinute: start, chair,
      startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + 45) * 60000,
      reservedUntil: dayMs - 20700000 + (start + 60) * 60000, blocks: [start / 30, start / 30 + 1],
      updatedAt: serverTimestamp() });
    const move = (fromChair, fromAfter, toChair, toAfter, start) => {
      const batch = writeBatch(a);
      batch.update(book(a, id('A')), moveTo(start, toChair));
      batch.update(day(a, fromChair), { occupied: fromAfter, lastBookingId: id('A') });
      batch.set(day(a, toChair), { occupied: toAfter, lastBookingId: id('A') });
      return batch.commit();
    };
    await deny(move(0, [22, 23, 26, 27], 2, [30, 31], 900)); // chair 2 not allowed today
    await assertSucceeds(move(0, [22, 23, 26, 27], 1, [30, 31], 900));
    assert.deepEqual(await occupancy(0), [22, 23, 26, 27]);
    assert.deepEqual(await occupancy(1), [30, 31]);
    console.log('PASS: rescheduling moves a booking from chair 0 to chair 1');

    console.log('ALL SALON CAPACITY RULE TESTS PASSED');
  } finally {
    await env.cleanup();
  }
}
main().catch(e => { console.error(e); process.exitCode = 1; });
