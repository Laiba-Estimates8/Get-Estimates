import { ActivityIndicator, StatusBar, View } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { Manrope_500Medium, Manrope_700Bold, Manrope_800ExtraBold, useFonts } from '@expo-google-fonts/manrope';
import { useCallback, useEffect, useState } from 'react';
import * as SecureStore from 'expo-secure-store';
import auth, { FirebaseAuthTypes } from '@react-native-firebase/auth';
import appCheck from '@react-native-firebase/app-check';
import functions from '@react-native-firebase/functions';
import { CustomerExperience } from './src/CustomerExperience';
import { CustomerOtpChallenge, CustomerOtpChannel, CustomerSession, CustomerWorkspace, customerApi } from './src/customerApi';
import { color } from './src/ui';

type HybridOtpRequest = { phoneE164: string; flow: 'signin'; requestedRole: 'siteLedgerCustomer'; preferredChannel: 'whatsapp' };
type HybridOtpRequestResponse = { sessionId?: string; channel?: 'whatsapp'; cooldownSeconds?: number; expiresInSeconds?: number; message?: string };
type HybridOtpVerifyResponse = { customToken?: string; status?: string; message?: string };

function normalizePhone(value: string) {
  const trimmed = value.trim();
  const digits = trimmed.replace(/\D/g, '');
  const e164 = trimmed.startsWith('+') ? `+${digits}` : digits.startsWith('00') ? `+${digits.slice(2)}` : digits.startsWith('0') ? `+92${digits.slice(1)}` : `+${digits}`;
  if (!/^\+[1-9]\d{7,14}$/.test(e164)) throw new Error('Enter a valid phone number with country code.');
  return e164;
}

async function initializeFirebaseProtection() {
  const provider = appCheck().newReactNativeFirebaseAppCheckProvider();
  provider.configure({
    android: { provider: __DEV__ ? 'debug' : 'playIntegrity' },
    apple: { provider: __DEV__ ? 'debug' : 'appAttestWithDeviceCheckFallback' },
    isTokenAutoRefreshEnabled: true,
  });
  await appCheck().initializeAppCheck({ provider, isTokenAutoRefreshEnabled: true });
  await appCheck().getToken();
}

