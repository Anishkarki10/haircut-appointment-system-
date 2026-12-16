// Barber prices: each barber may set their own price per service (whole
// rupees, Rs. 50 to Rs. 20,000). Services without a price use the catalog
// price. Runs only against the local Firestore emulator.
//
// firebase emulators:exec --only firestore --project demo-kapaltime-prices \
//   --config firebase.local.json "node tool/barber_prices_rules_test.cjs"
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, runTransaction, serverTimestamp, Timestamp } = require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-prices', firestore: { rules } });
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

    // Same keys as UserModel.toMap().
    const barber = { id: 'b1', firstName: 'Test', lastName: 'Barber', name: 'Test Barber', contact: '',
      email: 'b1@example.test', address: '', profilePhoto: null, appointmentReminders: true,
      bookingChanges: true, role: 'barber', shopName: 'Test Salon', title: '', about: '', specialties: '',
      acceptingClients: true, services: ['haircut', 'hair_wash'], approvalStatus: 'approved' };
    // Same keys as the shop listing.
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
    const b1 = user('b1');
    const c1 = user('c1');

    // ---- Barber profile ----
    const saveProfile = prices => setDoc(doc(b1, 'users', 'b1'), prices === undefined ? barber : { ...barber, prices });
    await assertSucceeds(saveProfile(undefined));
    await assertSucceeds(saveProfile({}));
    await assertSucceeds(saveProfile({ haircut: 800, hair_wash: 50, colouring: 20000 }));
    console.log('PASS: barber saves own prices (and profiles without prices still save)');

    await deny(saveProfile({ haircut: 49 }));
    await deny(saveProfile({ haircut: 20001 }));
    await deny(saveProfile({ haircut: 500.5 }));
    await deny(saveProfile({ haircut: '500' }));
    await deny(saveProfile({ massage: 500 }));
    await deny(saveProfile([500]));
    console.log('PASS: prices under Rs. 50, over Rs. 20,000, decimals, text, unknown services and lists are refused');

    // ---- Shop listing ----
    const saveShop = (prices, startingPrice, services = shop.services) =>
      setDoc(doc(b1, 'shops', 'b1'), { ...shop, services, startingPrice, ...(prices ? { prices } : {}) });
    await assertSucceeds(saveShop(undefined, 200));
    await deny(saveShop(undefined, 500));
    console.log('PASS: listing without prices still uses catalog starting price');

    await assertSucceeds(saveShop({ haircut: 800, hair_wash: 300 }, 300));
    await assertSucceeds(saveShop({ haircut: 150 }, 150));
    await deny(saveShop({ haircut: 800, hair_wash: 300 }, 200));
    await deny(saveShop({ haircut: 800, hair_wash: 300 }, 250));
    await deny(saveShop({ haircut: 800, hair_wash: 300 }, 800));
    await deny(saveShop({ haircut: 800, beard: 60 }, 60));
    await assertSucceeds(saveShop({ haircut: 800 }, null, []));
    await deny(saveShop({ haircut: 800 }, 800, []));
    await deny(saveShop({ haircut: 10 }, 10));
    console.log('PASS: starting price must be the cheapest offered service at the barber\'s prices');

    // ---- Bookings use the shop's prices ----
    const payload = (start, price, id) => ({ customerId: 'c1', customerName: 'c1', customerPhone: '',
      barberId: 'b1', barberName: shop.barberName, shopName: shop.shopName,
      serviceIds: ['haircut', 'hair_wash'], service: 'Haircut, Hair wash', price, durationMinutes: 45,
      date, day: Timestamp.fromMillis(dayMs), startMinute: start,
      startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + 45) * 60000,
      reservedUntil: dayMs - 20700000 + (start + 60) * 60000, blocks: [start / 30, start / 30 + 1],
      status: 'confirmed', notes: '', createdAt: serverTimestamp() });
    const reserve = (start, price, id) => runTransaction(c1, async tx => {
      const ref = doc(c1, 'bookingDays', 'b1', 'dates', date);
      const occupied = (await tx.get(ref)).data()?.occupied ?? [];
      const data = payload(start, price, id);
      tx.set(ref, { occupied: [...occupied, ...data.blocks], lastBookingId: id });
      tx.set(doc(c1, 'bookings', id), data);
    });

    // No prices: catalog total 500 + 200.
    await assertSucceeds(saveShop(undefined, 200));
    await deny(reserve(600, 1100, 'A'.repeat(20)));
    await assertSucceeds(reserve(600, 700, 'A'.repeat(20)));
    console.log('PASS: shop without prices books at catalog prices (Rs. 700)');

    // Custom haircut 800, hair wash uses catalog 200: total 1000.
    await assertSucceeds(saveShop({ haircut: 800 }, 200));
    await deny(reserve(660, 700, 'B'.repeat(20)));
    await deny(reserve(660, 1100, 'B'.repeat(20)));
    await assertSucceeds(reserve(660, 1000, 'B'.repeat(20)));
    console.log('PASS: booking must use the barber\'s price (Rs. 800 + catalog Rs. 200 = Rs. 1,000)');

    // Booking A was made at Rs. 700 before the price change. Moving it to
    // another time keeps the price it was booked at.
    const { writeBatch } = require('firebase/firestore');
    const moveA = price => {
      const start = 720;
      const batch = writeBatch(c1);
      batch.update(doc(c1, 'bookings', 'A'.repeat(20)), { startMinute: start,
        startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + 45) * 60000,
        reservedUntil: dayMs - 20700000 + (start + 60) * 60000, blocks: [24, 25], price,
        updatedAt: serverTimestamp() });
      batch.update(doc(c1, 'bookingDays', 'b1', 'dates', date), { occupied: [22, 23, 24, 25], lastBookingId: 'A'.repeat(20) });
      return batch.commit();
    };
    await deny(moveA(1000));
    await assertSucceeds(moveA(700));
    console.log('PASS: moving a confirmed booking keeps the price it was booked at (Rs. 700)');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
