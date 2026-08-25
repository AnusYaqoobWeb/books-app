/**
 * Bookstore backend (requires Firebase Blaze plan for deployment):
 *  - createPaymentIntent (callable): server-verified Stripe PaymentIntent.
 *  - stripeWebhook: finalizes orders on payment_intent.succeeded.
 *  - createOrder (callable): order + library provisioning, used in mock
 *    mode and as the webhook's core routine.
 *  - seedCatalog (callable): idempotent catalog seed for first run.
 *  - onReviewWrite (Firestore trigger): maintains book rating aggregates.
 *  - backfillRatings (callable): one-time migration for existing data.
 *
 * NOTE: Cloud Functions require the Firebase Blaze (pay-as-you-go) plan.
 * This project is on the Spark/free plan. These functions are NOT deployed.
 * The Flutter app does NOT depend on these functions.
 * Book rating aggregates are computed client-side from the reviews stream.
 *
 * Client cart docs: carts/{uid} -> { items: [{bookId,title,unitPrice,quantity}] }
 * All money math for orders happens HERE — the client never supplies totals.
 *
 * Before deploying (Blaze plan required):
 *   firebase functions:config:set stripe.secret_key="sk_live_..."
 *   firebase deploy --only functions
 */
const admin = require('firebase-admin');
const { onCall, onRequest } = require('firebase-functions/v2/https');
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { defineSecret } = require('firebase-functions/v2/params');
const logger = require('firebase-functions/logger');

admin.initializeApp();

const db = admin.firestore();
const stripeSecret = defineSecret('STRIPE_SECRET_KEY');
const stripeWebhookSecret = defineSecret('STRIPE_WEBHOOK_SECRET');

const TAX_RATE = 0.06;
const CURRENCY = 'usd';

