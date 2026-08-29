import * as crypto from "crypto";

import * as admin from "firebase-admin";
import * as functionsV1 from "firebase-functions/v1";
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";

import { normalizePhoneE164, resolveVerifiedOtpAuth } from "./otp_auth";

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
const OTP_EXPIRY_MS = 10 * 60 * 1000;
const WHATSAPP_RESEND_LOCK_SECONDS = 30;
const OTP_RETRY_LOCK_SECONDS = 30 * 60;
const MAX_WHATSAPP_ATTEMPTS = 3;
const MAX_OTP_VERIFICATION_ATTEMPTS = 5;
const TESTING_TRUE = "true";
const DEFAULT_WHATSAPP_OTP_TEMPLATE = "top_authentication";
const DEFAULT_HOMEOWNER_REVIEW_TEST_PHONE_E164 = "+923000000000";
const DEFAULT_FABRICATOR_REVIEW_TEST_PHONE_E164 = "+923000000001";
const DEFAULT_ARCHITECT_REVIEW_TEST_PHONE_E164 = "+923000000002";
const DEFAULT_REVIEW_TEST_OTP = "123456";

type HybridOtpChannel = "whatsapp" | "phone";
type WhatsappConfigSource = "env" | "secrets" | "mixed";
type PublicRequestedRole = "homeOwner" | "fabricator" | "architect";

interface DeliveryStateRecord {
  whatsappAttempts?: number;
  cooldownEndsAt?: FirebaseFirestore.Timestamp | null;
  windowStartedAt?: FirebaseFirestore.Timestamp | null;
  lastChannel?: HybridOtpChannel;
  lastSessionId?: string | null;
}

interface OtpSessionRecord {
  otpHash?: string;
  phoneE164?: string;
  requestedRole?: string;
  recipientName?: string;
  flow?: string;
  channel?: HybridOtpChannel;
  consumed?: boolean;
  status?: string;
  expiresAt?: FirebaseFirestore.Timestamp;
  attemptNumber?: number;
  invalidAttempts?: number;
}

type AppCheckStatus = "present" | "missing_or_invalid";
type WhatsappTemplateTextParameter = { type: "text"; text: string };
type WhatsappTemplateComponent =
  | { type: "body"; parameters: WhatsappTemplateTextParameter[] }
  | {
      type: "button";
      sub_type: "url";
      index: string;
      parameters: WhatsappTemplateTextParameter[];
    };

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function isTestingModeEnabled(): boolean {
  return (
    trimOrEmpty(process.env.WHATSAPP_OTP_TESTING).toLowerCase() === TESTING_TRUE
  );
}

function isReviewTestLoginEnabled(): boolean {
  return isFlagEnabled(process.env.ENABLE_OTP_REVIEW_TEST_LOGIN, false);
}

function isFlagEnabled(raw: unknown, defaultValue = true): boolean {
  const value = trimOrEmpty(raw).toLowerCase();
  if (!value) return defaultValue;
  if (["true", "1", "yes", "on"].includes(value)) return true;
  if (["false", "0", "no", "off"].includes(value)) return false;
  return defaultValue;
}

function resolveOtpHashSecret(testingMode: boolean): string {
  if (testingMode) {
    const hashSecret = trimOrEmpty(process.env.WHATSAPP_TEST_OTP_HASH_SECRET);
    if (!hashSecret) {
      throw new HttpsError(
        "failed-precondition",
        "Testing mode is enabled, but WHATSAPP_TEST_OTP_HASH_SECRET is missing.",
      );
    }
    return hashSecret;
  }

  const hashSecret =
    trimOrEmpty(process.env.OTP_HASH_SECRET) ||
    trimOrEmpty(OTP_HASH_SECRET.value());
  if (!hashSecret) {
    throw new HttpsError(
      "failed-precondition",
      "The required OTP hash secret is missing.",
    );
  }
  return hashSecret;
}

