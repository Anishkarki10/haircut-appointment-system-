// Salon walk-ins: the salon books its own free chair for someone who walks
// in. The salon is the booking's owner (customerId == barberId) and sets
// walkIn: true. Name and phone are free text. A walk-in may start in the
// half hour already running. Runs only against the local Firestore emulator.
//
// firebase emulators:exec --only firestore --project demo-kapaltime-walkin \
//   --config firebase.local.json "node tool/salon_walkin_rules_test.cjs"
const fs = require('node:fs');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDocs, updateDoc, query, where, collection, runTransaction, serverTimestamp, Timestamp } =
  require('firebase/firestore');

async function main() {
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator at 127.0.0.1:8080.');
  }
  const rules = fs.readFileSync('firestore.rules', 'utf8');
  const env = await initializeTestEnvironment({ projectId: 'demo-kapaltime-walkin', firestore: { rules } });
  async function deny(promise) {
    let error;
    await assertFails(promise.catch(e => { error = e; throw e; }));
    assert.ok(!/maximum of 1000 expressions/i.test(error?.message || ''), error?.message);
  }
  try {
    await env.clearFirestore();
    // Nepal time: today and tomorrow as 'yyyy-MM-dd', with their midnight in ms.
    const local = new Date(Date.now() + 20700000);
    const todayMs = Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate());
    const tomorrowMs = todayMs + 86400000;
    const key = ms => new Date(ms).toISOString().slice(0, 10);
    const nowMinute = local.getUTCHours() * 60 + local.getUTCMinutes();
    const weekdays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

    const salon = (id, services) => ({ id, firstName: 'Test', lastName: 'Salon', name: 'Test Salon', contact: '',
      email: `${id}@example.test`, address: '', profilePhoto: null, appointmentReminders: true,
      bookingChanges: true, role: 'barber', shopName: `Salon ${id}`, title: '', about: '', specialties: '',
      acceptingClients: true, services, approvalStatus: 'approved' });
    const shop = id => ({ barberId: id, barberName: 'Test Salon', shopName: `Salon ${id}`, title: '', specialties: '',
      acceptingClients: true, address: 'Boudha', latitude: 27.7, longitude: 85.3,
      services: ['haircut', 'beard'], startingPrice: 250 });
    // Open all day so "the half hour running now" is always inside hours.
    const schedule = id => ({ barberId: id, weeklyHours: Object.fromEntries(weekdays.map(d => [d, { open: 0, close: 1440 }])),
      breaks: [], daysOff: [], blockedBlocks: Object.fromEntries(weekdays.map(d => [d, []])),
      teamSize: 1, dayBarbers: {}, staffChanges: {} });
    await env.withSecurityRulesDisabled(async ctx => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'users', 'c1'), { name: 'Customer One', contact: '+9779800000001', role: 'customer', approvalStatus: 'approved' });
      for (const id of ['s1', 's2']) {
        await setDoc(doc(db, 'users', id), salon(id, ['haircut', 'beard']));
        await setDoc(doc(db, 'shops', id), shop(id));
        await setDoc(doc(db, 'schedules', id), schedule(id));
      }
    });
    const user = uid => env.authenticatedContext(uid, { email_verified: true, email: `${uid}@example.test` }).firestore();
    const s1 = user('s1');
    const s2 = user('s2');
    const c1 = user('c1');

    // A haircut (30 min, Rs. 500) on the given day at [start] minutes.
    const booking = (dayMs, start, extra = {}) => ({ customerId: 's1', customerName: 'Walk-in', customerPhone: '',
      barberId: 's1', barberName: 'Test Salon', shopName: 'Salon s1',
      serviceIds: ['haircut'], service: 'Haircut', price: 500, durationMinutes: 30,
      date: key(dayMs), day: Timestamp.fromMillis(dayMs), startMinute: start,
      startTime: dayMs - 20700000 + start * 60000, endTime: dayMs - 20700000 + (start + 30) * 60000,
      reservedUntil: dayMs - 20700000 + (start + 30) * 60000, blocks: [start / 30],
      status: 'confirmed', notes: '', createdAt: serverTimestamp(), chair: 0, walkIn: true, ...extra });
    // The booking and its chair lock are saved together, like the app does.
    const reserve = (db, id, data) => runTransaction(db, async tx => {
      const ref = doc(db, 'bookingDays', data.barberId, 'dates', data.date);
      const occupied = (await tx.get(ref)).data()?.occupied ?? [];
      tx.set(ref, { occupied: [...occupied, ...data.blocks], lastBookingId: id });
      tx.set(doc(db, 'bookings', id), data);
    });
    let n = 0;
    const nextId = () => String.fromCharCode(65 + n++).repeat(20);

    // ---- Walk-ins the salon may add ----
    await assertSucceeds(reserve(s1, nextId(), booking(tomorrowMs, 600)));
    await assertSucceeds(reserve(s1, nextId(), booking(tomorrowMs, 660,
      { customerName: 'Hari Thapa', customerPhone: '+9779841234567', serviceIds: ['haircut', 'beard'],
        service: 'Haircut, Beard trim', price: 750, durationMinutes: 45,
        endTime: tomorrowMs - 20700000 + 705 * 60000, reservedUntil: tomorrowMs - 20700000 + 720 * 60000,
        blocks: [22, 23] })));
    console.log('PASS: salon adds walk-ins, with or without a name and phone');

    const nowSlot = Math.floor(nowMinute / 30) * 30;
    const nowId = nextId();
    await assertSucceeds(reserve(s1, nowId, booking(todayMs, nowSlot)));
    console.log('PASS: a walk-in may start in the half hour already running');

    const rows = await getDocs(query(collection(s1, 'bookings'), where('barberId', '==', 's1')));
    assert.equal(rows.size, 3);
    await assertSucceeds(updateDoc(doc(s1, 'bookings', nowId), { status: 'completed' }));
    console.log('PASS: the salon sees its walk-ins and can mark one completed');

    await deny(setDoc(doc(s1, 'verifiedReviews', nowId),
      { barberId: 's1', rating: 5, comment: 'Great!', createdAt: serverTimestamp() }));
    console.log('PASS: a salon cannot review itself through a completed walk-in');

    // ---- Walk-ins that are refused ----
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 600)));
    console.log('PASS: a walk-in cannot take a chair that is already booked');

    if (nowSlot >= 60) {
      await deny(reserve(s1, nextId(), booking(todayMs, nowSlot - 60)));
      console.log('PASS: a walk-in cannot start in a half hour that has already ended');
    }
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { customerName: '' })));
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { customerName: 'x'.repeat(61) })));
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { customerPhone: '1'.repeat(21) })));
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { customerName: 5 })));
    console.log('PASS: walk-in name must be 1-60 characters and phone at most 20');

    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { price: 300 })));
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { serviceIds: ['colouring'], service: 'Colouring' })));
    console.log('PASS: walk-ins use the salon\'s real services and prices');

    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { walkIn: 'yes' })));
    await deny(reserve(s1, nextId(), booking(tomorrowMs, 720, { walkIn: false })));
    console.log('PASS: walkIn must be true, and a salon cannot book as a normal customer');

    await deny(reserve(s2, nextId(), booking(tomorrowMs, 720, { customerId: 's2' })));
    await deny(reserve(s2, nextId(), booking(tomorrowMs, 720)));
    console.log('PASS: another salon cannot add walk-ins to this salon');

    await deny(reserve(c1, nextId(), booking(tomorrowMs, 720, { customerId: 'c1' })));
    await deny(reserve(c1, nextId(), booking(tomorrowMs, 720, { customerId: 'c1', customerName: 'Customer One',
      customerPhone: '+9779800000001' })));
    console.log('PASS: a customer cannot mark their own booking as a walk-in');

    // ---- Customers keep the old rules ----
    const customer = extra => booking(tomorrowMs, 720, { customerId: 'c1', customerName: 'Customer One',
      customerPhone: '+9779800000001', walkIn: undefined, ...extra });
    const withoutWalkIn = data => { const copy = { ...data }; delete copy.walkIn; return copy; };
    if (nowSlot + 30 < 1440) {
      await deny(reserve(c1, nextId(), withoutWalkIn(booking(todayMs, nowSlot, { customerId: 'c1',
        customerName: 'Customer One', customerPhone: '+9779800000001' }))));
      console.log('PASS: customers still cannot book a half hour that has already started');
    }
    await assertSucceeds(reserve(c1, nextId(), withoutWalkIn(customer({}))));
    console.log('PASS: a normal customer booking still works');

    // A customer's completed visit can still be reviewed.
    await env.withSecurityRulesDisabled(async ctx => {
      await setDoc(doc(ctx.firestore(), 'bookings', 'R'.repeat(20)),
        { ...withoutWalkIn(customer({})), status: 'completed', createdAt: Timestamp.now() });
    });
    await assertSucceeds(setDoc(doc(c1, 'verifiedReviews', 'R'.repeat(20)),
      { barberId: 's1', rating: 4, comment: 'Nice cut', createdAt: serverTimestamp() }));
    console.log('PASS: customers can still review their completed visits');
  } finally {
    await env.cleanup();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
