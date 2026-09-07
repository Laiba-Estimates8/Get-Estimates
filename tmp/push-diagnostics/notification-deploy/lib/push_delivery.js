"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.collectPushTokens = collectPushTokens;
exports.sendPushToDevices = sendPushToDevices;
/** Both token formats can coexist during app upgrades. */
function collectPushTokens(data) {
    const values = [...(Array.isArray(data?.fcmTokens) ? data.fcmTokens : []), data?.fcmToken];
    return [...new Set(values.filter((v) => typeof v === "string")
            .map((v) => v.trim()).filter(Boolean))];
}
async function sendPushToDevices(messaging, tokens, title, body, data, pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms))) {
    const result = { attempted: tokens.length, accepted: 0, failed: 0,
        invalidTokens: [], errors: {} };
    const permanent = new Set(["messaging/registration-token-not-registered", "messaging/invalid-registration-token"]);
    const transient = new Set(["messaging/server-unavailable", "messaging/internal-error", "messaging/unknown-error"]);
    const recordFailure = (token, code) => {
        result.failed++;
        result.errors[code] = (result.errors[code] || 0) + 1;
        if (permanent.has(code))
            result.invalidTokens.push(token);
    };
    for (let offset = 0; offset < tokens.length; offset += 500) {
        let pending = tokens.slice(offset, offset + 500);
        for (let attempt = 0; pending.length && attempt < 3; attempt++) {
            const retry = [];
            try {
                const response = await messaging.sendEachForMulticast({ tokens: pending,
                    notification: { title, body }, data, android: { priority: "high" } });
                response.responses.forEach((entry, index) => {
                    const token = pending[index];
                    if (entry.success) {
                        result.accepted++;
                        return;
                    }
                    const code = entry.error?.code || "unknown";
                    if (transient.has(code) && attempt < 2)
                        retry.push(token);
                    else
                        recordFailure(token, code);
                });
            }
            catch (error) {
                const code = String(error.code || "unknown");
                // Whole-request outcomes may be uncertain; do not automatically resend them.
                pending.forEach((token) => recordFailure(token, code));
            }
            pending = retry;
            if (pending.length)
                await pause(1000 * (2 ** attempt));
        }
    }
    return result;
}
//# sourceMappingURL=push_delivery.js.map