function resolveWhatsappConfig(): {
  hashSecret: string;
  accessToken: string;
  phoneNumberId: string;
  templateName: string;
  templateLanguage: string;
  testRecipientName: string;
  configSource: WhatsappConfigSource;
  testingMode: boolean;
} {
  const testingMode = isTestingModeEnabled();

  if (testingMode) {
    const hashSecret = resolveOtpHashSecret(testingMode);
    const accessToken = trimOrEmpty(process.env.WHATSAPP_TEST_ACCESS_TOKEN);
    const phoneNumberId = trimOrEmpty(
      process.env.WHATSAPP_TEST_PHONE_NUMBER_ID,
    );
    const templateName =
      trimOrEmpty(process.env.WHATSAPP_TEST_TEMPLATE_NAME) ||
      DEFAULT_WHATSAPP_OTP_TEMPLATE;
    const templateLanguage =
      trimOrEmpty(process.env.WHATSAPP_TEST_TEMPLATE_LANG) || "en_US";
    const testRecipientName =
      trimOrEmpty(process.env.WHATSAPP_TEST_RECIPIENT_NAME) ||
      "GetEstimates User";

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
      testRecipientName,
      configSource: "env",
    };
  }

  const envHashSecret = trimOrEmpty(process.env.OTP_HASH_SECRET);
  const envAccessToken = trimOrEmpty(process.env.WHATSAPP_ACCESS_TOKEN);
  const envPhoneNumberId = trimOrEmpty(process.env.WHATSAPP_PHONE_NUMBER_ID);
  const envTemplateName = trimOrEmpty(process.env.WHATSAPP_OTP_TEMPLATE);
  const envTemplateLanguage = trimOrEmpty(process.env.WHATSAPP_TEMPLATE_LANG);
  const hashSecret = envHashSecret || trimOrEmpty(OTP_HASH_SECRET.value());
  const accessToken =
    envAccessToken || trimOrEmpty(WHATSAPP_ACCESS_TOKEN.value());
  const phoneNumberId =
    envPhoneNumberId || trimOrEmpty(WHATSAPP_PHONE_NUMBER_ID.value());
  const templateName =
    envTemplateName ||
    trimOrEmpty(WHATSAPP_OTP_TEMPLATE.value()) ||
    DEFAULT_WHATSAPP_OTP_TEMPLATE;
  const templateLanguage =
    envTemplateLanguage ||
    trimOrEmpty(WHATSAPP_TEMPLATE_LANG.value()) ||
    "en_US";

  if (!hashSecret || !accessToken || !phoneNumberId) {
    throw new HttpsError(
      "failed-precondition",
      "The required WhatsApp environment variables are missing.",
    );
  }

  return {
    testingMode,
    hashSecret,
    accessToken,
    phoneNumberId,
    templateName,
    templateLanguage,
    testRecipientName: "GetEstimates User",
    configSource: envHashSecret && envAccessToken && envPhoneNumberId
      ? "env"
      : envHashSecret || envAccessToken || envPhoneNumberId
        ? "mixed"
        : "secrets",
  };
}

function resolveOtpVerificationConfig(): {
  hashSecret: string;
  testingMode: boolean;
} {
  const testingMode = isTestingModeEnabled();
  return {
    testingMode,
    hashSecret: resolveOtpHashSecret(testingMode),
  };
}

function normalizeRequestedRole(raw: unknown): PublicRequestedRole {
  const value = trimOrEmpty(raw)
    .toLowerCase()
    .replace(/[_\-\s]+/g, "");
  if (value === "fabricator") return "fabricator";
  if (value === "architect" || value === "designer") return "architect";
  return "homeOwner";
}

function normalizeFlow(raw: unknown): "signup" | "signin" {
  const value = trimOrEmpty(raw)
    .toLowerCase()
    .replace(/[_\-\s]+/g, "");
  return value.includes("signin") ? "signin" : "signup";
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

function resolveReviewTestOtp(): string {
  const configured = trimOrEmpty(process.env.OTP_REVIEW_TEST_CODE).replace(
    /\D/g,
    "",
  );
  return configured.length === 6 ? configured : DEFAULT_REVIEW_TEST_OTP;
}

function resolveReviewTestPhoneNumbers(
  requestedRole: PublicRequestedRole,
): Set<string> {
  const configured = requestedRole === "homeOwner"
    ? trimOrEmpty(process.env.OTP_REVIEW_TEST_NUMBERS)
    : requestedRole === "fabricator"
      ? trimOrEmpty(process.env.OTP_REVIEW_TEST_FABRICATOR_NUMBERS)
      : trimOrEmpty(process.env.OTP_REVIEW_TEST_ARCHITECT_NUMBERS);
  const numbers = configured
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean)
    .map((value) => normalizeGenericPhoneE164(value));
  if (!numbers.length) {
    numbers.push(requestedRole === "homeOwner"
      ? DEFAULT_HOMEOWNER_REVIEW_TEST_PHONE_E164
      : requestedRole === "fabricator"
        ? DEFAULT_FABRICATOR_REVIEW_TEST_PHONE_E164
        : DEFAULT_ARCHITECT_REVIEW_TEST_PHONE_E164);
  }
  return new Set(numbers);
}

function isReviewTestLogin(params: {
  phoneE164: string;
  requestedRole: PublicRequestedRole;
}): boolean {
  return (
    isReviewTestLoginEnabled() &&
    resolveReviewTestPhoneNumbers(params.requestedRole).has(params.phoneE164)
  );
}

function maskPhoneForDisplay(phoneE164: string): string {
  if (!phoneE164) return "";
  const digits = phoneE164.replace(/\D/g, "");
  if (digits.length <= 4) return phoneE164;
  return `+${digits.slice(0, digits.length - 4).replace(/\d/g, "*")}${digits.slice(-4)}`;
}

