import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  setDoc,
  setLogLevel,
  Timestamp,
  updateDoc,
} from 'firebase/firestore';
import { getBytes, ref, uploadBytes } from 'firebase/storage';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const firebaseRoot = path.resolve(__dirname, '..');

const PROJECT_ID = 'demo-deduzai-dev';
const TEN_MB = 10 * 1024 * 1024;
const TWENTY_MB = 20 * 1024 * 1024;

let testEnv;

function clientContext(uid) {
  return testEnv.authenticatedContext(uid);
}

function accountantContext(uid, accountantId) {
  return testEnv.authenticatedContext(uid, { accountantId });
}

async function seedFixture({
  clientUid = 'client_1',
  activeAccountantId = 'acc_silva',
  withStorageReceipt = false,
} = {}) {
  await testEnv.withSecurityRulesDisabled(async (adminCtx) => {
    const adminDb = adminCtx.firestore();
    const now = Timestamp.fromDate(new Date('2026-03-10T12:00:00Z'));

    await setDoc(doc(adminDb, 'config/fiscalYears'), {
      years: { '2026': { educationCapInCents: 356150, isProvisional: true } },
      updatedAt: now,
    });
    await setDoc(doc(adminDb, 'config/fiscalYears/years/2026'), {
      educationCapInCents: 356150,
      pgblRatePercent: 12,
      dependentDeductionInCents: 227508,
      simplifiedDiscountRatePercent: 20,
      simplifiedDiscountCapInCents: 1675434,
      isProvisional: true,
      brackets: [{ upperLimitInCents: 2846720, ratePercent: 0, deductionInCents: 0 }],
      updatedAt: now,
    });

    await setDoc(doc(adminDb, 'accountants/acc_silva'), {
      displayName: 'Silva Contabilidade',
      crc: 'CRC-SP 123456/O-0',
      inviteCode: 'DEDUZ-SILVA',
      planStatus: 'active',
      maxClients: 50,
      activeClientsCount: 1,
    });

    await setDoc(doc(adminDb, 'accountants/acc_other'), {
      displayName: 'Outro Escritório',
      crc: 'CRC-RJ 654321/O-1',
      inviteCode: 'DEDUZ-OUTRO',
      planStatus: 'active',
      maxClients: 20,
      activeClientsCount: 1,
    });

    await setDoc(doc(adminDb, 'accountantInvites/DEDUZ-SILVA'), {
      accountantId: 'acc_silva',
      active: true,
      displayName: 'Silva Contabilidade',
      crc: 'CRC-SP 123456/O-0',
    });

    await setDoc(doc(adminDb, `users/${clientUid}`), {
      activeAccountantId,
      linkedAt: activeAccountantId ? now : null,
      consentVersion: activeAccountantId ? '2026-01' : null,
      consentAcceptedAt: activeAccountantId ? now : null,
      updatedAt: now,
      taxProfile: { grossIncomeByYear: { '2026': 12000000 } },
    });

    await setDoc(doc(adminDb, `users/${clientUid}/expenses/exp_1`), {
      date: now,
      fiscalYear: 2026,
      category: 'saude',
      amountInCents: 35000,
      description: 'Consulta médica',
      beneficiario: 'Clínica Vida',
      cnpj: '12345678000199',
      dependentId: null,
      origem: 'MANUAL',
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    });

    await setDoc(doc(adminDb, `users/${clientUid}/receipts/rec_1`), {
      expenseId: 'exp_1',
      storagePath: `users/${clientUid}/receipts/rec_1.jpg`,
      mimeType: 'image/jpeg',
      sizeBytes: 1024,
      sha256: 'abc123',
      ocrStatus: 'success',
      createdAt: now,
    });

    await setDoc(doc(adminDb, `users/${clientUid}/dependents/dep_1`), {
      name: 'Maria Silva',
      relationship: 'FILHO',
      birthDate: Timestamp.fromDate(new Date('2016-05-01T00:00:00Z')),
      createdAt: now,
      updatedAt: now,
      deletedAt: null,
    });

    await setDoc(doc(adminDb, `users/${clientUid}/monthly_checkins/2026-03`), {
      year: 2026,
      month: 3,
      outcome: 'completed',
      completedAt: now,
      updatedAt: now,
    });

    await setDoc(doc(adminDb, `users/${clientUid}/reviews/exp_1`), {
      accountantId: activeAccountantId ?? 'acc_silva',
      status: 'pending',
      note: null,
      suggestedCategory: null,
      updatedAt: now,
    });

    if (withStorageReceipt) {
      const adminStorage = adminCtx.storage();
      await uploadBytes(
        ref(adminStorage, `users/${clientUid}/receipts/rec_1.jpg`),
        new Uint8Array([1, 2, 3, 4]),
        { contentType: 'image/jpeg' }
      );
    }
  });
}

