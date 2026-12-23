// Named barbers: a salon lists its barbers (one chair each) with their days
// off, and a booking may only use the chair of a barber working that day.
// Runs only against the local Firestore emulator (see firebase.local.json).
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-staff', firestore: { rules: fs.readFileSync('firestore.rules', 'utf8') } });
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
    const otherDay = weekdays.find(d => d !== weekday);
    const shop = { barberId: 'b1', barberName: 'Test Barber', shopName: 'Test Salon', title: '', specialties: '',
      acceptingClients: true, address: 'Boudha', latitude: 27.7, longitude: 85.3, services: ['haircut', 'hair_wash'], startingPrice: 200 };
    const base = { barberId: 'b1', weeklyHours: Object.fromEntries(weekdays.map(d => [d, { open: 540, close: 1080 }])),
      breaks: [], daysOff: [], blockedBlocks: Object.fromEntries(weekdays.map(d => [d, []])),
      teamSize: 1, dayBarbers: {}, staffChanges: {} };
    // Ram (chair 0) works every day; Sita (chair 2) is off on tomorrow's
    // weekday; Hari (chair 3) is off tomorrow's date only.
    const staff = {
      names: { '0': 'Ram Karki', '2': 'Sita Rai', '3': 'Hari' },
      offDays: { '0': '', '2': `${otherDay},${weekday}`, '3': otherDay },
      offDates: { '0': '', '2': '', '3': `2099-01-01,${date}` },
    };
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'c1'), { name: 'c1', contact: '', role: 'customer' });
      await setDoc(doc(db, 'users', 'b1'), { role: 'barber', approvalStatus: 'approved' });
      await setDoc(doc(db, 'shops', 'b1'), shop);
    });
    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const salon = user('b1'), c1 = user('c1');
    const save = extra => setDoc(doc(salon, 'schedules', 'b1'), { ...base, ...extra });

    // ---- Saving barbers ----
    await assertSucceeds(save({}));          // older app: no staff field
    await deny(save({ staff: { names: {}, offDays: {}, offDates: {} } })); // leave it out instead
    await assertSucceeds(save({ staff }));
    const ten = Object.fromEntries([...Array(10).keys()].map(i => [String(i), `Barber ${i}`]));
    const empty = Object.fromEntries(Object.keys(ten).map(k => [k, '']));
    await assertSucceeds(save({ staff: { names: ten, offDays: empty, offDates: empty } }));
    console.log('PASS: a salon saves up to 10 named barbers with days off');

    const bad = (names, offDays, offDates) => deny(save({ staff: { names, offDays, offDates } }));
    await bad({ '10': 'Ram' }, { '10': '' }, { '10': '' });              // chair 10 doesn't exist
    await bad({ 'a': 'Ram' }, { 'a': '' }, { 'a': '' });
    await bad({ '0': '' }, { '0': '' }, { '0': '' });                    // empty name
    await bad({ '0': 'x'.repeat(41) }, { '0': '' }, { '0': '' });        // name too long
    await bad({ '0': 'Ram|Sita' }, { '0': '' }, { '0': '' });            // looks like two names
    await bad({ '0': 'Ram' }, { '0': 'funday' }, { '0': '' });
    await bad({ '0': 'Ram' }, { '0': 'sun' }, { '0': '25-12-2026' });
    await bad({ '0': 'Ram' }, {}, { '0': '' });                          // missing off days
    await bad({ '0': 'Ram', '1': 'Sita' }, { '0': '', '1': '' }, { '0': '' });
    // Not checked: a number as a name ({'0': 5}) is joined as text "5" and
    // passes. Only the salon can write its own list and the app always saves
    // text; checking each value's type doesn't fit the expression budget.
    await deny(save({ staff: { names: { '0': 'Ram' }, offDays: { '0': '' } } }));
    await deny(save({ staff: { ...staff, extra: {} } }));
    await deny(setDoc(doc(c1, 'schedules', 'b1'), { ...base, staff })); // only the salon itself
    console.log('PASS: bad barber lists are refused');

    // ---- Booking a barber's chair ----
    await assertSucceeds(save({ staff }));
    const dayId = chair => chair === 0 ? date : `${date}_${chair}`;
    const payload = (start, chair) => ({ customerId: 'c1', customerName: 'c1', customerPhone: '',
      barberId: 'b1', barberName: shop.barberName, shopName: shop.shopName,
      serviceIds: ['haircut', 'hair_wash'], service: 'Haircut, Hair wash', price: 700, durationMinutes: 45,
      date, day: Timestamp.fromMillis(dayMs), startMinute: start,
      startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + 45) * 60000,
      reservedUntil: dayMs - 20700000 + (start + 60) * 60000, blocks: [start / 30, start / 30 + 1],
      status: 'confirmed', notes: '', createdAt: serverTimestamp(), chair });
    const reserve = (start, chair, id) => runTransaction(c1, async tx => {
      const ref = doc(c1, 'bookingDays', 'b1', 'dates', dayId(chair));
      const occupied = (await tx.get(ref)).data()?.occupied ?? [];
      const data = payload(start, chair);
      tx.set(ref, { occupied: [...occupied, ...data.blocks], lastBookingId: id });
      tx.set(doc(c1, 'bookings', id), data);
    });
    await assertSucceeds(reserve(600, 0, 'A'.repeat(20)));   // Ram works
    await deny(reserve(600, 1, 'B'.repeat(20)));             // chair 1 has no barber
    await deny(reserve(600, 2, 'C'.repeat(20)));             // Sita's weekly day off
    await deny(reserve(600, 3, 'D'.repeat(20)));             // Hari's date off
    await deny(reserve(600, 4, 'E'.repeat(20)));
    console.log('PASS: only a working barber\'s chair can be booked');

    // Hari's date off removed: now he can be booked.
    await assertSucceeds(save({ staff: { ...staff, offDates: { ...staff.offDates, '3': '' } } }));
    await assertSucceeds(reserve(600, 3, 'F'.repeat(20)));
    console.log('PASS: a barber can be booked again once back at work');
    console.log('ALL NAMED BARBER TESTS PASSED');
  } finally { await env.cleanup(); }
}
main().catch(e => { console.error(e); process.exitCode = 1; });
