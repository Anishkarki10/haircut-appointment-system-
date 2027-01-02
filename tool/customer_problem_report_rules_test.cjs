const fs = require('node:fs');

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');

const {
  doc,
  collection,
  collectionGroup,
  setDoc,
  getDocFromServer,
  getDocsFromServer,
  updateDoc,
  deleteDoc,
  serverTimestamp,
  deleteField,
  Timestamp,
} = require('firebase/firestore');

async function main() {
  // Prevent tests from connecting to the real database.
  if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
    throw Error('Run only with the local Firestore emulator.');
  }

  const env = await initializeTestEnvironment({
    projectId: 'demo-kapaltime-us106',
    firestore: {
      rules: fs.readFileSync('firestore.rules', 'utf8'),
    },
  });

  try {
    await env.clearFirestore();

    // Prepare mock customer and barber accounts.
    await env.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();

      await setDoc(doc(db, 'users', 'c1'), {
        role: 'customer',
      });

      await setDoc(doc(db, 'users', 'c2'), {
        role: 'customer',
      });

      await setDoc(doc(db, 'users', 'b1'), {
        role: 'barber',
      });
    });

    const user = (uid, verified = true) =>
      env.authenticatedContext(uid, {
        email_verified: verified,
      }).firestore();

    const customer = user('c1');
    const otherCustomer = user('c2');
    const barber = user('b1');
    const unverified = user('c1', false);

    const anonymous = env.unauthenticatedContext().firestore();

    const admin = env.authenticatedContext('admin1', {
      email_verified: true,
      admin: true,
    }).firestore();

    const reportRef = (db, uid, id) =>
      doc(db, 'users', uid, 'problemReports', id);

    const reportData = (uid) => ({
      customerId: uid,
      category: 'booking',
      description: 'Unable to book an appointment.',
      createdAt: serverTimestamp(),
    });

    // A verified customer can check and create their own report.
    await assertSucceeds(
      getDocFromServer(reportRef(customer, 'c1', 'report1'))
    );

    await assertSucceeds(
      setDoc(
        reportRef(customer, 'c1', 'report1'),
        reportData('c1')
      )
    );

    console.log('PASS: Customer can submit a valid report');

    // Customers cannot submit reports for another account.
    await assertFails(
      setDoc(
        reportRef(otherCustomer, 'c1', 'report2'),
        reportData('c1')
      )
    );

    // Anonymous, unverified and barber accounts are rejected.
    await assertFails(
      setDoc(
        reportRef(anonymous, 'c1', 'report2'),
        reportData('c1')
      )
    );

    await assertFails(
      setDoc(
        reportRef(unverified, 'c1', 'report2'),
        reportData('c1')
      )
    );

    await assertFails(
      setDoc(
        reportRef(barber, 'b1', 'report2'),
        reportData('b1')
      )
    );

    console.log('PASS: Unauthorized submissions rejected');

    // Invalid report data must be rejected.
    for (const invalid of [
      { description: '' },
      { description: 'short' },
      { description: ' '.repeat(20) },
      { description: 'a'.repeat(1001) },
      { category: 'invalid' },
      { customerId: 'c2' },
      { extraField: true },
      { createdAt: 'invalid timestamp' },
    ]) {
      await assertFails(
        setDoc(reportRef(customer, 'c1', 'report2'), {
          ...reportData('c1'),
          ...invalid,
        })
      );
    }

    console.log('PASS: Invalid reports rejected');

    // Reports can only be read by their owner and admins.
    await assertSucceeds(
      getDocFromServer(reportRef(customer, 'c1', 'report1'))
    );

    await assertFails(
      getDocFromServer(reportRef(otherCustomer, 'c1', 'report1'))
    );

    await assertFails(
      getDocsFromServer(
        collection(customer, 'users', 'c1', 'problemReports')
      )
    );

    await assertSucceeds(
      getDocsFromServer(
        collection(admin, 'users', 'c1', 'problemReports')
      )
    );

    console.log('PASS: Report privacy enforced');

    // Customers cannot edit or delete a submitted report.
    await assertFails(
      updateDoc(reportRef(customer, 'c1', 'report1'), {
        description: 'Changed problem description.',
      })
    );

    await assertFails(
      deleteDoc(reportRef(customer, 'c1', 'report1'))
    );

    // The admin panel lists everyone's reports; nobody else can.
    await assertSucceeds(getDocsFromServer(collectionGroup(admin, 'problemReports')));
    await assertFails(getDocsFromServer(collectionGroup(customer, 'problemReports')));
    await assertFails(getDocsFromServer(collectionGroup(barber, 'problemReports')));

    console.log('PASS: Only admins list every report');

    // Admins can mark a report as sorted or open it again, nothing else.
    const report1 = reportRef(admin, 'c1', 'report1');
    await assertFails(updateDoc(reportRef(customer, 'c1', 'report1'), { resolvedAt: serverTimestamp() }));
    await assertFails(updateDoc(report1, { resolvedAt: Timestamp.fromMillis(1700000000000) }));
    await assertFails(updateDoc(report1, { resolvedAt: serverTimestamp(), description: 'Changed by an admin.' }));
    await assertSucceeds(updateDoc(report1, { resolvedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(report1, { resolvedAt: deleteField() }));

    console.log('PASS: Admins mark reports as sorted');

    // Admins can remove reports when necessary.
    await assertSucceeds(
      deleteDoc(reportRef(admin, 'c1', 'report1'))
    );

    console.log('PASS: Report modification permissions enforced');
    console.log('ALL US106 FIRESTORE RULES TESTS PASSED');
  } finally {
    await env.cleanup();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});