before(async () => {
  setLogLevel('error');

  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: readFileSync(path.join(firebaseRoot, 'firestore.rules'), 'utf8'),
    },
    storage: {
      rules: readFileSync(path.join(firebaseRoot, 'storage.rules'), 'utf8'),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.clearStorage();
});

after(async () => {
  await testEnv?.cleanup();
});

describe('Public config & accountant metadata rules', () => {
  it('allows public reads and blocks client writes on fiscalYears config', async () => {
    await seedFixture();
    const unauthDb = testEnv.unauthenticatedContext().firestore();
    const clientDb = clientContext('client_1').firestore();

    await assertSucceeds(getDoc(doc(unauthDb, 'config/fiscalYears')));
    await assertSucceeds(getDoc(doc(unauthDb, 'config/fiscalYears/years/2026')));
    await assertFails(
      setDoc(doc(clientDb, 'config/fiscalYears/years/2026'), {
        educationCapInCents: 999999,
      })
    );
  });

  it('restricts accountants/{accountantId} read to owning accountant claim and denies accountantInvites', async () => {
    await seedFixture();
    const accSilvaDb = accountantContext('uid_acc_1', 'acc_silva').firestore();
    const accOtherDb = accountantContext('uid_acc_2', 'acc_other').firestore();
    const clientDb = clientContext('client_1').firestore();

    await assertSucceeds(getDoc(doc(accSilvaDb, 'accountants/acc_silva')));
    await assertFails(getDoc(doc(accOtherDb, 'accountants/acc_silva')));
    await assertFails(getDoc(doc(clientDb, 'accountants/acc_silva')));
    await assertFails(
      updateDoc(doc(accSilvaDb, 'accountants/acc_silva'), { maxClients: 999 })
    );

    await assertFails(getDoc(doc(accSilvaDb, 'accountantInvites/DEDUZ-SILVA')));
    await assertFails(getDoc(doc(clientDb, 'accountantInvites/DEDUZ-SILVA')));
  });
});

