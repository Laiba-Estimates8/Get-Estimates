"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.groqChatProxy = void 0;
const functions = __importStar(require("firebase-functions/v1"));
const https = __importStar(require("https"));
const GROQ_API_KEY = process.env.GROQ_API_KEY;
const GROQ_ENDPOINT = 'https://api.groq.com/openai/v1/chat/completions';
/**
 * Cloud Function proxy for Groq API calls.
 *
 * Reasons for backend proxy:
 * 1. API key never exposed to client (security)
 * 2. Request signing/validation on backend
 * 3. Rate limiting and usage tracking
 * 4. Request logging without exposing secrets
 *
 * Called by app via: FirebaseFunctions.instance.httpsCallable('groqChatProxy')
 */
exports.groqChatProxy = functions.https.onCall(async (data, context) => {
    // Verify user is authenticated via Firebase Auth
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'User must be logged in to use chat');
    }
    const { messages, model = 'llama-3.1-8b-instant' } = data;
    // Validate request structure
    if (!messages || !Array.isArray(messages)) {
        throw new functions.https.HttpsError('invalid-argument', 'messages must be an array of message objects');
    }
    if (messages.length === 0) {
        throw new functions.https.HttpsError('invalid-argument', 'messages array cannot be empty');
    }
    // Validate each message has role and content
    for (const msg of messages) {
        if (!msg.role || !msg.content) {
            throw new functions.https.HttpsError('invalid-argument', 'Each message must have role and content fields');
        }
    }
    if (!model || typeof model !== 'string') {
        throw new functions.https.HttpsError('invalid-argument', 'model must be a valid string');
    }
    if (!GROQ_API_KEY) {
        functions.logger.error('GROQ_API_KEY environment variable not set');
        throw new functions.https.HttpsError('internal', 'Chat service is not configured. Please try again later.');
    }
    try {
        // Call Groq API server-side (API key never exposed to client)
        const response = await callGroqApi(messages, model);
        return response;
    }
    catch (error) {
        functions.logger.error('Groq API error:', error);
        // Return generic error to client (don't expose internal details)
        if (error instanceof Error) {
            if (error.message.includes('401') || error.message.includes('403')) {
                throw new functions.https.HttpsError('permission-denied', 'Chat service authentication failed. Please try again later.');
            }
            if (error.message.includes('429')) {
                throw new functions.https.HttpsError('resource-exhausted', 'Too many chat requests. Please wait a moment and try again.');
            }
        }
        throw new functions.https.HttpsError('internal', 'Chat request failed. Please try again later.');
    }
});
/**
 * Make HTTPS request to Groq API
 * API Key is server-side only - never exposed to client
 */
function callGroqApi(messages, model) {
    return new Promise((resolve, reject) => {
        const payload = JSON.stringify({
            model,
            messages,
            temperature: 0.4,
            max_tokens: 600,
        });
        const options = {
            hostname: 'api.groq.com',
            path: '/openai/v1/chat/completions',
            method: 'POST',
            headers: {
                'Authorization': `Bearer ${GROQ_API_KEY}`,
                'Content-Type': 'application/json',
                'Content-Length': Buffer.byteLength(payload),
            },
            timeout: 30000, // 30 second timeout
        };
        const req = https.request(options, (res) => {
            let data = '';
            res.on('data', (chunk) => {
                data += chunk;
            });
            res.on('end', () => {
                try {
                    if (res.statusCode === 200) {
                        const parsed = JSON.parse(data);
                        resolve(parsed);
                    }
                    else {
                        reject(new Error(`Groq API error: ${res.statusCode}`));
                    }
                }
                catch (e) {
                    reject(new Error('Failed to parse Groq API response'));
                }
            });
        });
        req.on('error', (error) => {
            reject(error);
        });
        req.on('timeout', () => {
            req.destroy();
            reject(new Error('Groq API request timeout'));
        });
        req.write(payload);
        req.end();
    });
}