export default function App() {
  const [fontsLoaded] = useFonts({ Manrope_500Medium, Manrope_700Bold, Manrope_800ExtraBold });
  const [session, setSession] = useState<CustomerSession>();
  const [workspace, setWorkspace] = useState<CustomerWorkspace>();
  const [authChecked, setAuthChecked] = useState(false);
  const [authBusy, setAuthBusy] = useState(false);
  const [workspaceBusy, setWorkspaceBusy] = useState(false);
  const [workspaceError, setWorkspaceError] = useState('');
  const [authSetupError, setAuthSetupError] = useState('Preparing secure phone verification…');
  const [otpChallenge, setOtpChallenge] = useState<CustomerOtpChallenge>();
  const [smsConfirmation, setSmsConfirmation] = useState<FirebaseAuthTypes.ConfirmationResult>();
  const [verifiedFirebaseIdToken, setVerifiedFirebaseIdToken] = useState<string>();

  useEffect(() => {
    void SecureStore.getItemAsync('siteledger-customer-session').then(value => {
      if (value) setSession(JSON.parse(value) as CustomerSession);
    }).catch(() => undefined).finally(() => setAuthChecked(true));
    void initializeFirebaseProtection().then(() => setAuthSetupError('')).catch(() => {
      setAuthSetupError('Firebase phone verification is not configured for this app installation yet.');
    });
  }, []);

  const refreshWorkspace = useCallback(async () => {
    if (!session) { setWorkspace(undefined); return; }
    setWorkspaceBusy(true); setWorkspaceError('');
    try {
      const value = await customerApi<CustomerWorkspace>('/workspace', session.token);
      if (value.role !== 'CUSTOMER') throw new Error('This sign-in is not linked to a customer account.');
      setWorkspace(value);
    } catch (err) {
      setWorkspaceError(err instanceof Error ? err.message : 'Could not load your project.');
      if ((err as { status?: number })?.status === 401) {
        await SecureStore.deleteItemAsync('siteledger-customer-session');
        setSession(undefined);
      }
    } finally { setWorkspaceBusy(false); }
  }, [session?.token]);

  useEffect(() => {
    if (!session) { setWorkspace(undefined); return; }
    void refreshWorkspace();
    const timer = setInterval(() => void refreshWorkspace(), 30_000);
    return () => clearInterval(timer);
  }, [session?.token, refreshWorkspace]);

  async function authorizeCustomerPhone(phone: string) {
    if (authSetupError) throw new Error(authSetupError);
    const phoneE164 = normalizePhone(phone);
    await customerApi('/customer/auth/authorize-otp', undefined, { phone: phoneE164 });
    return phoneE164;
  }

  async function requestWhatsappOtp(phoneE164: string): Promise<CustomerOtpChallenge> {
    const callable = functions().httpsCallable<HybridOtpRequest, HybridOtpRequestResponse>('requestHybridOtp');
    const response = await callable({ phoneE164, flow: 'signin', requestedRole: 'siteLedgerCustomer', preferredChannel: 'whatsapp' });
    const result = response.data;
    if (!result.sessionId) throw new Error(result.message || 'Could not start WhatsApp verification.');
    const challenge: CustomerOtpChallenge = {
      requiresOtp: true,
      challengeId: result.sessionId,
      phone: phoneE164.replace(/(\+\d{2})\d+(\d{3})$/, '$1••••$2'),
      phoneE164,
      expiresAt: new Date(Date.now() + (result.expiresInSeconds ?? 600) * 1000).toISOString(),
      channel: 'whatsapp',
      cooldownSeconds: result.cooldownSeconds ?? 60,
    };
    setOtpChallenge(challenge);
    setSmsConfirmation(undefined);
    setVerifiedFirebaseIdToken(undefined);
    return challenge;
  }

  async function requestSmsOtp(phoneE164: string, forceResend = false): Promise<CustomerOtpChallenge> {
    const confirmation = await auth().signInWithPhoneNumber(phoneE164, forceResend);
    const challenge: CustomerOtpChallenge = {
      requiresOtp: true,
      challengeId: `phone-${Date.now()}`,
      phone: phoneE164.replace(/(\+\d{2})\d+(\d{3})$/, '$1••••$2'),
      phoneE164,
      expiresAt: new Date(Date.now() + 10 * 60_000).toISOString(),
      channel: 'phone',
      cooldownSeconds: 60,
    };
    setOtpChallenge(challenge);
    setSmsConfirmation(confirmation);
    setVerifiedFirebaseIdToken(undefined);
    return challenge;
  }

  async function signIn(phone: string, channel: CustomerOtpChannel = 'whatsapp') {
    setAuthBusy(true);
    try {
      const phoneE164 = await authorizeCustomerPhone(phone);
      return channel === 'phone' ? await requestSmsOtp(phoneE164) : await requestWhatsappOtp(phoneE164);
    } finally { setAuthBusy(false); }
  }

  async function verifyOtp(challengeId: string, code: string) {
    setAuthBusy(true);
    try {
      const challenge = otpChallenge;
      if (!challenge || challenge.challengeId !== challengeId) throw new Error('Verification session expired. Request a new code.');
      let idToken = verifiedFirebaseIdToken;
      if (!idToken && challenge.channel === 'phone') {
        if (!smsConfirmation) throw new Error('SMS verification session expired. Request a new code.');
        const credential = await smsConfirmation.confirm(code);
        if (!credential?.user) throw new Error('Firebase could not confirm this phone number.');
        idToken = await credential.user.getIdToken(true);
      } else if (!idToken) {
        const callable = functions().httpsCallable<{ sessionId: string; otp: string; phoneE164: string; requestedRole: 'siteLedgerCustomer'; flow: 'signin'; allowProfileCompletion: true; profileDraft: { fullName: string; city: string } }, HybridOtpVerifyResponse>('verifyHybridOtp');
        const response = await callable({
          sessionId: challenge.challengeId,
          otp: code,
          phoneE164: challenge.phoneE164,
          requestedRole: 'siteLedgerCustomer',
          flow: 'signin',
          allowProfileCompletion: true,
          profileDraft: { fullName: '', city: '' },
        });
        if (!response.data.customToken) throw new Error(response.data.message || 'Phone verification could not be completed.');
        const credential = await auth().signInWithCustomToken(response.data.customToken);
        idToken = await credential.user.getIdToken(true);
      }
      setVerifiedFirebaseIdToken(idToken);
      const value = await customerApi<CustomerSession>('/customer/auth/firebase-session', undefined, { idToken });
      if (value.user?.role !== 'CUSTOMER') throw new Error('These credentials are not assigned to a customer account.');
      await SecureStore.setItemAsync('siteledger-customer-session', JSON.stringify(value));
      setWorkspace(undefined); setSession(value); setWorkspaceError('');
      setOtpChallenge(undefined); setSmsConfirmation(undefined); setVerifiedFirebaseIdToken(undefined);
      await auth().signOut().catch(() => undefined);
    } finally { setAuthBusy(false); }
  }

  async function resendOtp(challengeId: string, channel: CustomerOtpChannel = 'whatsapp') {
    setAuthBusy(true);
    try {
      const challenge = otpChallenge;
      if (!challenge || challenge.challengeId !== challengeId) throw new Error('Verification session expired. Start again.');
      if (channel === 'phone') {
        await authorizeCustomerPhone(challenge.phoneE164);
        return await requestSmsOtp(challenge.phoneE164, true);
      }
      return await requestWhatsappOtp(challenge.phoneE164);
    } finally { setAuthBusy(false); }
  }

  async function signOut() {
    if (session) await customerApi('/auth/logout', session.token, undefined, 'POST').catch(() => undefined);
    await SecureStore.deleteItemAsync('siteledger-customer-session');
    await auth().signOut().catch(() => undefined);
    setWorkspace(undefined); setSession(undefined); setWorkspaceError('');
  }

  return <SafeAreaProvider><StatusBar barStyle="dark-content" backgroundColor={color.bg} />
    {fontsLoaded ? <CustomerExperience session={session} loading={!authChecked || authBusy || (!!session && workspaceBusy)} project={workspace?.projects[0]} expenses={workspace?.expenses} financials={workspace?.projects[0] ? workspace.financials?.[workspace.projects[0].id] : undefined} workspaceError={workspaceError} authSetupError={authSetupError} onLogin={signIn} onVerifyOtp={verifyOtp} onResendOtp={resendOtp} onSignOut={signOut} onRefresh={refreshWorkspace} />
      : <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: color.bg }}><ActivityIndicator color={color.accent} /></View>}
  </SafeAreaProvider>;
}