describe('1. Cross-accountant isolation (Firestore & Storage)', () => {
  it('allows active accountant to read client docs & receipts and denies other/unlinked accountants', async () => {
    await seedFixture({
      clientUid: 'client_1',
      activeAccountantId: 'acc_silva',
      withStorageReceipt: true,
    });
    await seedFixture({
      clientUid: 'client_unlinked',
      activeAccountantId: null,
      withStorageReceipt: true,
    });

    const accSilva = accountantContext('uid_acc_1', 'acc_silva');
    const accOther = accountantContext('uid_acc_2', 'acc_other');
    const otherClient = clientContext('client_2');

    const silvaDb = accSilva.firestore();
    const otherDb = accOther.firestore();
    const otherClientDb = otherClient.firestore();

    // Active accountant reads all client_1 Firestore resources
    await assertSucceeds(getDoc(doc(silvaDb, 'users/client_1')));
    await assertSucceeds(getDoc(doc(silvaDb, 'users/client_1/expenses/exp_1')));
    await assertSucceeds(getDoc(doc(silvaDb, 'users/client_1/receipts/rec_1')));
    await assertSucceeds(getDoc(doc(silvaDb, 'users/client_1/dependents/dep_1')));
    await assertSucceeds(
      getDoc(doc(silvaDb, 'users/client_1/monthly_checkins/2026-03'))
    );
    await assertSucceeds(getDoc(doc(silvaDb, 'users/client_1/reviews/exp_1')));

    // Active accountant reads client_1 Storage receipt
    await assertSucceeds(
      getBytes(ref(accSilva.storage(), 'users/client_1/receipts/rec_1.jpg'))
    );

    // Wrong accountant is denied across all client_1 Firestore & Storage paths
    await assertFails(getDoc(doc(otherDb, 'users/client_1')));
    await assertFails(getDoc(doc(otherDb, 'users/client_1/expenses/exp_1')));
    await assertFails(getDoc(doc(otherDb, 'users/client_1/receipts/rec_1')));
    await assertFails(getDoc(doc(otherDb, 'users/client_1/dependents/dep_1')));
    await assertFails(
      getDoc(doc(otherDb, 'users/client_1/monthly_checkins/2026-03'))
    );
    await assertFails(getDoc(doc(otherDb, 'users/client_1/reviews/exp_1')));
    await assertFails(
      getBytes(ref(accOther.storage(), 'users/client_1/receipts/rec_1.jpg'))
    );

    // Accountant is denied access to unlinked user's docs & receipts
    await assertFails(getDoc(doc(silvaDb, 'users/client_unlinked')));
    await assertFails(
      getDoc(doc(silvaDb, 'users/client_unlinked/expenses/exp_1'))
    );
    await assertFails(
      getBytes(ref(accSilva.storage(), 'users/client_unlinked/receipts/rec_1.jpg'))
    );

    // Another taxpayer cannot read client_1 docs or receipts
    await assertFails(getDoc(doc(otherClientDb, 'users/client_1')));
    await assertFails(getDoc(doc(otherClientDb, 'users/client_1/expenses/exp_1')));
    await assertFails(
      getBytes(ref(otherClient.storage(), 'users/client_1/receipts/rec_1.jpg'))
    );
  });

  it('revokes prior accountant read access immediately when activeAccountantId changes or becomes null', async () => {
    await seedFixture({
      clientUid: 'client_1',
      activeAccountantId: 'acc_silva',
      withStorageReceipt: true,
    });

    const accSilva = accountantContext('uid_acc_1', 'acc_silva');
    const accOther = accountantContext('uid_acc_2', 'acc_other');

    // Switch accountant server-side to acc_other
    await testEnv.withSecurityRulesDisabled(async (adminCtx) => {
      await updateDoc(doc(adminCtx.firestore(), 'users/client_1'), {
        activeAccountantId: 'acc_other',
      });
    });

    await assertFails(getDoc(doc(accSilva.firestore(), 'users/client_1')));
    await assertFails(
      getDoc(doc(accSilva.firestore(), 'users/client_1/expenses/exp_1'))
    );
    await assertFails(
      getBytes(ref(accSilva.storage(), 'users/client_1/receipts/rec_1.jpg'))
    );

    await assertSucceeds(getDoc(doc(accOther.firestore(), 'users/client_1')));
    await assertSucceeds(
      getDoc(doc(accOther.firestore(), 'users/client_1/expenses/exp_1'))
    );
    await assertSucceeds(
      getBytes(ref(accOther.storage(), 'users/client_1/receipts/rec_1.jpg'))
    );

    // Unlink completely (activeAccountantId = null)
    await testEnv.withSecurityRulesDisabled(async (adminCtx) => {
      await updateDoc(doc(adminCtx.firestore(), 'users/client_1'), {
        activeAccountantId: null,
      });
    });

    await assertFails(getDoc(doc(accOther.firestore(), 'users/client_1')));
    await assertFails(
      getBytes(ref(accOther.storage(), 'users/client_1/receipts/rec_1.jpg'))
    );
  });
});

