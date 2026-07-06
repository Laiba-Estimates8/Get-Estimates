import * as crypto from "crypto";

import * as admin from "firebase-admin";
import * as functionsV1 from "firebase-functions/v1";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {defineSecret} from "firebase-functions/params";

import {normalizePhoneE164} from "./otp_auth";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();
const auth = admin.auth();

const WHATSAPP_ACCESS_TOKEN = defineSecret("WHATSAPP_ACCESS_TOKEN");
const WHATSAPP_PHONE_NUMBER_ID = defineSecret("WHATSAPP_PHONE_NUMBER_ID");
const WHATSAPP_OTP_TEMPLATE = defineSecret("WHATSAPP_OTP_TEMPLATE");
const WHATSAPP_TEMPLATE_LANG = defineSecret("WHATSAPP_TEMPLATE_LANG");
const OTP_HASH_SECRET = defineSecret("OTP_HASH_SECRET");

const OTP_SESSION_COLLECTION = "otp_sessions";
const OTP_STATE_COLLECTION = "otp_delivery_state";
const OTP_EXPIRY_MS = 5 * 60 * 1000;
const WHATSAPP_RESEND_LOCK_SECONDS = 60;
const PHONE_RESEND_LOCK_SECONDS = 180;
const MAX_WHATSAPP_ATTEMPTS = 2;
const TESTING_TRUE = "true";

type HybridOtpChannel = "whatsapp" | "phone";

interface DeliveryStateRecord {
  whatsappAttempts?: number;
  cooldownEndsAt?: FirebaseFirestore.Timestamp | null;
  lastChannel?: HybridOtpChannel;
  lastSessionId?: string | null;
}

interface OtpSessionRecord {
  otpHash?: string;
  phoneE164?: string;
  requestedRole?: string;
  flow?: string;
  consumed?: boolean;
  status?: string;
  expiresAt?: FirebaseFirestore.Timestamp;
  attemptNumber?: number;
}

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function isTestingModeEnabled(): boolean {
  return trimOrEmpty(process.env.WHATSAPP_OTP_TESTING).toLowerCase() === TESTING_TRUE;
}

function resolveWhatsappConfig(): {
  hashSecret: string;
  accessToken: string;
  phoneNumberId: string;
  templateName: string;
  templateLanguage: string;
  testingMode: boolean;
} {
  const testingMode = isTestingModeEnabled();

  if (testingMode) {
    const hashSecret = trimOrEmpty(process.env.WHATSAPP_TEST_OTP_HASH_SECRET);
    const accessToken = trimOrEmpty(process.env.WHATSAPP_TEST_ACCESS_TOKEN);
    const phoneNumberId = trimOrEmpty(process.env.WHATSAPP_TEST_PHONE_NUMBER_ID);
    const templateName =
      trimOrEmpty(process.env.WHATSAPP_TEST_TEMPLATE_NAME) ||
      "otp_verification";
    const templateLanguage =
      trimOrEmpty(process.env.WHATSAPP_TEST_TEMPLATE_LANG) || "en_US";

    if (!hashSecret || !accessToken || !phoneNumberId) {
      throw new HttpsError(
        "failed-precondition",
        "Testing mode is enabled, but the required WhatsApp test environment variables are missing.",
      );
    }

    return {
      testingMode,
      hashSecret,
      accessToken,
      phoneNumberId,
      templateName,
      templateLanguage,
    };
  }

  return {
    testingMode,
    hashSecret: OTP_HASH_SECRET.value(),
    accessToken: WHATSAPP_ACCESS_TOKEN.value(),
    phoneNumberId: WHATSAPP_PHONE_NUMBER_ID.value(),
    templateName: trimOrEmpty(WHATSAPP_OTP_TEMPLATE.value()) || "otp_verification",
    templateLanguage: trimOrEmpty(WHATSAPP_TEMPLATE_LANG.value()) || "en_US",
  };
}

function normalizeRequestedRole(raw: unknown): "homeOwner" | "fabricator" {
  const value = trimOrEmpty(raw).toLowerCase().replace(/[_\-\s]+/g, "");
  return value === "fabricator" ? "fabricator" : "homeOwner";
}

function normalizeFlow(raw: unknown): "signup" | "signin" {
  return trimOrEmpty(raw).toLowerCase() === "signin" ? "signin" : "signup";
}

