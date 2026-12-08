'use strict';

const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { setGlobalOptions } = require('firebase-functions/v2');
const { initializeApp, getApps } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { FieldValue, Timestamp, getFirestore } = require('firebase-admin/firestore');
const { getStorage } = require('firebase-admin/storage');

const REGION = 'southamerica-east1';

setGlobalOptions({ region: REGION });

if (getApps().length === 0) {
  initializeApp();
}

const db = getFirestore();

const CLIENT_SUBCOLLECTIONS = [
  'expenses',
  'receipts',
  'dependents',
  'monthly_checkins',
  'reviews',
];

function assertAuthenticated(request) {
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError('unauthenticated', 'Autenticação necessária.');
  }
  return request.auth.uid;
}

function normalizeInviteCode(rawCode) {
  if (typeof rawCode !== 'string' || rawCode.trim().length === 0) {
    throw new HttpsError('invalid-argument', 'Código de contador inválido.');
  }
  return rawCode.trim().toUpperCase();
}

function requireConsentVersion(rawVersion) {
  if (typeof rawVersion !== 'string' || rawVersion.trim().length === 0) {
    throw new HttpsError(
      'invalid-argument',
      'Versão do consentimento LGPD obrigatória.'
    );
  }
  return rawVersion.trim();
}

function assertAccountantEligible(accountantData) {
  if (!accountantData || accountantData.planStatus !== 'active') {
    throw new HttpsError(
      'failed-precondition',
      'Este contador não está com o plano ativo no momento.',
      { reason: 'inactive_plan' }
    );
  }
}

function assertAccountantCapacity(accountantData) {
  const activeCount = Number(accountantData.activeClientsCount ?? 0);
  const maxClients = Number(accountantData.maxClients ?? 0);
  if (activeCount >= maxClients) {
    throw new HttpsError(
      'failed-precondition',
      'Este escritório atingiu o limite de clientes ativos.',
      { reason: 'capacity_reached' }
    );
  }
}

async function unlinkClientTransaction(uid) {
  return db.runTransaction(async (tx) => {
    const userRef = db.collection('users').doc(uid);
    const userSnap = await tx.get(userRef);
    const previousAccountantId = userSnap.exists
      ? userSnap.data()?.activeAccountantId ?? null
      : null;

    let accRef = null;
    let accSnap = null;
    if (typeof previousAccountantId === 'string' && previousAccountantId.length > 0) {
      accRef = db.collection('accountants').doc(previousAccountantId);
      accSnap = await tx.get(accRef);
    }

    if (accRef && accSnap?.exists) {
      const currentCount = Number(accSnap.data()?.activeClientsCount ?? 0);
      tx.update(accRef, {
        activeClientsCount: Math.max(0, currentCount - 1),
      });
    }

    if (userSnap.exists) {
      tx.update(userRef, {
        activeAccountantId: null,
        updatedAt: FieldValue.serverTimestamp(),
      });
    }

    return {
      unlinked: true,
      previousAccountantId:
        typeof previousAccountantId === 'string' ? previousAccountantId : null,
    };
  });
}

exports.validateInviteCode = onCall({ region: REGION }, async (request) => {
  const code = normalizeInviteCode(request.data?.code);

  const inviteSnap = await db.collection('accountantInvites').doc(code).get();
  if (!inviteSnap.exists || inviteSnap.data()?.active !== true) {
    throw new HttpsError('not-found', 'Código de contador não encontrado.');
  }

  const inviteData = inviteSnap.data();
  const accountantId = inviteData?.accountantId;
  if (typeof accountantId !== 'string' || accountantId.trim().length === 0) {
    throw new HttpsError('not-found', 'Código de contador não encontrado.');
  }

  const accSnap = await db.collection('accountants').doc(accountantId).get();
  if (!accSnap.exists) {
    throw new HttpsError('not-found', 'Código de contador não encontrado.');
  }

  const accData = accSnap.data();
  assertAccountantEligible(accData);
  assertAccountantCapacity(accData);

  return {
    accountantId,
    displayName: accData.displayName ?? inviteData.displayName ?? '',
    crc: accData.crc ?? inviteData.crc ?? '',
  };
});