describe('2. Client-only fiscal writes & tampering prevention', () => {
  it('allows owner to create/update taxProfile & updatedAt but blocks tampering with link/consent fields', async () => {
    const clientDb = clientContext('client_new').firestore();
    const now = Timestamp.fromDate(new Date('2026-03-11T10:00:00Z'));

    // Tampering on create is rejected
    await assertFails(
      setDoc(doc(clientDb, 'users/client_new'), {
        activeAccountantId: 'acc_silva',
        taxProfile: { grossIncomeByYear: { '2026': 10000000 } },
        updatedAt: now,
      })
    );
    await assertFails(
      setDoc(doc(clientDb, 'users/client_new'), {
        consentVersion: '2026-01',
        consentAcceptedAt: now,
        linkedAt: now,
        updatedAt: now,
      })
    );

    // Valid owner create with only taxProfile and updatedAt succeeds
    await assertSucceeds(
      setDoc(doc(clientDb, 'users/client_new'), {
        taxProfile: { grossIncomeByYear: { '2026': 12000000 } },
        updatedAt: now,
      })
    );

    // Seed linked user document and verify owner can update taxProfile but NOT link/consent fields
    await seedFixture({ clientUid: 'client_1', activeAccountantId: 'acc_silva' });
    const linkedClientDb = clientContext('client_1').firestore();

    await assertSucceeds(
      updateDoc(doc(linkedClientDb, 'users/client_1'), {
        taxProfile: { grossIncomeByYear: { '2026': 15000000 } },
        updatedAt: now,
      })
    );

    await assertFails(
      updateDoc(doc(linkedClientDb, 'users/client_1'), {
        activeAccountantId: 'acc_other',
      })
    );
    await assertFails(
      updateDoc(doc(linkedClientDb, 'users/client_1'), {
        activeAccountantId: null,
      })
    );
    await assertFails(
      updateDoc(doc(linkedClientDb, 'users/client_1'), {
        consentVersion: 'tampered',
      })
    );
    await assertFails(
      updateDoc(doc(linkedClientDb, 'users/client_1'), {
        consentAcceptedAt: now,
      })
    );
    await assertFails(
      updateDoc(doc(linkedClientDb, 'users/client_1'), {
        linkedAt: now,
      })
    );
    await assertFails(deleteDoc(doc(linkedClientDb, 'users/client_1')));
  });

  it('allows owner writes to fiscal subcollections and blocks accountant mutations on taxpayer records', async () => {
    await seedFixture({ clientUid: 'client_1', activeAccountantId: 'acc_silva' });
    const clientDb = clientContext('client_1').firestore();
    const accSilva = accountantContext('uid_acc_1', 'acc_silva');
    const silvaDb = accSilva.firestore();
    const now = Timestamp.fromDate(new Date('2026-03-11T10:00:00Z'));

    // Owner writes succeed
    await assertSucceeds(
      setDoc(doc(clientDb, 'users/client_1/expenses/exp_2'), {
        date: now,
        fiscalYear: 2026,
        category: 'educacao',
        amountInCents: 20000,
        description: 'Mensalidade escolar',
        beneficiario: 'Escola ABC',
        cnpj: null,
        dependentId: 'dep_1',
        origem: 'MANUAL',
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
      })
    );
    await assertSucceeds(
      setDoc(doc(clientDb, 'users/client_1/receipts/rec_2'), {
        expenseId: 'exp_2',
        storagePath: 'users/client_1/receipts/rec_2.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 2048,
        sha256: 'def456',
        ocrStatus: null,
        createdAt: now,
      })
    );
    await assertSucceeds(
      setDoc(doc(clientDb, 'users/client_1/dependents/dep_2'), {
        name: 'João Silva',
        relationship: 'FILHO',
        birthDate: now,
        createdAt: now,
        updatedAt: now,
        deletedAt: null,
      })
    );
    await assertSucceeds(
      setDoc(doc(clientDb, 'users/client_1/monthly_checkins/2026-04'), {
        year: 2026,
        month: 4,
        outcome: 'no_expenses',
        completedAt: now,
        updatedAt: now,
      })
    );

    // Accountant cannot create/update/delete taxpayer-owned subcollections or root doc
    await assertFails(
      updateDoc(doc(silvaDb, 'users/client_1'), {
        taxProfile: { grossIncomeByYear: { '2026': 1 } },
      })
    );
    await assertFails(
      updateDoc(doc(silvaDb, 'users/client_1/expenses/exp_1'), {
        amountInCents: 1,
      })
    );
    await assertFails(
      setDoc(doc(silvaDb, 'users/client_1/expenses/exp_forged'), {
        amountInCents: 1,
      })
    );
    await assertFails(deleteDoc(doc(silvaDb, 'users/client_1/expenses/exp_1')));
    await assertFails(
      updateDoc(doc(silvaDb, 'users/client_1/receipts/rec_1'), { sizeBytes: 1 })
    );
    await assertFails(
      updateDoc(doc(silvaDb, 'users/client_1/dependents/dep_1'), { name: 'Hack' })
    );
    await assertFails(
      updateDoc(doc(silvaDb, 'users/client_1/monthly_checkins/2026-03'), {
        outcome: 'no_expenses',
      })
    );

    // Accountant cannot upload files to client's Storage bucket
    await assertFails(
      uploadBytes(
        ref(accSilva.storage(), 'users/client_1/receipts/from_acc.jpg'),
        new Uint8Array([1, 2, 3]),
        { contentType: 'image/jpeg' }
      )
    );
  });
});