function shouldBypassOtpLimit(params: { channel: HybridOtpChannel }): boolean {
  if (params.channel === "whatsapp") {
    return !isFlagEnabled(process.env.ENABLE_LIMIT_OTP_WHATSAPP, true);
  }

  return !isFlagEnabled(process.env.ENABLE_LIMIT_OTP_PHONE, true);
}

function valueTail(value: unknown, length = 6): string {
  const trimmed = trimOrEmpty(value);
  return trimmed ? trimmed.slice(-length) : "";
}

function resolveCallableAppCheckStatus(request: {
  app?: { appId?: string };
}): AppCheckStatus {
  return trimOrEmpty(request.app?.appId) ? "present" : "missing_or_invalid";
}

function buildOtpLogContext(params: {
  functionName: "requestHybridOtp" | "verifyHybridOtp";
  requestedRole?: PublicRequestedRole;
  flow?: "signup" | "signin";
  channel?: HybridOtpChannel;
  phoneE164?: string;
  sessionId?: string;
  callerUid?: string;
  status?: string;
  appCheckStatus?: AppCheckStatus;
  attemptNumber?: number;
  testingMode?: boolean;
  details?: Record<string, unknown>;
}): Record<string, unknown> {
  return {
    functionName: params.functionName,
    requestedRole: params.requestedRole,
    flow: params.flow,
    channel: params.channel,
    phoneTail: valueTail(params.phoneE164, 4),
    sessionTail: valueTail(params.sessionId),
    callerUidTail: valueTail(params.callerUid),
    status: params.status,
    appCheckStatus: params.appCheckStatus,
    attemptNumber: params.attemptNumber,
    testingMode: params.testingMode,
    ...(params.details || {}),
  };
}

function roleLabelFor(requestedRole: PublicRequestedRole): string {
  if (requestedRole === "fabricator") return "Fabricator";
  if (requestedRole === "architect") return "Architect";
  return "Homeowner";
}

function buildWhatsappRecipientLabel(params: {
  requestedRole: PublicRequestedRole;
  providedName: unknown;
  phoneE164: string;
}): string {
  const roleLabel = roleLabelFor(params.requestedRole);
  const providedName = trimOrEmpty(params.providedName);
  const maskedPhone = maskPhoneForDisplay(params.phoneE164);
  if (providedName && maskedPhone) {
    return `${roleLabel} ${providedName} (${maskedPhone})`.trim();
  }
  if (providedName) {
    return `${roleLabel} ${providedName}`.trim();
  }
  return maskedPhone ? `${roleLabel} (${maskedPhone})` : roleLabel;
}

function buildOtpDeliveredMessage(params: {
  channel: HybridOtpChannel;
  requestedRole: PublicRequestedRole;
}): string {
  const roleLabel = roleLabelFor(params.requestedRole).toLowerCase();
  if (params.channel === "phone") {
    return `Continue with phone OTP for your ${roleLabel} account.`;
  }
  return `We sent a WhatsApp OTP for your ${roleLabel} account.`;
}

function buildOtpVerifiedMessage(
  requestedRole: PublicRequestedRole,
): string {
  return `WhatsApp OTP verified for your ${roleLabelFor(requestedRole).toLowerCase()} account.`;
}