exports.linkAccountant = onCall({ region: REGION }, async (request) => {
  const uid = assertAuthenticated(request);
  const code = normalizeInviteCode(request.data?.code);
  const consentVersion = requireConsentVersion(request.data?.consentVersion);

  return db.runTransaction(async (tx) => {
    const inviteRef = db.collection('accountantInvites').doc(code);
    const inviteSnap = await tx.get(inviteRef);
    if (!inviteSnap.exists || inviteSnap.data()?.active !== true) {
      throw new HttpsError('not-found', 'Código de contador não encontrado.');
    }

    const inviteData = inviteSnap.data();
    const targetAccId = inviteData?.accountantId;
    if (typeof targetAccId !== 'string' || targetAccId.trim().length === 0) {
      throw new HttpsError('not-found', 'Código de contador não encontrado.');
    }

    const targetAccRef = db.collection('accountants').doc(targetAccId);
    const targetAccSnap = await tx.get(targetAccRef);
    if (!targetAccSnap.exists) {
      throw new HttpsError('not-found', 'Código de contador não encontrado.');
    }

    const targetAcc = targetAccSnap.data();
    assertAccountantEligible(targetAcc);

    const userRef = db.collection('users').doc(uid);
    const userSnap = await tx.get(userRef);
    const prevAccId = userSnap.exists
      ? userSnap.data()?.activeAccountantId ?? null
      : null;

    const isSameAccountant = prevAccId === targetAccId;
    if (!isSameAccountant) {
      assertAccountantCapacity(targetAcc);
    }

    let prevAccRef = null;
    let prevAccSnap = null;
    if (
      typeof prevAccId === 'string' &&
      prevAccId.length > 0 &&
      prevAccId !== targetAccId
    ) {
      prevAccRef = db.collection('accountants').doc(prevAccId);
      prevAccSnap = await tx.get(prevAccRef);
    }

    const now = Timestamp.now();

    if (prevAccRef && prevAccSnap?.exists) {
      const prevCount = Number(prevAccSnap.data()?.activeClientsCount ?? 0);
      tx.update(prevAccRef, {
        activeClientsCount: Math.max(0, prevCount - 1),
      });
    }

    if (!isSameAccountant) {
      const targetActiveCount = Number(targetAcc.activeClientsCount ?? 0);
      tx.update(targetAccRef, {
        activeClientsCount: targetActiveCount + 1,
      });
    }

    tx.set(
      userRef,
      {
        activeAccountantId: targetAccId,
        linkedAt: now,
        consentVersion,
        consentAcceptedAt: now,
        updatedAt: now,
      },
      { merge: true }
    );

    const isoNow = now.toDate().toISOString();
    return {
      activeAccountantId: targetAccId,
      displayName: targetAcc.displayName ?? inviteData.displayName ?? '',
      crc: targetAcc.crc ?? inviteData.crc ?? '',
      consentVersion,
      linkedAt: isoNow,
      consentAcceptedAt: isoNow,
    };
  });
});

exports.unlinkAccountant = onCall({ region: REGION }, async (request) => {
  const uid = assertAuthenticated(request);
  return unlinkClientTransaction(uid);
});

async function deleteClientStorageReceipts(uid) {
  const prefix = `users/${uid}/receipts/`;
  let config = {};
  try {
    config = JSON.parse(process.env.FIREBASE_CONFIG || '{}');
  } catch {
    config = {};
  }

  const projectId =
    config.projectId ||
    process.env.GCLOUD_PROJECT ||
    process.env.GOOGLE_CLOUD_PROJECT;

  const bucketNames = new Set();
  if (typeof config.storageBucket === 'string' && config.storageBucket.length > 0) {
    bucketNames.add(config.storageBucket);
  }
  if (process.env.FUNCTIONS_EMULATOR === 'true' && projectId) {
    bucketNames.add(`${projectId}.firebasestorage.app`);
    bucketNames.add(`${projectId}.appspot.com`);
  }

  if (bucketNames.size === 0) {
    const defaultBucket = getStorage().bucket();
    if (defaultBucket && defaultBucket.name) {
      bucketNames.add(defaultBucket.name);
    }
  }

  for (const bucketName of bucketNames) {
    await getStorage().bucket(bucketName).deleteFiles({ prefix, force: true });
  }
}

exports.deleteClientAccount = onCall({ region: REGION }, async (request) => {
  const uid = assertAuthenticated(request);

  await unlinkClientTransaction(uid);

  const userRef = db.collection('users').doc(uid);
  for (const subcollection of CLIENT_SUBCOLLECTIONS) {
    await db.recursiveDelete(userRef.collection(subcollection));
  }
  await db.recursiveDelete(userRef);

  await deleteClientStorageReceipts(uid);

  try {
    await getAuth().deleteUser(uid);
  } catch (err) {
    if (err?.code !== 'auth/user-not-found') {
      throw err;
    }
  }

  return {
    deleted: true,
    uid,
  };
});