describe('3. Accountant-only reviews writes', () => {
  it('enforces partitioned review ownership, valid accountantId claim, and valid review statuses', async () => {
    await seedFixture({ clientUid: 'client_1', activeAccountantId: 'acc_silva' });
    await seedFixture({ clientUid: 'client_unlinked', activeAccountantId: null });

    const clientDb = clientContext('client_1').firestore();
    const accSilvaDb = accountantContext('uid_acc_1', 'acc_silva').firestore();
    const accOtherDb = accountantContext('uid_acc_2', 'acc_other').firestore();
    const now = Timestamp.fromDate(new Date('2026-03-11T14:00:00Z'));

    // Taxpayer cannot forge or modify a review
    await assertFails(
      setDoc(doc(clientDb, 'users/client_1/reviews/exp_forged'), {
        accountantId: 'acc_silva',
        status: 'approved',
        note: null,
        suggestedCategory: null,
        updatedAt: now,
      })
    );
    await assertFails(
      updateDoc(doc(clientDb, 'users/client_1/reviews/exp_1'), {
        status: 'approved',
      })
    );

    // Wrong accountant cannot write review
    await assertFails(
      setDoc(doc(accOtherDb, 'users/client_1/reviews/exp_1'), {
        accountantId: 'acc_other',
        status: 'approved',
        note: null,
        suggestedCategory: null,
        updatedAt: now,
      })
    );

    // Inactive / unlinked client rejects review writes
    await assertFails(
      setDoc(doc(accSilvaDb, 'users/client_unlinked/reviews/exp_1'), {
        accountantId: 'acc_silva',
        status: 'approved',
        note: null,
        suggestedCategory: null,
        updatedAt: now,
      })
    );

    // Active accountant cannot spoof another accountantId or invalid status
    await assertFails(
      setDoc(doc(accSilvaDb, 'users/client_1/reviews/exp_1'), {
        accountantId: 'acc_other',
        status: 'approved',
        note: null,
        suggestedCategory: null,
        updatedAt: now,
      })
    );
    await assertFails(
      setDoc(doc(accSilvaDb, 'users/client_1/reviews/exp_1'), {
        accountantId: 'acc_silva',
        status: 'unknown_status',
        note: null,
        suggestedCategory: null,
        updatedAt: now,
      })
    );

    // Active accountant creates and updates valid reviews
    await assertSucceeds(
      setDoc(doc(accSilvaDb, 'users/client_1/reviews/exp_new'), {
        accountantId: 'acc_silva',
        status: 'needs_fix',
        note: 'Foto do recibo cortada',
        suggestedCategory: 'saude',
        updatedAt: now,
      })
    );
    await assertSucceeds(
      updateDoc(doc(accSilvaDb, 'users/client_1/reviews/exp_new'), {
        accountantId: 'acc_silva',
        status: 'approved',
        note: null,
        suggestedCategory: null,
        updatedAt: now,
      })
    );

    // Even active accountant cannot delete reviews directly
    await assertFails(deleteDoc(doc(accSilvaDb, 'users/client_1/reviews/exp_new')));

    // Taxpayer can read their reviews
    await assertSucceeds(getDoc(doc(clientDb, 'users/client_1/reviews/exp_new')));
  });
});

describe('4. Storage size & content-type caps', () => {
  it('allows images <= 10 MB and PDFs <= 20 MB for owner, and rejects oversized or invalid MIME uploads', async () => {
    const clientStorage = clientContext('client_1').storage();
    const unauthStorage = testEnv.unauthenticatedContext().storage();

    // Exact 10 MB image allowed
    await assertSucceeds(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/img_exact_10mb.jpg'),
        new Uint8Array(TEN_MB),
        { contentType: 'image/jpeg' }
      )
    );
    await assertSucceeds(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/img_small.png'),
        new Uint8Array(1024),
        { contentType: 'image/png' }
      )
    );

    // 10 MB + 1 byte image rejected
    await assertFails(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/img_too_large.jpg'),
        new Uint8Array(TEN_MB + 1),
        { contentType: 'image/jpeg' }
      )
    );

    // Exact 20 MB PDF allowed
    await assertSucceeds(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/doc_exact_20mb.pdf'),
        new Uint8Array(TWENTY_MB),
        { contentType: 'application/pdf' }
      )
    );

    // 20 MB + 1 byte PDF rejected
    await assertFails(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/doc_too_large.pdf'),
        new Uint8Array(TWENTY_MB + 1),
        { contentType: 'application/pdf' }
      )
    );

    // Invalid MIME types rejected
    await assertFails(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/bad.txt'),
        new Uint8Array(128),
        { contentType: 'text/plain' }
      )
    );
    await assertFails(
      uploadBytes(
        ref(clientStorage, 'users/client_1/receipts/bad.bin'),
        new Uint8Array(128),
        { contentType: 'application/octet-stream' }
      )
    );

    // Unauthenticated upload and read rejected
    await assertFails(
      uploadBytes(
        ref(unauthStorage, 'users/client_1/receipts/unauth.jpg'),
        new Uint8Array(128),
        { contentType: 'image/jpeg' }
      )
    );
    await assertFails(
      getBytes(ref(unauthStorage, 'users/client_1/receipts/img_small.png'))
    );
  });
});