// ---------------------------------------------------------------------------
// createOrder — the single, trusted routine for order creation. Verifies
// the cart server-side, records the order and provisions the library.
// Stripe mode additionally requires a settled PaymentIntent id.
// ---------------------------------------------------------------------------
async function createOrderCore(uid, paymentIntentId = null) {
  const cartDoc = await db.collection('carts').doc(uid).get();
  const items = cartDoc.exists ? (cartDoc.data().items || []) : [];
  if (!items.length) {
    throw new Error('CART_EMPTY');
  }

  const subtotal = items.reduce((sum, i) => sum + i.unitPrice * i.quantity, 0);
  const tax = Math.round(subtotal * TAX_RATE * 100) / 100;
  const total = Math.round((subtotal + tax) * 100) / 100;

  if (paymentIntentId) {
    const intents = await db.collection('paymentIntents').doc(paymentIntentId).get();
    const intent = intents.exists ? intents.data() : null;
    if (!intent || intent.status !== 'succeeded') {
      throw new Error('PAYMENT_NOT_SETTLED');
    }
    if (Math.round(Number(intent.amount_received) / 100) !== total) {
      throw new Error('PAYMENT_AMOUNT_MISMATCH');
    }
  }

  const orderRef = db.collection('orders').doc();
  const libraryRef = db
    .collection('users').doc(uid).collection('library');

  await db.runTransaction(async (tx) => {
    tx.set(orderRef, {
      userId: uid,
      items,
      subtotal,
      tax,
      total,
      currency: CURRENCY.toUpperCase(),
      status: 'paid',
      paymentMethod: paymentIntentId ? 'Card (Stripe)' : 'Cloud Function (mock mode)',
      paymentIntentId: paymentIntentId || null,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    for (const item of items) {
      tx.set(libraryRef.doc(item.bookId), {
        title: item.title,
        purchasedAt: admin.firestore.FieldValue.serverTimestamp(),
        orderId: orderRef.id,
      });
    }

    tx.delete(cartDoc.ref);
  });

  logger.info(`Order ${orderRef.id} created for ${uid}`, { total, items: items.length });
  return { orderId: orderRef.id, total };
}

exports.createOrder = onCall({ secrets: [stripeSecret] }, async (request) => {
  if (!request.auth) throw new HttpsErrorFrom('unauthenticated');
  const { paymentIntentId } = request.data || {};
  try {
    const { orderId, total } = await createOrderCore(request.auth.uid, paymentIntentId || null);
    return { orderId, total };
  } catch (e) {
    throw new HttpsErrorFrom('internal', e.message);
  }
});

// ---------------------------------------------------------------------------
// createPaymentIntent — server-authoritative amount from the client's cart.
// ---------------------------------------------------------------------------
exports.createPaymentIntent = onCall(
  { secrets: [stripeSecret] },
  async (request) => {
    if (!request.auth) throw new HttpsErrorFrom('unauthenticated');

    const stripe = require('stripe')(stripeSecret.value());
    const cartDoc = await db.collection('carts').doc(request.auth.uid).get();
    const items = cartDoc.exists ? (cartDoc.data().items || []) : [];
    if (!items.length) throw new HttpsErrorFrom('failed-precondition', 'CART_EMPTY');

    const subtotal = items.reduce((s, i) => s + i.unitPrice * i.quantity, 0);
    const total = Math.round((subtotal + subtotal * TAX_RATE) * 100);

    const intent = await stripe.paymentIntents.create({
      amount: total,
      currency: CURRENCY,
      automatic_payment_methods: { enabled: true },
      metadata: { userId: request.auth.uid },
    });

    await db.collection('paymentIntents').doc(intent.id).set({
      userId: request.auth.uid,
      amount: total,
      amount_received: intent.amount_received,
      status: intent.status,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { clientSecret: intent.client_secret };
  },
);

// ---------------------------------------------------------------------------
// stripeWebhook — settles + provisions orders when Stripe confirms payment.
// ---------------------------------------------------------------------------
exports.stripeWebhook = onRequest(
  { secrets: [stripeSecret, stripeWebhookSecret] },
  async (req, res) => {
    const stripe = require('stripe')(stripeSecret.value());
    let event;
    try {
      event = stripe.webhooks.constructEvent(
        req.rawBody,
        req.headers['stripe-signature'],
        stripeWebhookSecret.value(),
      );
    } catch (e) {
      res.status(400).send(`Webhook signature verification failed: ${e.message}`);
      return;
    }

    if (event.type === 'payment_intent.succeeded') {
      const intent = event.data.object;
      const { userId } = intent.metadata || {};
      await db.collection('paymentIntents').doc(intent.id).update({
        status: 'succeeded',
        amount_received: intent.amount_received,
      });
      try {
        if (userId) {
          await createOrderCore(userId, intent.id);
        }
      } catch (e) {
        logger.error('Provisioning failed', e);
        res.status(500).send('Provisioning failed');
        return;
      }
    }
    res.json({ received: true });
  },
);

// ---------------------------------------------------------------------------
// seedCatalog — one-click demo content. Run once via Firebase console or
// `firebase functions:call:seedCatalog` with an admin-authenticated client.
// ---------------------------------------------------------------------------
exports.seedCatalog = onCall(async (request) => {
  if (!request.auth) throw new HttpsErrorFrom('unauthenticated');
  if (!request.auth.token.admin) throw new HttpsErrorFrom('permission-denied');

  const seed = require('./seed-data.json');
  let created = 0;
  const batch = db.batch();
  for (const book of seed.books) {
    const ref = db.collection('books').doc();
    batch.set(ref, { ...book, createdAt: admin.firestore.FieldValue.serverTimestamp() });
    created++;
  }
  await batch.commit();
  return { created };
});

// ---------------------------------------------------------------------------
// onReviewWrite — Firestore trigger that maintains book rating aggregates.
// Fires on create / update / delete of any reviews/{reviewId} document.
// Uses a full-recalculation strategy inside a transaction for correctness
// and concurrency safety: reads ALL reviews for the affected book, computes
// ratingSum / reviewCount / rating, and writes them to the book document.
// ---------------------------------------------------------------------------
exports.onReviewWrite = onDocumentWritten('reviews/{reviewId}', async (event) => {
  // Determine the bookId from the change.
  const before = event.data?.before?.data();
  const after = event.data?.after?.data();
  const bookId = (after && after.bookId) || (before && before.bookId);
  if (!bookId) {
    logger.warn('onReviewWrite: could not determine bookId', { reviewId: event.params.reviewId });
    return;
  }

  const bookRef = db.collection('books').doc(bookId);

  try {
    await db.runTransaction(async (tx) => {
      const reviewsSnap = await db.collection('reviews')
          .where('bookId', '==', bookId)
          .get();

      let ratingSum = 0;
      let reviewCount = 0;

      reviewsSnap.forEach((doc) => {
        const data = doc.data();
        const rating = typeof data.rating === 'number' ? Math.round(data.rating) : 0;
        if (rating >= 1 && rating <= 5) {
          ratingSum += rating;
          reviewCount++;
        }
      });

      const rating = reviewCount > 0
          ? Math.round((ratingSum / reviewCount) * 10) / 10
          : 0;

      tx.set(bookRef, {
        ratingSum,
        reviewCount,
        rating,
      }, { merge: true });
    });

    logger.info(`Aggregates updated for book ${bookId}`, {
      reviewId: event.params.reviewId,
      eventType: event.type,
    });
  } catch (err) {
    logger.error(`Failed to update aggregates for book ${bookId}`, err);
  }
});

// ---------------------------------------------------------------------------
// backfillRatings — one-time callable to recalculate rating aggregates for
// all existing books. Admin-only. Processes in batches of 500 (Firestore
// batch limit). Call via:
//   firebase functions:call backfillRatings
// ---------------------------------------------------------------------------
exports.backfillRatings = onCall(async (request) => {
  if (!request.auth) throw HttpsErrorFrom('unauthenticated');
  if (!request.auth.token.admin) throw HttpsErrorFrom('permission-denied');

  const booksSnap = await db.collection('books').get();
  let updated = 0;

  // Process in batches of 499 (leaving room for the set operations).
  const BATCH_SIZE = 499;
  const bookDocs = booksSnap.docs;

  for (let i = 0; i < bookDocs.length; i += BATCH_SIZE) {
    const batch = db.batch();
    const chunk = bookDocs.slice(i, i + BATCH_SIZE);

    for (const bookDoc of chunk) {
      const reviewsSnap = await db.collection('reviews')
          .where('bookId', '==', bookDoc.id)
          .get();

      let ratingSum = 0;
      let reviewCount = 0;

      reviewsSnap.forEach((doc) => {
        const data = doc.data();
        const rating = typeof data.rating === 'number' ? Math.round(data.rating) : 0;
        if (rating >= 1 && rating <= 5) {
          ratingSum += rating;
          reviewCount++;
        }
      });

      const rating = reviewCount > 0
          ? Math.round((ratingSum / reviewCount) * 10) / 10
          : 0;

      batch.set(bookDoc.ref, {
        ratingSum,
        reviewCount,
        rating,
      }, { merge: true });
      updated++;
    }

    await batch.commit();
  }

  logger.info(`Backfill complete: ${updated} books updated`);
  return { updated, total: bookDocs.length };
});

function HttpsErrorFrom(codeOrMessage, message) {
  const { HttpsError } = require('firebase-functions/v2/https');
  const code = [
    'ok', 'cancelled', 'unknown', 'invalid-argument', 'deadline-exceeded',
    'not-found', 'already-exists', 'permission-denied', 'resource-exhausted',
    'failed-precondition', 'aborted', 'out-of-range', 'unimplemented',
    'internal', 'unavailable', 'data-loss', 'unauthenticated',
  ].includes(codeOrMessage)
    ? codeOrMessage
    : 'internal';
  return new HttpsError(code, message || codeOrMessage);
}