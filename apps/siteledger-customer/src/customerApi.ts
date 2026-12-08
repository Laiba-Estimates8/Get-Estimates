import { Platform } from 'react-native';
import type { ProjectWorkStage } from './customerTypes';

export type CustomerSession = { token: string; user: { id: string; name: string; phone?: string; role: string } };
export type CustomerOtpChannel = 'whatsapp' | 'phone';
export type CustomerOtpChallenge = { requiresOtp: true; challengeId: string; phone: string; phoneE164: string; expiresAt: string; channel: CustomerOtpChannel; cooldownSeconds?: number };
export type LiveDeliveryLocation = { active: false } | {
  active: true; latitude: number; longitude: number; heading?: number | null; speed?: number | null; accuracy?: number | null; recordedAt: string;
};
export type CustomerWorkspace = {
  owner: string;
  role: string;
  projects: Array<{ id: string; name: string; client: string; category: string; workStages?: ProjectWorkStage[]; budget?: number; address?: string; progress?: number; siteLatitude?: number; siteLongitude?: number }>;
  expenses: Array<{ id: string; projectId: string; name: string; type: 'Material' | 'Labour' | 'Services'; delivery: 'pending' | 'delivered' | 'none'; quantity: number; unit: string; expected?: string; deliveredOn?: string; date: string; receipts?: Array<{ id: string; date: string; quantity: number; notes?: string }> }>;
  financials: Record<string, { cost?: number }>;
};

export const apiUrl = (process.env.EXPO_PUBLIC_SITELEDGER_API || 'https://siteledger-api-420021739984.us-central1.run.app').replace(/\/$/, '');
export const hasAndroidMapsKey = Boolean(process.env.EXPO_PUBLIC_GOOGLE_MAPS_ANDROID_API_KEY);

export async function customerApi<T>(path: string, token?: string, body?: unknown, method = body === undefined ? 'GET' : 'POST'): Promise<T> {
  const response = await fetch(apiUrl + path, {
    method,
    headers: { ...(token ? { Authorization: `Bearer ${token}` } : {}), ...(body === undefined ? {} : { 'Content-Type': 'application/json' }) },
    body: body === undefined ? undefined : JSON.stringify(body),
    ...(Platform.OS === 'web' ? { credentials: 'omit' as const } : {}),
  });
  const result = response.status === 204 ? undefined : await response.json().catch(() => ({ error: 'The server returned an invalid response.' }));
  if (!response.ok) throw Object.assign(new Error(result?.error || 'Could not connect to your project.'), { status: response.status });
  return result as T;
}
