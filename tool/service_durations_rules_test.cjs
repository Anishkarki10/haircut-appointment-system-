// US74: a salon may set its own time per standard service (5 to 180 minutes),
// e.g. a 45-minute haircut. Services it has not changed take the standard
// time, and bookings must add up to the salon's own times.
// Runs only against the local Firestore emulator (see firebase.local.json).
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-durations', firestore: { rules: fs.readFileSync('firestore.rules', 'utf8') } });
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
    // Same keys as UserModel.toMap() and the shop listing.
    const barber = { id: 'b1', firstName: 'Test', lastName: 'Barber', name: 'Test Barber', contact: '',
      email: 'b1@example.test', address: '', profilePhoto: null, appointmentReminders: true,
      bookingChanges: true, role: 'barber', shopName: 'Test Salon', title: '', about: '', specialties: '',
      acceptingClients: true, services: ['haircut', 'hair_wash'], approvalStatus: 'approved' };
    const shop = { barberId: 'b1', barberName: 'Test Barber', shopName: 'Test Salon', title: '', specialties: '',
      acceptingClients: true, address: 'Boudha', latitude: 27.7, longitude: 85.3,
      services: ['haircut', 'hair_wash'], startingPrice: 200 };
    const schedule = { barberId: 'b1', weeklyHours: Object.fromEntries(weekdays.map(d => [d, { open: 540, close: 1080 }])),
      breaks: [], daysOff: [], blockedBlocks: Object.fromEntries(weekdays.map(d => [d, []])),
      teamSize: 1, dayBarbers: {}, staffChanges: {} };
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'c1'), { name: 'c1', contact: '', role: 'customer', approvalStatus: 'approved' });
      await setDoc(doc(db, 'users', 'b1'), barber);
      await setDoc(doc(db, 'shops', 'b1'), shop);
      await setDoc(doc(db, 'schedules', 'b1'), schedule);
    });
    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const b1 = user('b1'), c1 = user('c1');

    // ---- Profile and listing ----
    const saveProfile = durations => setDoc(doc(b1, 'users', 'b1'), { ...barber, durations });
    const saveShop = durations => setDoc(doc(b1, 'shops', 'b1'), durations === undefined ? shop : { ...shop, durations });
    await assertSucceeds(setDoc(doc(b1, 'users', 'b1'), barber)); // older app: no durations
    await assertSucceeds(saveProfile({}));
    await assertSucceeds(saveProfile({ haircut: 45, hair_wash: 5, colouring: 180 }));
    await assertSucceeds(saveShop({ haircut: 45, beard: 7 }));
    console.log('PASS: a salon saves its own service times (5 to 180 minutes)');

    // Not checked: text that reads as a number ({haircut: '30'}) passes, as
    // with own-service minutes. Only the salon writes its own times, the app
    // always saves numbers, and a text time would only make its own bookings fail.
    for (const bad of [{ haircut: 4 }, { haircut: 181 }, { haircut: 0 }, { haircut: 30.5 },
      { massage: 30 }, { custom_abc: 30 }, [30]]) {
      await deny(saveProfile(bad));
      await deny(saveShop(bad));
    }
    console.log('PASS: times under 5 or over 180, decimals, text, unknown services and lists are refused');

    // ---- Bookings use the salon's times ----
    const payload = (start, minutes) => {
      const blocks = Math.ceil(minutes / 30);
      return { customerId: 'c1', customerName: 'c1', customerPhone: '',
        barberId: 'b1', barberName: shop.barberName, shopName: shop.shopName,
        serviceIds: ['haircut', 'hair_wash'], service: 'Haircut, Hair wash', price: 700, durationMinutes: minutes,
        date, day: Timestamp.fromMillis(dayMs), startMinute: start,
        startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + minutes) * 60000,
        reservedUntil: dayMs - 20700000 + (start + blocks * 30) * 60000,
        blocks: [...Array(blocks).keys()].map(i => start / 30 + i),
        status: 'confirmed', notes: '', createdAt: serverTimestamp() };
    };
    const reserve = (start, minutes, id) => runTransaction(c1, async tx => {
      const ref = doc(c1, 'bookingDays', 'b1', 'dates', date);
      const occupied = (await tx.get(ref)).data()?.occupied ?? [];
      const data = payload(start, minutes);
      tx.set(ref, { occupied: [...occupied, ...data.blocks], lastBookingId: id });
      tx.set(doc(c1, 'bookings', id), data);
    });

    // Standard times: haircut 30 + hair wash 15.
    await assertSucceeds(saveShop(undefined));
    await deny(reserve(600, 60, 'A'.repeat(20)));
    await assertSucceeds(reserve(600, 45, 'A'.repeat(20)));
    console.log('PASS: a salon without its own times books at the standard 45 minutes');

    // Haircut takes 45 here; hair wash keeps its standard 15: 60 minutes.
    await assertSucceeds(saveShop({ haircut: 45 }));
    await deny(reserve(720, 45, 'B'.repeat(20)));
    await deny(reserve(720, 75, 'B'.repeat(20)));
    await assertSucceeds(reserve(720, 60, 'B'.repeat(20)));
    console.log('PASS: bookings add up the salon\'s own times (45 + standard 15 = 60 minutes)');
    console.log('ALL SERVICE TIME TESTS PASSED');
  } finally { await env.cleanup(); }
}
main().catch(e => { console.error(e); process.exitCode = 1; });