function normalizeGenericPhoneE164(raw: unknown): string {
  const value = trimOrEmpty(raw);
  const repoNormalized = normalizePhoneE164(value);
  if (repoNormalized) return repoNormalized;

  const digits = value.replace(/\D/g, "");
  if (digits.length < 8 || digits.length > 15) {
    throw new HttpsError("invalid-argument", "Enter a valid phone number.");
  }
  return `+${digits}`;
}

function buildStateKey(params: {
  phoneE164: string;
  requestedRole: "homeOwner" | "fabricator";
  flow: "signup" | "signin";
}): string {
  return [
    params.requestedRole,
    params.flow,
    params.phoneE164.replace(/[^a-zA-Z0-9]/g, "_"),
  ].join("__");
}

function buildOtpHash(params: {
  otp: string;
  sessionId: string;
  secret: string;
}): string {
  return crypto
    .createHash("sha256")
    .update(`${params.otp}:${params.sessionId}:${params.secret}`)
    .digest("hex");
}

function generateOtp(): string {
  return String(crypto.randomInt(100000, 1000000));
}

async function sendWhatsappOtp(params: {
  accessToken: string;
  phoneNumberId: string;
  templateName: string;
  templateLanguage: string;
  phoneE164: string;
  otp: string;
}) {
  const to = params.phoneE164.replace(/\D/g, "");
  const response = await fetch(
    `https://graph.facebook.com/v23.0/${params.phoneNumberId}/messages`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${params.accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        to,
        type: "template",
        template: {
          name: params.templateName,
          language: {
            code: params.templateLanguage,
          },
          components: [
            {
              type: "body",
              parameters: [
                {
                  type: "text",
                  text: params.otp,
                },
              ],
            },
          ],
        },
      }),
    },
  );

  const payload = await response.json() as Record<string, unknown>;
  if (!response.ok) {
    throw new HttpsError(
      "internal",
      "WhatsApp OTP delivery failed.",
      payload,
    );
  }
  return payload;
}

async function createVerifiedOtpCustomToken(phoneE164: string): Promise<string> {
  const tempUser = await auth.createUser({});
  return auth.createCustomToken(tempUser.uid, {
    otp_verified: true,
    otp_channel: "whatsapp",
    verified_phone_number: phoneE164,
  });
}

