import type {Messaging} from "firebase-admin/messaging";

/** Both token formats can coexist during app upgrades. */
export function collectPushTokens(data: Record<string, unknown> | undefined): string[] {
  const values = [...(Array.isArray(data?.fcmTokens) ? data.fcmTokens : []), data?.fcmToken];
  return [...new Set(values.filter((v): v is string => typeof v === "string")
    .map((v) => v.trim()).filter(Boolean))];
}

export async function sendPushToDevices(
  messaging: Pick<Messaging, "sendEachForMulticast">,
  tokens: string[], title: string, body: string, data: Record<string, string>,
  pause: (ms: number) => Promise<void> = (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
) {
  const result = {attempted: tokens.length, accepted: 0, failed: 0,
    invalidTokens: [] as string[], errors: {} as Record<string, number>};
  const permanent = new Set(["messaging/registration-token-not-registered", "messaging/invalid-registration-token"]);
  const transient = new Set(["messaging/server-unavailable", "messaging/internal-error", "messaging/unknown-error"]);
  const recordFailure = (token: string, code: string) => {
    result.failed++;
    result.errors[code] = (result.errors[code] || 0) + 1;
    if (permanent.has(code)) result.invalidTokens.push(token);
  };
  for (let offset = 0; offset < tokens.length; offset += 500) {
    let pending = tokens.slice(offset, offset + 500);
    for (let attempt = 0; pending.length && attempt < 3; attempt++) {
      const retry: string[] = [];
      try {
        const response = await messaging.sendEachForMulticast({tokens: pending,
          notification: {title, body}, data, android: {priority: "high"}});
        response.responses.forEach((entry, index) => {
          const token = pending[index]!;
          if (entry.success) { result.accepted++; return; }
          const code = entry.error?.code || "unknown";
          if (transient.has(code) && attempt < 2) retry.push(token);
          else recordFailure(token, code);
        });
      } catch (error) {
        const code = String((error as {code?: string}).code || "unknown");
        // Whole-request outcomes may be uncertain; do not automatically resend them.
        pending.forEach((token) => recordFailure(token, code));
      }
      pending = retry;
      if (pending.length) await pause(1000 * (2 ** attempt));
    }
  }
  return result;
}
