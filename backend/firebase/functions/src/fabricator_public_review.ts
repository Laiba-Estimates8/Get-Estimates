import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onRequest} from "firebase-functions/v2/https";

type PublicReviewRequest = {
  fabricatorId?: unknown;
  fabricatorSlug?: unknown;
  displayName?: unknown;
  reviewText?: unknown;
  city?: unknown;
  rating?: unknown;
  website?: unknown;
};

function text(value: unknown, maxLength: number): string {
  return String(value ?? "").replace(/\s+/g, " ").trim().slice(0, maxLength);
}

function karachiDayKey(date = new Date()): string {
  return new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Karachi",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(date);
}

function numberValue(value: unknown): number {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : 0;
}

export const submitFabricatorPublicReview = onRequest(
  {invoker: "public", cors: true},
  async (req, res) => {
    if (req.method === "OPTIONS") {
      res.status(204).send("");
      return;
    }
    if (req.method !== "POST") {
      res.status(405).json({error: "POST only."});
      return;
    }

    const body = (req.body ?? {}) as PublicReviewRequest;
    // Hidden-field submissions are discarded without creating review spam.
    if (text(body.website, 200)) {
      res.status(200).json({ok: true});
      return;
    }

    const fabricatorId = text(body.fabricatorId, 128);
    const fabricatorSlug = text(body.fabricatorSlug, 180).toLowerCase();
    const displayName = text(body.displayName, 100);
    const reviewText = text(body.reviewText, 1500);
    const city = text(body.city, 100);
    const rating = numberValue(body.rating);

    if (!fabricatorId || !fabricatorSlug || !displayName || !reviewText) {
      res.status(400).json({error: "Please complete your name, rating, and review."});
      return;
    }
    if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
      res.status(400).json({error: "Choose a rating from 1 to 5 stars."});
      return;
    }

    const db = admin.firestore();
    const profileRef = db.collection("fabricators").doc(fabricatorId);
    const reviewRef = db.collection("fabricator_public_reviews").doc();
    const todayKey = karachiDayKey();

    try {
      const result = await db.runTransaction(async (transaction) => {
        const profileSnapshot = await transaction.get(profileRef);
        if (!profileSnapshot.exists) {
          throw new Error("PROFILE_NOT_FOUND");
        }

        const profile = profileSnapshot.data() ?? {};
        if (profile.publicProfileEnabled !== true || String(profile.slug ?? "").toLowerCase() !== fabricatorSlug) {
          throw new Error("PROFILE_NOT_FOUND");
        }
        if (profile.publicReviewsEnabled === false) {
          throw new Error("REVIEWS_DISABLED");
        }

        const cap = Math.max(0, Math.trunc(numberValue(profile.publicReviewsDailyCap)));
        const currentReceived = profile.publicReviewsDailyReceivedDate === todayKey ?
          Math.max(0, Math.trunc(numberValue(profile.publicReviewsDailyReceived))) :
          0;
        if (cap > 0 && currentReceived >= cap) {
          throw new Error("DAILY_LIMIT_REACHED");
        }

        const stats = profile.publicReviewStats && typeof profile.publicReviewStats === "object" ?
          profile.publicReviewStats as Record<string, unknown> : {};
        const currentCount = Math.max(0, Math.trunc(numberValue(stats.reviewCount)));
        const currentAverage = Math.max(0, Math.min(5, numberValue(stats.averageRating)));
        const reviewCount = currentCount + 1;
        const averageRating = ((currentAverage * currentCount) + rating) / reviewCount;
        const submittedAt = admin.firestore.Timestamp.now();

        transaction.create(reviewRef, {
          fabricatorId,
          fabricatorSlug,
          displayName,
          reviewText,
          rating,
          city,
          status: "published",
          source: "website_public_profile",
          submittedAt,
        });
        transaction.set(profileRef, {
          publicReviewsDailyReceived: currentReceived + 1,
          publicReviewsDailyReceivedDate: todayKey,
          publicReviewStats: {averageRating, reviewCount},
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});

        return {
          review: {
            id: reviewRef.id,
            reviewerName: displayName,
            reviewText,
            city,
            rating,
            submittedAt: submittedAt.toDate().toISOString(),
          },
          publicStats: {averageRating, reviewCount},
          publicReviewsDailyReceived: currentReceived + 1,
        };
      });

      res.status(201).json({ok: true, ...result});
    } catch (error) {
      const code = error instanceof Error ? error.message : "UNKNOWN";
      if (code === "PROFILE_NOT_FOUND") {
        res.status(404).json({error: "This fabricator profile is no longer available."});
        return;
      }
      if (code === "REVIEWS_DISABLED") {
        res.status(409).json({error: "Public reviews are currently disabled for this profile."});
        return;
      }
      if (code === "DAILY_LIMIT_REACHED") {
        res.status(429).json({error: "The public review limit for today has been reached. Please try again tomorrow."});
        return;
      }

      logger.error("submitFabricatorPublicReview failed", {fabricatorId, error});
      res.status(500).json({error: "We could not save your review right now. Please try again."});
    }
  },
);