export const requestHybridOtp = onCall(
  {
    secrets: [
      WHATSAPP_ACCESS_TOKEN,
      WHATSAPP_PHONE_NUMBER_ID,
      WHATSAPP_OTP_TEMPLATE,
      WHATSAPP_TEMPLATE_LANG,
      OTP_HASH_SECRET,
    ],
  },
  async (request) => {
    const whatsappConfig = resolveWhatsappConfig();
    const phoneE164 = normalizeGenericPhoneE164(request.data?.phoneE164);
    const requestedRole = normalizeRequestedRole(request.data?.requestedRole);
    const flow = normalizeFlow(request.data?.flow);
    const stateKey = buildStateKey({phoneE164, requestedRole, flow});
    const stateRef = db.collection(OTP_STATE_COLLECTION).doc(stateKey);

    const now = Date.now();
    const stateSnap = await stateRef.get();
    const state = (stateSnap.data() || {}) as DeliveryStateRecord;
    const cooldownEndsAtMs = state.cooldownEndsAt?.toMillis() ?? 0;
    if (cooldownEndsAtMs > now) {
      throw new HttpsError(
        "failed-precondition",
        "Please wait before requesting another OTP.",
        {
          remainingSeconds: Math.max(
            1,
            Math.ceil((cooldownEndsAtMs - now) / 1000),
          ),
          channel: state.lastChannel ?? "whatsapp",
        },
      );
    }

    const whatsappAttempts = state.whatsappAttempts ?? 0;
    if (whatsappAttempts >= MAX_WHATSAPP_ATTEMPTS) {
      await stateRef.set(
        {
          whatsappAttempts,
          lastChannel: "phone",
          cooldownEndsAt: admin.firestore.Timestamp.fromMillis(
            now + PHONE_RESEND_LOCK_SECONDS * 1000,
          ),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );
      return {
        channel: "phone" as const,
        resendAttempt: whatsappAttempts + 1,
        cooldownSeconds: PHONE_RESEND_LOCK_SECONDS,
        message:
          "WhatsApp OTP attempts are used. Continue with phone OTP now.",
      };
    }

    const sessionRef = db.collection(OTP_SESSION_COLLECTION).doc();
    const sessionId = sessionRef.id;
    const otp = generateOtp();
    const otpHash = buildOtpHash({
      otp,
      sessionId,
      secret: whatsappConfig.hashSecret,
    });

    await sessionRef.set({
      phoneE164,
      requestedRole,
      flow,
      channel: "whatsapp",
      otpHash,
      consumed: false,
      status: "created",
      attemptNumber: whatsappAttempts + 1,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: admin.firestore.Timestamp.fromMillis(now + OTP_EXPIRY_MS),
    });

    try {
      const deliveryPayload = await sendWhatsappOtp({
        accessToken: whatsappConfig.accessToken,
        phoneNumberId: whatsappConfig.phoneNumberId,
        templateName: whatsappConfig.templateName,
        templateLanguage: whatsappConfig.templateLanguage,
        phoneE164,
        otp,
      });

      await sessionRef.update({
        status: "sent",
        deliveryPayload,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      await stateRef.set(
        {
          whatsappAttempts: whatsappAttempts + 1,
          lastChannel: "whatsapp",
          lastSessionId: sessionId,
          cooldownEndsAt: admin.firestore.Timestamp.fromMillis(
            now + WHATSAPP_RESEND_LOCK_SECONDS * 1000,
          ),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );

      return {
        channel: "whatsapp" as const,
        sessionId,
        resendAttempt: whatsappAttempts + 1,
        cooldownSeconds: WHATSAPP_RESEND_LOCK_SECONDS,
        expiresInSeconds: Math.floor(OTP_EXPIRY_MS / 1000),
        message: "We sent an OTP to your WhatsApp number.",
        testingMode: whatsappConfig.testingMode,
      };
    } catch (error) {
      await sessionRef.update({
        status: "failed",
        failedAt: admin.firestore.FieldValue.serverTimestamp(),
        errorMessage:
          error instanceof Error ? error.message : "WhatsApp delivery failed.",
      });
      throw error;
    }
  },
);

export const verifyHybridOtp = onCall(
  {
    secrets: [OTP_HASH_SECRET],
  },
  async (request) => {
    const whatsappConfig = resolveWhatsappConfig();
    const sessionId = trimOrEmpty(request.data?.sessionId);
    const otp = trimOrEmpty(request.data?.otp);
    if (!sessionId || !otp) {
      throw new HttpsError(
        "invalid-argument",
        "Session ID and OTP are required.",
      );
    }

    const sessionRef = db.collection(OTP_SESSION_COLLECTION).doc(sessionId);
    const sessionSnap = await sessionRef.get();
    if (!sessionSnap.exists) {
      throw new HttpsError("not-found", "OTP session not found.");
    }

    const session = sessionSnap.data() as OtpSessionRecord;
    if (session.consumed) {
      throw new HttpsError("failed-precondition", "This OTP was already used.");
    }

    const phoneE164 = normalizeGenericPhoneE164(session.phoneE164);
    const requestedRole = normalizeRequestedRole(session.requestedRole);
    const flow = normalizeFlow(session.flow);
    const expiresAtMs = session.expiresAt?.toMillis() ?? 0;
    if (!expiresAtMs || expiresAtMs < Date.now()) {
      await sessionRef.update({
        status: "expired",
        expiredAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      throw new HttpsError("deadline-exceeded", "This OTP has expired.");
    }

    const expectedHash = buildOtpHash({
      otp,
      sessionId,
      secret: whatsappConfig.hashSecret,
    });
    if (expectedHash !== trimOrEmpty(session.otpHash)) {
      await sessionRef.update({
        status: "invalid_attempt",
        lastInvalidAttemptAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      throw new HttpsError("permission-denied", "The OTP is incorrect.");
    }

    const customToken = await createVerifiedOtpCustomToken(phoneE164);
    await sessionRef.update({
      consumed: true,
      status: "verified",
      verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const stateKey = buildStateKey({phoneE164, requestedRole, flow});
    await db.collection(OTP_STATE_COLLECTION).doc(stateKey).delete().catch((error) => {
      functionsV1.logger.warn("verifyHybridOtp state cleanup failed", {
        stateKey,
        error,
      });
    });

    return {
      ok: true,
      channel: "whatsapp" as const,
      phoneE164,
      customToken,
      message: "WhatsApp OTP verified successfully.",
      testingMode: whatsappConfig.testingMode,
    };
  },
);