function buildStateKey(params: {
  phoneE164: string;
  requestedRole: PublicRequestedRole;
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

function generateOtp(params?: {
  phoneE164: string;
  requestedRole: PublicRequestedRole;
  flow: "signup" | "signin";
  windowStartedAtMs: number;
  secret: string;
}): string {
  if (!params) {
    return String(crypto.randomInt(100000, 1000000));
  }
  const digest = crypto
    .createHash("sha256")
    .update(
      [
        params.phoneE164,
        params.requestedRole,
        params.flow,
        params.windowStartedAtMs,
        params.secret,
      ].join(":"),
    )
    .digest();
  const value = digest.readUInt32BE(0) % 1000000;
  return value.toString().padStart(6, "0");
}

function formatOtpExpiryLabel(expiresAtMs: number): string {
  const expiresAt = new Date(expiresAtMs);
  return expiresAt.toLocaleString("en-US", {
    month: "short",
    day: "numeric",
    year: "numeric",
    hour: "numeric",
    minute: "2-digit",
    timeZone: "UTC",
  });
}

function isMetaAuthenticationTemplate(templateName: string): boolean {
  const normalized = trimOrEmpty(templateName).toLowerCase();
  return (
    normalized === DEFAULT_WHATSAPP_OTP_TEMPLATE ||
    normalized.includes("authentication")
  );
}

function buildWhatsappTemplateComponents(params: {
  templateName: string;
  otp: string;
  expiryLabel: string;
  recipientName: string;
}): WhatsappTemplateComponent[] {
  const templateName = trimOrEmpty(params.templateName).toLowerCase();
  if (templateName === "jaspers_market_order_confirmation_v1") {
    return [
      {
        type: "body",
        parameters: [
          {
            type: "text",
            text: params.recipientName,
          },
          {
            type: "text",
            text: params.otp,
          },
          {
            type: "text",
            text: params.expiryLabel,
          },
        ],
      },
    ];
  }

  const bodyParameters: WhatsappTemplateTextParameter[] = [
    {
      type: "text",
      text: params.otp,
    },
  ];
  if (templateName === DEFAULT_WHATSAPP_OTP_TEMPLATE) {
    bodyParameters.push({
      type: "text",
      text: "Login",
    });
  }

  const bodyComponent: WhatsappTemplateComponent = {
    type: "body",
    parameters: bodyParameters,
  };

  if (!isMetaAuthenticationTemplate(templateName)) {
    return [bodyComponent];
  }

  return [
    bodyComponent,
    {
      type: "button",
      sub_type: "url",
      index: "0",
      parameters: [
        {
          type: "text",
          text: params.otp,
        },
      ],
    },
  ];
}

async function sendWhatsappOtp(params: {
  accessToken: string;
  phoneNumberId: string;
  templateName: string;
  templateLanguage: string;
  phoneE164: string;
  otp: string;
  expiryLabel: string;
  recipientName: string;
  configSource: WhatsappConfigSource;
}) {
  const to = params.phoneE164.replace(/\D/g, "");
  const components = buildWhatsappTemplateComponents({
    templateName: params.templateName,
    otp: params.otp,
    expiryLabel: params.expiryLabel,
    recipientName: params.recipientName,
  });
  const requestBody = {
    messaging_product: "whatsapp",
    to,
    type: "template",
    template: {
      name: params.templateName,
      language: {
        code: params.templateLanguage,
      },
      components,
    },
  };

  functionsV1.logger.info("Sending WhatsApp OTP", {
    configSource: params.configSource,
    phoneTail: to.slice(-4),
    templateName: params.templateName,
    templateLanguage: params.templateLanguage,
    phoneNumberId: params.phoneNumberId,
    componentCount: components.length,
    authButtonAttached: components.some(
      (component) => component.type === "button",
    ),
  });

  const response = await fetch(
    `https://graph.facebook.com/v25.0/${params.phoneNumberId}/messages`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${params.accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(requestBody),
    },
  );

  const responseText = await response.text();
  let payload: Record<string, unknown>;
  try {
    payload = JSON.parse(responseText) as Record<string, unknown>;
  } catch (_) {
    payload = { rawBody: responseText };
  }

  functionsV1.logger.info("WhatsApp API response", {
    phoneTail: to.slice(-4),
    status: response.status,
    ok: response.ok,
    body: payload,
  });

  if (!response.ok) {
    functionsV1.logger.error("WhatsApp OTP send failed", {
      phoneTail: to.slice(-4),
      status: response.status,
      body: payload,
    });
    throw new HttpsError("internal", "WhatsApp OTP delivery failed.", {
      status: response.status,
      body: payload,
    });
  }
  return payload;
}

async function createVerifiedOtpTempSession(phoneE164: string): Promise<{
  uid: string;
  customToken: string;
}> {
  const tempUser = await auth.createUser({});
  const customToken = await auth.createCustomToken(tempUser.uid, {
    otp_verified: true,
    otp_channel: "whatsapp",
    verified_phone_number: phoneE164,
  });
  functionsV1.logger.info(
    "verifyHybridOtp.verified_temp_session_created",
    buildOtpLogContext({
      functionName: "verifyHybridOtp",
      channel: "whatsapp",
      phoneE164,
      callerUid: tempUser.uid,
      status: "temp_session_created",
    }),
  );
  return {
    uid: tempUser.uid,
    customToken,
  };
}

function isCustomTokenSigningPermissionError(error: unknown): boolean {
  if (!error || typeof error !== "object") return false;
  const record = error as {
    code?: string;
    message?: string;
    errorInfo?: { code?: string; message?: string };
  };
  const code = trimOrEmpty(record.code || record.errorInfo?.code).toLowerCase();
  const message = trimOrEmpty(
    record.message || record.errorInfo?.message,
  ).toLowerCase();
  return (
    code === "auth/insufficient-permission" ||
    message.includes("iam.serviceaccounts.signblob") ||
    message.includes("service account token creator")
  );
}

export const requestHybridOtp = onCall(
  {
    enforceAppCheck: true,
    secrets: [
      WHATSAPP_ACCESS_TOKEN,
      WHATSAPP_PHONE_NUMBER_ID,
      WHATSAPP_OTP_TEMPLATE,
      WHATSAPP_TEMPLATE_LANG,
      OTP_HASH_SECRET,
    ],
  },
  async (request) => {
    const testingMode = isTestingModeEnabled();
    const hashSecret = resolveOtpHashSecret(testingMode);
    const phoneE164 = normalizeGenericPhoneE164(request.data?.phoneE164);
    const requestedRole = normalizeRequestedRole(request.data?.requestedRole);
    const recipientName = buildWhatsappRecipientLabel({
      requestedRole,
      providedName:
        request.data?.displayName ?? request.data?.profileDraft?.fullName,
      phoneE164,
    });
    const flow = normalizeFlow(request.data?.flow);
    const appCheckStatus = resolveCallableAppCheckStatus(request);
    const reviewTestLogin = isReviewTestLogin({
      phoneE164,
      requestedRole,
    });
    const bypassWhatsappAttemptLimit = shouldBypassOtpLimit({
      channel: "whatsapp",
    });
    const stateKey = buildStateKey({ phoneE164, requestedRole, flow });
    const stateRef = db.collection(OTP_STATE_COLLECTION).doc(stateKey);

    functionsV1.logger.info(
      "requestHybridOtp.start",
      buildOtpLogContext({
        functionName: "requestHybridOtp",
        requestedRole,
        flow,
        channel: "whatsapp",
        phoneE164,
        appCheckStatus,
        testingMode,
        details: {
          bypassWhatsappAttemptLimit,
          reviewTestLogin,
        },
      }),
    );

    const now = Date.now();
    if (reviewTestLogin) {
      const sessionRef = db.collection(OTP_SESSION_COLLECTION).doc();
      const sessionId = sessionRef.id;
      const expiresAtMs = now + OTP_EXPIRY_MS;
      const otpHash = buildOtpHash({
        otp: resolveReviewTestOtp(),
        sessionId,
        secret: hashSecret,
      });

      await sessionRef.set({
        phoneE164,
        requestedRole,
        recipientName,
        flow,
        channel: "whatsapp",
        otpHash,
        consumed: false,
        status: "review_test_ready",
        attemptNumber: 1,
        reviewTestLogin: true,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        expiresAt: admin.firestore.Timestamp.fromMillis(expiresAtMs),
      });

      functionsV1.logger.info(
        "requestHybridOtp.review_test_ready",
        buildOtpLogContext({
          functionName: "requestHybridOtp",
          requestedRole,
          flow,
          channel: "whatsapp",
          phoneE164,
          sessionId,
          status: "review_test_ready",
          appCheckStatus,
          attemptNumber: 1,
          testingMode,
        }),
      );

      return {
        channel: "whatsapp" as const,
        sessionId,
        resendAttempt: 1,
        cooldownSeconds: 0,
        expiresInSeconds: Math.max(1, Math.floor(OTP_EXPIRY_MS / 1000)),
        message: "Enter the review OTP to continue.",
        testingMode,
        reviewTestLogin: true,
      };
    }

    const whatsappConfig = resolveWhatsappConfig();
    const stateSnap = await stateRef.get();
    const state = (stateSnap.data() || {}) as DeliveryStateRecord;
    const cooldownEndsAtMs = state.cooldownEndsAt?.toMillis() ?? 0;
    if (!bypassWhatsappAttemptLimit && cooldownEndsAtMs > now) {
      const remainingSeconds = Math.max(
        1,
        Math.ceil((cooldownEndsAtMs - now) / 1000),
      );
      const isLongRetryLock =
        (state.whatsappAttempts ?? 0) >= MAX_WHATSAPP_ATTEMPTS ||
        remainingSeconds > WHATSAPP_RESEND_LOCK_SECONDS + 5;
      functionsV1.logger.warn(
        "requestHybridOtp.cooldown_blocked",
        buildOtpLogContext({
          functionName: "requestHybridOtp",
          requestedRole,
          flow,
          channel: state.lastChannel ?? "whatsapp",
          phoneE164,
          sessionId: state.lastSessionId ?? undefined,
          status: "cooldown_blocked",
          appCheckStatus,
          details: {
            cooldownRemainingSeconds: remainingSeconds,
            isLongRetryLock,
          },
        }),
      );
      throw new HttpsError(
        isLongRetryLock ? "resource-exhausted" : "failed-precondition",
        isLongRetryLock
          ? "You have used all 3 OTP sends. Please wait 30 minutes before requesting another OTP."
          : "Please wait before requesting another OTP.",
        {
          remainingSeconds,
          channel: state.lastChannel ?? "whatsapp",
        },
      );
    }

    const savedWindowStartedAtMs = state.windowStartedAt?.toMillis() ?? 0;
    const savedWindowExpiresAtMs = savedWindowStartedAtMs + OTP_EXPIRY_MS;
    const isActiveOtpWindow =
      savedWindowStartedAtMs > 0 && savedWindowExpiresAtMs > now;
    const whatsappAttempts = isActiveOtpWindow
      ? (state.whatsappAttempts ?? 0)
      : 0;
    const windowStartedAtMs = isActiveOtpWindow ? savedWindowStartedAtMs : now;
    const windowExpiresAtMs = windowStartedAtMs + OTP_EXPIRY_MS;

    if (
      !bypassWhatsappAttemptLimit &&
      isActiveOtpWindow &&
      whatsappAttempts >= MAX_WHATSAPP_ATTEMPTS
    ) {
      const lockEndsAtMs = now + OTP_RETRY_LOCK_SECONDS * 1000;
      await stateRef.set(
        {
          whatsappAttempts,
          lastChannel: "whatsapp",
          cooldownEndsAt: admin.firestore.Timestamp.fromMillis(lockEndsAtMs),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      functionsV1.logger.warn(
        "requestHybridOtp.attempt_limit_blocked",
        buildOtpLogContext({
          functionName: "requestHybridOtp",
          requestedRole,
          flow,
          channel: "whatsapp",
          phoneE164,
          sessionId: state.lastSessionId ?? undefined,
          status: "attempt_limit_blocked",
          appCheckStatus,
          attemptNumber: whatsappAttempts,
          details: {
            lockRemainingSeconds: OTP_RETRY_LOCK_SECONDS,
          },
        }),
      );
      throw new HttpsError(
        "resource-exhausted",
        "You have used all 3 OTP sends. Please wait 30 minutes before requesting another OTP.",
        {
          remainingSeconds: OTP_RETRY_LOCK_SECONDS,
          channel: "whatsapp",
        },
      );
    }

    if (bypassWhatsappAttemptLimit) {
      functionsV1.logger.info(
        "requestHybridOtp.attempt_limit_bypassed",
        buildOtpLogContext({
          functionName: "requestHybridOtp",
          requestedRole,
          flow,
          channel: "whatsapp",
          phoneE164,
          sessionId: state.lastSessionId ?? undefined,
          status: "attempt_limit_bypassed",
          appCheckStatus,
          attemptNumber: whatsappAttempts + 1,
          testingMode: whatsappConfig.testingMode,
        }),
      );
    }

    const sessionRef = db.collection(OTP_SESSION_COLLECTION).doc();
    const sessionId = sessionRef.id;
    const otp = generateOtp({
      phoneE164,
      requestedRole,
      flow,
      windowStartedAtMs,
      secret: whatsappConfig.hashSecret,
    });
    const expiryLabel = formatOtpExpiryLabel(windowExpiresAtMs);
    const otpHash = buildOtpHash({
      otp,
      sessionId,
      secret: whatsappConfig.hashSecret,
    });

    await sessionRef.set({
      phoneE164,
      requestedRole,
      recipientName,
      flow,
      channel: "whatsapp",
      otpHash,
      consumed: false,
      status: "created",
      attemptNumber: whatsappAttempts + 1,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: admin.firestore.Timestamp.fromMillis(windowExpiresAtMs),
    });

    try {
      const deliveryPayload = await sendWhatsappOtp({
        accessToken: whatsappConfig.accessToken,
        phoneNumberId: whatsappConfig.phoneNumberId,
        templateName: whatsappConfig.templateName,
        templateLanguage: whatsappConfig.templateLanguage,
        phoneE164,
        otp,
        expiryLabel,
        recipientName,
        configSource: whatsappConfig.configSource,
      });

      await sessionRef.update({
        status: "sent",
        deliveryPayload,
        sentAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      const isFinalAllowedAttempt =
        !bypassWhatsappAttemptLimit &&
        whatsappAttempts + 1 >= MAX_WHATSAPP_ATTEMPTS;
      const cooldownSeconds = isFinalAllowedAttempt
        ? OTP_RETRY_LOCK_SECONDS
        : WHATSAPP_RESEND_LOCK_SECONDS;

      await stateRef.set(
        {
          whatsappAttempts: whatsappAttempts + 1,
          lastChannel: "whatsapp",
          lastSessionId: sessionId,
          windowStartedAt:
            admin.firestore.Timestamp.fromMillis(windowStartedAtMs),
          cooldownEndsAt: admin.firestore.Timestamp.fromMillis(
            now + cooldownSeconds * 1000,
          ),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );

      functionsV1.logger.info(
        "requestHybridOtp.success",
        buildOtpLogContext({
          functionName: "requestHybridOtp",
          requestedRole,
          flow,
          channel: "whatsapp",
          phoneE164,
          sessionId,
          status: "sent",
          appCheckStatus,
          attemptNumber: whatsappAttempts + 1,
          testingMode: whatsappConfig.testingMode,
        }),
      );

      return {
        channel: "whatsapp" as const,
        sessionId,
        resendAttempt: whatsappAttempts + 1,
        cooldownSeconds,
        expiresInSeconds: Math.max(
          1,
          Math.floor((windowExpiresAtMs - now) / 1000),
        ),
        message: buildOtpDeliveredMessage({
          channel: "whatsapp",
          requestedRole,
        }),
        testingMode: whatsappConfig.testingMode,
      };
    } catch (error) {
      await sessionRef.update({
        status: "failed",
        failedAt: admin.firestore.FieldValue.serverTimestamp(),
        errorMessage:
          error instanceof Error ? error.message : "WhatsApp delivery failed.",
      });
      functionsV1.logger.error(
        "requestHybridOtp.failed",
        buildOtpLogContext({
          functionName: "requestHybridOtp",
          requestedRole,
          flow,
          channel: "whatsapp",
          phoneE164,
          sessionId,
          status: "failed",
          appCheckStatus,
          attemptNumber: whatsappAttempts + 1,
          testingMode: whatsappConfig.testingMode,
          details: {
            errorMessage:
              error instanceof Error ? error.message : "Unknown delivery error",
          },
        }),
      );
      throw error;
    }
  },
);

export const verifyHybridOtp = onCall(
  {
    enforceAppCheck: true,
    secrets: [OTP_HASH_SECRET],
  },
  async (request) => {
    const otpConfig = resolveOtpVerificationConfig();
    const sessionId = trimOrEmpty(request.data?.sessionId);
    const otp = trimOrEmpty(request.data?.otp);
    const appCheckStatus = resolveCallableAppCheckStatus(request);
    const allowProfileCompletion = Boolean(
      request.data?.allowProfileCompletion,
    );
    const profileDraft = {
      fullName: trimOrEmpty(request.data?.profileDraft?.fullName),
      city: trimOrEmpty(request.data?.profileDraft?.city),
    };
    if (!sessionId || !otp) {
      throw new HttpsError(
        "invalid-argument",
        "Session ID and OTP are required.",
      );
    }

    functionsV1.logger.info(
      "verifyHybridOtp.start",
      buildOtpLogContext({
        functionName: "verifyHybridOtp",
        sessionId,
        status: "requested",
        appCheckStatus,
        testingMode: otpConfig.testingMode,
        details: {
          allowProfileCompletion,
        },
      }),
    );

    const sessionRef = db.collection(OTP_SESSION_COLLECTION).doc(sessionId);
    const sessionSnap = await sessionRef.get();
    if (!sessionSnap.exists) {
      functionsV1.logger.warn(
        "verifyHybridOtp.session_not_found",
        buildOtpLogContext({
          functionName: "verifyHybridOtp",
          sessionId,
          status: "session_not_found",
          appCheckStatus,
        }),
      );
      throw new HttpsError("not-found", "OTP session not found.");
    }

    const session = sessionSnap.data() as OtpSessionRecord;
    const phoneE164 = normalizeGenericPhoneE164(session.phoneE164);
    const requestedRole = normalizeRequestedRole(session.requestedRole);
    const flow = normalizeFlow(session.flow);
    const channel = session.channel ?? "whatsapp";
    if (session.consumed) {
      functionsV1.logger.warn(
        "verifyHybridOtp.already_consumed",
        buildOtpLogContext({
          functionName: "verifyHybridOtp",
          requestedRole,
          flow,
          channel,
          phoneE164,
          sessionId,
          status: "already_consumed",
          appCheckStatus,
        }),
      );
      throw new HttpsError("failed-precondition", "This OTP was already used.");
    }

    if ((session.invalidAttempts ?? 0) >= MAX_OTP_VERIFICATION_ATTEMPTS) {
      throw new HttpsError(
        "resource-exhausted",
        "Too many invalid OTP attempts. Request a new OTP.",
      );
    }

    const expiresAtMs = session.expiresAt?.toMillis() ?? 0;
    if (!expiresAtMs || expiresAtMs < Date.now()) {
      await sessionRef.update({
        status: "expired",
        expiredAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      functionsV1.logger.warn(
        "verifyHybridOtp.expired",
        buildOtpLogContext({
          functionName: "verifyHybridOtp",
          requestedRole,
          flow,
          channel,
          phoneE164,
          sessionId,
          status: "expired",
          appCheckStatus,
        }),
      );
      throw new HttpsError("deadline-exceeded", "This OTP has expired.");
    }

    const expectedHash = buildOtpHash({
      otp,
      sessionId,
      secret: otpConfig.hashSecret,
    });
    if (expectedHash !== trimOrEmpty(session.otpHash)) {
      const nextInvalidAttempts = (session.invalidAttempts ?? 0) + 1;
      await sessionRef.update({
        status: nextInvalidAttempts >= MAX_OTP_VERIFICATION_ATTEMPTS
          ? "locked"
          : "invalid_attempt",
        invalidAttempts: nextInvalidAttempts,
        consumed: nextInvalidAttempts >= MAX_OTP_VERIFICATION_ATTEMPTS,
        lastInvalidAttemptAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      functionsV1.logger.warn(
        "verifyHybridOtp.invalid_code",
        buildOtpLogContext({
          functionName: "verifyHybridOtp",
          requestedRole,
          flow,
          channel,
          phoneE164,
          sessionId,
          status: "invalid_code",
          appCheckStatus,
        }),
      );
      throw new HttpsError(
        nextInvalidAttempts >= MAX_OTP_VERIFICATION_ATTEMPTS
          ? "resource-exhausted"
          : "permission-denied",
        nextInvalidAttempts >= MAX_OTP_VERIFICATION_ATTEMPTS
          ? "Too many invalid OTP attempts. Request a new OTP."
          : "The OTP is incorrect.",
      );
    }

    let verifiedSession: { uid: string; customToken: string };
    try {
      verifiedSession = await createVerifiedOtpTempSession(phoneE164);
    } catch (error) {
      functionsV1.logger.error("createVerifiedOtpTempSession failed", {
        phoneTail: phoneE164.replace(/\D/g, "").slice(-4),
        error,
      });
      functionsV1.logger.error(
        "verifyHybridOtp.temp_session_failed",
        buildOtpLogContext({
          functionName: "verifyHybridOtp",
          requestedRole,
          flow,
          channel,
          phoneE164,
          sessionId,
          status: "temp_session_failed",
          appCheckStatus,
          details: {
            errorMessage:
              error instanceof Error ? error.message : "Unknown token error",
          },
        }),
      );
      if (isCustomTokenSigningPermissionError(error)) {
        throw new HttpsError(
          "failed-precondition",
          "WhatsApp OTP was verified, but server token signing is not configured yet. Grant Service Account Token Creator to the Cloud Functions service account and try again.",
        );
      }
      throw error;
    }

    const resolution = await resolveVerifiedOtpAuth({
      callerUid: verifiedSession.uid,
      phoneE164,
      requestedRole,
      flow,
      allowProfileCompletion,
      profileDraft,
    });

    functionsV1.logger.info(
      "verifyHybridOtp.resolved",
      buildOtpLogContext({
        functionName: "verifyHybridOtp",
        requestedRole,
        flow,
        channel,
        phoneE164,
        sessionId,
        callerUid: verifiedSession.uid,
        status: resolution.status,
        appCheckStatus,
        details: {
          resolvedUidTail: valueTail(resolution.uid),
          allowProfileCompletion,
          returnedCustomToken: Boolean(verifiedSession.customToken),
        },
      }),
    );

    const resolvedCustomToken =
      trimOrEmpty(resolution.customToken) || verifiedSession.customToken;
    const shouldReturnSignInToken =
      resolution.status === "signup_created" ||
      resolution.status === "signin_success" ||
      resolution.status === "legacy_migration_completed" ||
      (resolution.status === "signin_no_account" && allowProfileCompletion);

    await sessionRef.update({
      consumed: true,
      status: "verified",
      verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const stateKey = buildStateKey({ phoneE164, requestedRole, flow });
    await db
      .collection(OTP_STATE_COLLECTION)
      .doc(stateKey)
      .delete()
      .catch((error) => {
        functionsV1.logger.warn("verifyHybridOtp state cleanup failed", {
          stateKey,
          error,
        });
        functionsV1.logger.warn(
          "verifyHybridOtp.state_cleanup_failed",
          buildOtpLogContext({
            functionName: "verifyHybridOtp",
            requestedRole,
            flow,
            channel,
            phoneE164,
            sessionId,
            callerUid: verifiedSession.uid,
            status: "state_cleanup_failed",
            appCheckStatus,
            details: {
              stateKey,
              errorMessage:
                error instanceof Error
                  ? error.message
                  : "Unknown cleanup error",
            },
          }),
        );
      });

    functionsV1.logger.info(
      "verifyHybridOtp.success",
      buildOtpLogContext({
        functionName: "verifyHybridOtp",
        requestedRole,
        flow,
        channel,
        phoneE164,
        sessionId,
        callerUid: verifiedSession.uid,
        status: "verified",
        appCheckStatus,
        testingMode: otpConfig.testingMode,
        details: {
          returnedStatus: resolution.status,
          signInTokenReturned: shouldReturnSignInToken,
        },
      }),
    );

    return {
      ok: true,
      channel: "whatsapp" as const,
      phoneE164,
      customToken: shouldReturnSignInToken ? resolvedCustomToken : null,
      status: resolution.status,
      uid: resolution.uid ?? verifiedSession.uid,
      message:
        trimOrEmpty(resolution.message) ||
        buildOtpVerifiedMessage(requestedRole),
      testingMode: otpConfig.testingMode,
      allowProfileCompletion,
    };
  },
);
