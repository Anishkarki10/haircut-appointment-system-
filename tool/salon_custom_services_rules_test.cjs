// Services a salon adds itself, up to 20, stored as ownServices:
// {names: {id}, minutes: {id}, prices: {id}} on the profile and the listing.
// Bookings must use the salon's own length and price for them.
// Runs only against the local Firestore emulator.
//
// firebase emulators:exec --only firestore --project demo-kapaltime-custom \
//   --config firebase.local.json "node tool/salon_custom_services_rules_test.cjs"
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, runTransaction, writeBatch, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-custom', firestore: { rules } });
  // A denial must come from the rule itself, not from running out of checks.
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
    const catalog = ['haircut', 'beard', 'hair_wash', 'facial_wash', 'facial_treatment',
      'colouring', 'styling', 'other_grooming', 'shaving'];

    const profile = { id: 's1', firstName: 'Test', lastName: 'Salon', name: 'Test Salon', contact: '',
      email: 's1@example.test', address: '', profilePhoto: null, appointmentReminders: true,
      bookingChanges: true, role: 'barber', shopName: 'Salon s1', title: '', about: '', specialties: '',
      acceptingClients: true, services: ['haircut'], approvalStatus: 'approved' };
    const listing = { barberId: 's1', barberName: 'Test Salon', shopName: 'Salon s1', title: '', specialties: '',
      acceptingClients: true, address: 'Boudha', latitude: 27.7, longitude: 85.3,
      services: ['haircut'], startingPrice: 500 };
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'c1'), { name: 'c1', contact: '', role: 'customer', approvalStatus: 'approved' });
      await setDoc(doc(db, 'users', 's1'), profile);
      await setDoc(doc(db, 'shops', 's1'), listing);
      await setDoc(doc(db, 'schedules', 's1'), { barberId: 's1',
        weeklyHours: Object.fromEntries(weekdays.map(d => [d, { open: 540, close: 1200 }])),
        breaks: [], daysOff: [], blockedBlocks: Object.fromEntries(weekdays.map(d => [d, []])),
        teamSize: 1, dayBarbers: {}, staffChanges: {} });
    });
    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const s1 = user('s1');
    const c1 = user('c1');
    const keratin = { name: 'Keratin treatment', minutes: 90, price: 3500 };
    const fade = { name: 'Skin fade', minutes: 40, price: 450 };

    // {id: {name, minutes, price}} -> the three maps saved in Firestore.
    const own = services => {
      const pick = key => Object.fromEntries(Object.entries(services).map(([id, s]) => [id, s[key]]));
      return { names: pick('name'), minutes: pick('minutes'), prices: pick('price') };
    };

    // ---- Profile ----
    const saveProfile = (mine, services = ['haircut']) =>
      setDoc(doc(s1, 'users', 's1'), { ...profile, services, ...(mine ? { ownServices: own(mine) } : {}) });
    const saveRaw = ownServices => setDoc(doc(s1, 'users', 's1'), { ...profile, ownServices });
    await assertSucceeds(saveProfile(undefined));
    await assertSucceeds(saveProfile({}));
    await assertSucceeds(saveProfile({ custom_1: keratin }));
    await assertSucceeds(saveProfile({ custom_1: keratin, custom_7: fade }, ['haircut', 'custom_1', 'custom_7']));
    console.log('PASS: salon saves its own services (and profiles without them still save)');

    for (const bad of [{ name: '' }, { name: 'x'.repeat(41) }, { name: 'a|b' }, { minutes: 4 }, { minutes: 181 },
      { minutes: 30.5 }, { price: 49 }, { price: 20001 }, { price: 500.5 }, { price: -500 }, { price: null }]) {
      await deny(saveProfile({ custom_1: { ...fade, ...bad } }));
      await deny(saveProfile({ custom_1: fade, custom_2: { ...fade, ...bad } }));
    }
    for (const ok of [{ minutes: 5 }, { minutes: 180 }, { price: 50 }, { price: 20000 }, { name: 'केश उपचार' }]) {
      await assertSucceeds(saveProfile({ custom_1: { ...fade, ...ok } }));
    }
    console.log('PASS: names, lengths and prices outside the limits are refused');

    await deny(saveProfile({ haircut: fade }));
    await deny(saveProfile({ custom_: fade }));
    await deny(saveRaw([]));
    await deny(saveRaw({ names: { custom_1: 'No price' }, minutes: { custom_1: 30 }, prices: {} }));
    await deny(saveRaw({ names: {}, minutes: {}, prices: { custom_1: 500 } }));
    await deny(saveRaw({ ...own({ custom_1: fade }), extra: {} }));
    await deny(saveProfile({ custom_1: fade }, ['custom_2']));
    await deny(saveProfile(undefined, ['custom_1']));
    await deny(saveProfile(Object.fromEntries(Array.from({ length: 21 }, (_, i) => [`custom_${i}`, fade]))));
    console.log('PASS: incomplete services, more than 20, and undefined offered ids are refused');

    // ---- Shop listing: only the offered own services ----
    const saveShop = (mine, services, startingPrice) =>
      setDoc(doc(s1, 'shops', 's1'), { ...listing, services, startingPrice, ownServices: own(mine) });
    await assertSucceeds(setDoc(doc(s1, 'shops', 's1'), listing));
    // The app sends empty maps for anyone without own services.
    await assertSucceeds(saveShop({}, ['haircut'], 500));
    await assertSucceeds(saveProfile({}));
    const customer = { ...profile, id: 'c3', email: 'c3@example.test', role: 'customer', shopName: '', services: [], ownServices: own({}) };
    await env.withSecurityRulesDisabled(ctx => setDoc(doc(ctx.firestore(), 'users', 'c3'), customer));
    await assertSucceeds(setDoc(doc(user('c3'), 'users', 'c3'), { ...customer, firstName: 'Sita', name: `Sita ${customer.lastName}` }));
    console.log('PASS: salons and customers without own services still save');
    await assertSucceeds(saveShop({ custom_1: keratin }, ['haircut', 'custom_1'], 500));
    await assertSucceeds(saveShop({ custom_1: fade }, ['haircut', 'custom_1'], 450));
    await assertSucceeds(saveShop({ custom_1: keratin }, ['custom_1'], 3500));
    await deny(saveShop({ custom_1: fade }, ['haircut'], 450));
    await deny(saveShop({ custom_1: fade }, ['haircut', 'custom_1'], 100));
    await deny(saveShop({ custom_1: keratin }, ['haircut', 'custom_1'], 3500));
    await deny(saveShop({}, ['haircut', 'custom_1'], 500));
    await deny(saveShop({ custom_1: { ...fade, price: 1 } }, ['custom_1'], 1));
    console.log('PASS: the starting price must be a real price of an offered service');

    // ---- Bookings ----
    const booking = (start, serviceIds, price, minutes, extra = {}) => {
      const blocks = Math.ceil(minutes / 30);
      return { customerId: 'c1', customerName: 'c1', customerPhone: '', barberId: 's1',
        barberName: 'Test Salon', shopName: 'Salon s1', serviceIds, service: 'Services', price,
        durationMinutes: minutes, date, day: Timestamp.fromMillis(dayMs), startMinute: start,
        startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + minutes) * 60000,
        reservedUntil: dayMs - 20700000 + (start + blocks * 30) * 60000,
        blocks: Array.from({ length: blocks }, (_, i) => start / 30 + i),
        status: 'confirmed', notes: '', createdAt: serverTimestamp(), ...extra };
    };
    const reserve = (db, id, data) => runTransaction(db, async tx => {
      const ref = doc(db, 'bookingDays', 's1', 'dates', date);
      const occupied = (await tx.get(ref)).data()?.occupied ?? [];
      tx.set(ref, { occupied: [...occupied, ...data.blocks], lastBookingId: id });
      tx.set(doc(db, 'bookings', id), data);
    });
    await assertSucceeds(saveShop({ custom_1: keratin }, ['haircut', 'custom_1'], 500));
    const A = 'A'.repeat(20);
    await deny(reserve(c1, A, booking(540, ['haircut', 'custom_1'], 500, 120)));
    await deny(reserve(c1, A, booking(540, ['haircut', 'custom_1'], 4000, 30)));
    await deny(reserve(c1, A, booking(540, ['custom_1', 'custom_1'], 7000, 180)));
    await deny(reserve(c1, A, booking(540, ['custom_2'], 450, 40)));
    await deny(reserve(c1, A, booking(540, ['custom_3'], 450, 40)));
    await assertSucceeds(reserve(c1, A, booking(540, ['haircut', 'custom_1'], 4000, 120)));
    console.log('PASS: customers book own services only at the salon\'s price and length');

    await assertSucceeds(reserve(s1, 'B'.repeat(20), booking(660, ['custom_1'], 3500, 90,
      { customerId: 's1', customerName: 'Walk-in', walkIn: true })));
    console.log('PASS: walk-ins can use the salon\'s own services');

    // The salon changes the price later; the customer's booking keeps its own.
    await assertSucceeds(saveShop({ custom_1: { ...keratin, price: 5000 } }, ['haircut', 'custom_1'], 500));
    const move = price => {
      const moved = booking(780, ['haircut', 'custom_1'], price, 120);
      const batch = writeBatch(c1);
      batch.update(doc(c1, 'bookings', A), { startMinute: 780, startTime: moved.startTime, endTime: moved.endTime,
        reservedUntil: moved.reservedUntil, blocks: moved.blocks, price, updatedAt: serverTimestamp() });
      batch.update(doc(c1, 'bookingDays', 's1', 'dates', date),
        { occupied: [22, 23, 24, ...moved.blocks], lastBookingId: A });
      return batch.commit();
    };
    await deny(move(5500));
    await assertSucceeds(move(4000));
    console.log('PASS: a booked own service can be moved and keeps its price');

    // ---- Heaviest case: all nine shared services plus twenty own ----
    const twenty = Object.fromEntries(Array.from({ length: 20 }, (_, i) =>
      [`custom_${String(i).padStart(20, '0')}`, { name: 'x'.repeat(40), minutes: 5, price: 100 + i }]));
    const ids = Object.keys(twenty);
    const everything = [...catalog, ...ids];
    const prices = Object.fromEntries(catalog.map(id => [id, 1000]));
    await assertSucceeds(setDoc(doc(s1, 'users', 's1'),
      { ...profile, services: everything, ownServices: own(twenty), prices }));
    await assertSucceeds(setDoc(doc(s1, 'shops', 's1'),
      { ...listing, services: everything, ownServices: own(twenty), prices, startingPrice: 100 }));
    // 270 minutes is the longest booking: nine shared (255) plus three own.
    await assertSucceeds(reserve(c1, 'C'.repeat(20), booking(900, [...catalog, ...ids.slice(0, 3)], 9303, 270)));
    await deny(reserve(c1, 'D'.repeat(20), booking(540, ids.slice(0, 4), 406, 20)));
    console.log('PASS: a full menu of 29 services works within the rule limit; at most 3 own per booking');

    // The same longest booking on the second chair, with 35 breaks and a staff
    // change that day: the most the booking rules ever have to check.
    await env.withSecurityRulesDisabled(ctx => setDoc(doc(ctx.firestore(), 'schedules', 's1'), {
      teamSize: 3, dayBarbers: Object.fromEntries(weekdays.map(d => [d, 3])),
      staffChanges: { [date]: { barbers: 2, reason: 'Holiday' } },
      breaks: Array.from({ length: 35 }, (_, i) =>
        ({ id: `x${i}`, day: weekdays[i % 7], start: 1200 + i, end: 1201 + i, label: 'Break' })),
    }, { merge: true }));
    const longest = booking(540, [...catalog, ...ids.slice(0, 3)], 9303, 270, { chair: 1 });
    const onChairTwo = (db, id, data) => {
      const batch = writeBatch(db);
      batch.set(doc(db, 'bookingDays', 's1', 'dates', `${date}_1`), { occupied: data.blocks, lastBookingId: id });
      batch.set(doc(db, 'bookings', id), data);
      return batch.commit();
    };
    await assertSucceeds(onChairTwo(c1, 'F'.repeat(20), longest));
    await env.withSecurityRulesDisabled(ctx => setDoc(doc(ctx.firestore(), 'bookingDays', 's1', 'dates', `${date}_1`),
      { occupied: [], lastBookingId: 'Z'.repeat(20) }));
    await assertSucceeds(onChairTwo(s1, 'G'.repeat(20),
      { ...longest, customerId: 's1', customerName: 'Walk-in', walkIn: true }));
    console.log('PASS: the heaviest customer booking and walk-in stay within the rule limit');

    // US74: the same booking at a salon that set its own time for every
    // standard service (haircut 25, beard 20; the rest unchanged, same total).
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'shops', 's1'), { durations: { haircut: 25, beard: 20, hair_wash: 15, facial_wash: 20,
        facial_treatment: 45, colouring: 60, styling: 20, other_grooming: 30, shaving: 20 } }, { merge: true });
      await setDoc(doc(db, 'bookingDays', 's1', 'dates', `${date}_1`), { occupied: [], lastBookingId: 'Z'.repeat(20) });
    });
    await assertSucceeds(onChairTwo(c1, 'H'.repeat(20), longest));
    console.log('PASS: the heaviest booking also fits when the salon set its own service times');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
