import { useEffect, useRef, useState } from 'react';
import { ActivityIndicator, KeyboardAvoidingView, Linking, Platform, Pressable, ScrollView, StatusBar, StyleSheet, useWindowDimensions, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { LinearGradient } from 'expo-linear-gradient';
import Svg, { Circle } from 'react-native-svg';
import MapView, { Marker, PROVIDER_GOOGLE } from 'react-native-maps';
import { CustomerDeliveryRecord, CustomerProject, CustomerProjectFinancials, currentCustomerProjectStage, nextCustomerProjectStage, stagesForCustomerProject } from './customerTypes';
import { CustomerOtpChallenge, CustomerOtpChannel, CustomerSession, LiveDeliveryLocation, customerApi, hasAndroidMapsKey } from './customerApi';
import { AppBackdrop, AuthBackdrop, Button, Card, Choices, color, Copy, Field, Icon, styles } from './ui';

type Stage = 'login' | 'verify' | 'home' | 'tracking' | 'updates' | 'profile';
type Props = {
  session?: CustomerSession;
  loading?: boolean;
  project?: CustomerProject;
  expenses?: CustomerDeliveryRecord[];
  financials?: CustomerProjectFinancials;
  workspaceError?: string;
  authSetupError?: string;
  onLogin: (phone: string, channel?: CustomerOtpChannel) => Promise<CustomerOtpChallenge>;
  onVerifyOtp: (challengeId: string, code: string) => Promise<void>;
  onResendOtp: (challengeId: string, channel?: CustomerOtpChannel) => Promise<CustomerOtpChallenge>;
  onSignOut: () => Promise<void>;
  onRefresh: () => Promise<void>;
};
type Delivery = { id: string; item: string; amount: string; unit: string; status: 'Pending' | 'Partially received' | 'On the way' | 'Delivered'; eta: string; icon: 'truck-fast-outline' | 'package-variant-closed'; time: string; received: number; ordered: number; progress: number };
type SiteActivityEntry = { id: string; title: string; detail: string; icon: 'clipboard-list-outline' | 'package-variant-closed' | 'truck-check-outline' };

export function CustomerExperience({ session, loading = false, project, expenses = [], financials, workspaceError = '', authSetupError = '', onLogin, onVerifyOtp, onResendOtp, onSignOut, onRefresh }: Props) {
  const { width, fontScale } = useWindowDimensions();
  const compactLayout = width < 390 || fontScale > 1.15;
  const narrowLayout = width < 350;
  const responsiveContent = [ui.content, narrowLayout && ui.contentNarrow];
  const [stage, setStage] = useState<Stage>('login');
  const [phone, setPhone] = useState('');
  const [showSmsFallback, setShowSmsFallback] = useState(false);
  const [otpChallenge, setOtpChallenge] = useState<CustomerOtpChallenge>();
  const [otpCode, setOtpCode] = useState('');
  const [otpCooldown, setOtpCooldown] = useState(0);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [activeDeliveryId, setActiveDeliveryId] = useState('');
  const [liveLocation, setLiveLocation] = useState<LiveDeliveryLocation>({ active: false });
  const [locationError, setLocationError] = useState('');
  const mapRef = useRef<MapView>(null);
  const initialCameraSet = useRef(false);
  const [tab, setTab] = useState<'Overview' | 'Deliveries' | 'Updates' | 'Profile'>('Overview');
  const linkedProject = project;
  const shownProject: CustomerProject = linkedProject ?? {
    id: '', name: 'Your project', client: session?.user.name || 'Customer', category: 'Project update',
    budget: 0, address: '', progress: 0,
  };
  const projectTitle = shownProject.name || 'My Home Project';
  const customerName = session?.user.name || shownProject.client || 'Project customer';
  const customerInitials = customerName.split(/\s+/).filter(Boolean).slice(0, 2).map(name => name[0]?.toUpperCase() ?? '').join('');
  const spend = financials?.cost ? Math.round(financials.cost / 100) : 27_300_000;
  const budget = shownProject.budget ?? 42_000_000;
  const progress = Math.max(0, Math.min(100, shownProject.progress ?? 64));
  const budgetUsed = budget > 0 ? Math.max(0, Math.min(100, Math.round((spend / budget) * 100))) : 0;
  const remainingBudget = Math.max(0, budget - spend);
  const currentWorkStage = currentCustomerProjectStage(shownProject, progress);
  const nextWorkStage = nextCustomerProjectStage(shownProject, progress);
  const workStageSummary = stagesForCustomerProject(shownProject).join(' → ') || shownProject.category;
  const todayKey = localDateKey();
  const todayActivity: SiteActivityEntry[] = expenses.flatMap(item => {
    const itemActivity: SiteActivityEntry[] = item.date === todayKey ? [{
      id: `entry-${item.id}`,
      title: item.type === 'Material' ? 'Inventory entry added' : `${item.type} entry recorded`,
      detail: `${item.name} · ${item.quantity.toLocaleString()} ${item.unit}`,
      icon: 'clipboard-list-outline',
    }] : [];
    const receiptActivity: SiteActivityEntry[] = (item.receipts ?? []).filter(receipt => receipt.date === todayKey).map(receipt => ({
      id: `receipt-${receipt.id}`,
      title: item.type === 'Material' ? 'Inventory received at site' : 'Delivery received at site',
      detail: `${receipt.quantity.toLocaleString()} ${item.unit} · ${item.name}${receipt.notes ? ` · ${receipt.notes}` : ''}`,
      icon: 'package-variant-closed',
    }));
    const hasReceiptToday = (item.receipts ?? []).some(receipt => receipt.date === todayKey);
    const deliveryActivity: SiteActivityEntry[] = item.deliveredOn === todayKey && !hasReceiptToday ? [{
      id: `delivery-${item.id}`,
      title: 'Delivery marked received',
      detail: `${item.quantity.toLocaleString()} ${item.unit} · ${item.name}`,
      icon: 'truck-check-outline',
    }] : [];
    return [...itemActivity, ...receiptActivity, ...deliveryActivity];
  });
  const projectDeliveries: Delivery[] = expenses.filter(item => item.delivery !== 'none').map(item => {
    const received = item.delivery === 'delivered' ? item.quantity : (item.receipts ?? []).reduce((sum, receipt) => sum + receipt.quantity, 0);
    return {
      id: item.id, item: `${item.name}${item.type === 'Material' ? '' : ` · ${item.type}`}`,
      amount: `${item.quantity.toLocaleString()} ${item.unit}`, unit: item.unit,
      status: item.delivery === 'delivered' ? 'Delivered' : item.id === activeDeliveryId && liveLocation.active ? 'On the way' : received > 0 ? 'Partially received' : 'Pending',
      eta: item.delivery === 'delivered' ? 'Received at site' : `Expected ${item.expected || 'date not set'}`,
      icon: item.delivery === 'delivered' ? 'package-variant-closed' : 'truck-fast-outline',
      time: item.deliveredOn ? `Received · ${item.deliveredOn}` : item.date,
      received, ordered: item.quantity,
      progress: item.quantity > 0 ? Math.min(100, Math.round((received / item.quantity) * 100)) : 0,
    };
  });
  const deliveryRows = projectDeliveries;
  const activeDelivery = deliveryRows.find(item => item.id === activeDeliveryId) ?? deliveryRows[0];

  useEffect(() => {
    if (!activeDeliveryId && deliveryRows[0]) setActiveDeliveryId(deliveryRows[0].id);
  }, [activeDeliveryId, deliveryRows[0]?.id]);

  useEffect(() => {
    if (session) { setPhone(session.user.phone ?? ''); setStage('home'); setTab('Overview'); }
    else { setStage('login'); setOtpChallenge(undefined); setOtpCode(''); }
  }, [session?.token]);

  useEffect(() => {
    if (stage !== 'verify' || !otpChallenge) { setOtpCooldown(0); return; }
    setOtpCooldown(Math.max(0, otpChallenge.cooldownSeconds ?? 60));
  }, [stage, otpChallenge?.challengeId, otpChallenge?.cooldownSeconds]);

  useEffect(() => {
    if (otpCooldown <= 0) return;
    const timer = setTimeout(() => setOtpCooldown(value => Math.max(0, value - 1)), 1000);
    return () => clearTimeout(timer);
  }, [otpCooldown]);

  useEffect(() => {
    initialCameraSet.current = false;
    setLiveLocation({ active: false });
    setLocationError('');
    if (stage !== 'tracking' || !session || !activeDelivery || !shownProject.id) return;
    let current = true;
    const refreshLocation = async () => {
      try {
        const value = await customerApi<LiveDeliveryLocation>(`/customer/projects/${encodeURIComponent(shownProject.id)}/deliveries/${encodeURIComponent(activeDelivery.id)}/tracking`, session.token);
        if (!current) return;
        setLiveLocation(value);
        setLocationError('');
        if (value.active && !initialCameraSet.current) {
          initialCameraSet.current = true;
          const siteLatitude = project?.siteLatitude;
          const siteLongitude = project?.siteLongitude;
          const points = [{ latitude: value.latitude, longitude: value.longitude }, ...(siteLatitude !== undefined && siteLongitude !== undefined ? [{ latitude: siteLatitude, longitude: siteLongitude }] : [])];
          setTimeout(() => mapRef.current?.fitToCoordinates(points, { edgePadding: { top: 32, right: 32, bottom: 32, left: 32 }, animated: true }), 250);
        }
      } catch (err) { if (current) setLocationError(err instanceof Error ? err.message : 'Could not get the latest delivery location.'); }
    };
    void refreshLocation();
    const timer = setInterval(() => void refreshLocation(), 12_000);
    return () => { current = false; clearInterval(timer); };
  }, [stage, activeDelivery?.id, shownProject.id, session?.token, project?.siteLatitude, project?.siteLongitude]);

  function projectTabs() {
    const items: { key: 'Overview' | 'Deliveries' | 'Profile'; icon: 'home-variant-outline' | 'truck-outline' | 'account-outline' }[] = [
      { key: 'Overview', icon: 'home-variant-outline' }, { key: 'Deliveries', icon: 'truck-outline' }, { key: 'Profile', icon: 'account-outline' },
    ];
    return <View style={ui.tabRail}>{items.map(item => <Pressable key={item.key} accessibilityRole="tab" accessibilityState={{ selected: tab === item.key }} onPress={() => {
      setTab(item.key);
      if (item.key === 'Deliveries') setStage('tracking'); else if (item.key === 'Profile') setStage('profile'); else setStage('home');
    }} style={ui.tabItem}>
      <View style={[ui.tabIcon, tab === item.key && ui.tabIconActive]}><Icon name={item.icon} size={19} tint={tab === item.key ? color.white : color.navInactive} /></View>
      <Copy variant="small" style={{ fontSize: 10, color: tab === item.key ? color.deepEmerald : color.navInactive }}>{item.key}</Copy>
    </Pressable>)}</View>;
  }

  function screenContent() {
    if (session && loading) return <View style={ui.loadingState}><ActivityIndicator size="large" color={color.deepEmerald} /><Copy variant="small">Loading your project…</Copy></View>;
    if (stage === 'login') return <>
      <ScrollView keyboardShouldPersistTaps="handled" contentContainerStyle={[responsiveContent, ui.loginContent]}>
        <View style={ui.loginHero}><View style={ui.heroIcon}><Icon name="home-city-outline" size={34} /></View><Copy variant="label" style={{ color: color.lilacMist }}>YOUR PROJECT, IN ONE PLACE</Copy><Copy variant="title" style={{ textAlign: 'center', fontSize: 27, color: color.white }}>Welcome back</Copy><Copy variant="small" style={{ textAlign: 'center', color: '#D9E9FD' }}>Enter your registered phone number to receive a secure sign-in code.</Copy></View>
        <Field label="Phone number" labelStyle={{ color: color.lilacMist }} placeholder="+92 300 1234567" value={phone} onChangeText={value => { setPhone(value); setShowSmsFallback(false); }} keyboardType="phone-pad" autoComplete="tel" />
        {!!authSetupError && <View style={ui.noticeBox}><Icon name="information-outline" size={18} /><Copy variant="small" style={{ flex: 1 }}>{authSetupError}</Copy></View>}
        {!!notice && <View style={ui.noticeBox}><Icon name="information-outline" size={18} /><Copy variant="small" style={{ flex: 1 }}>{notice}</Copy></View>}
        {!!error && <Copy variant="small" style={{ color: color.error }}>{error}</Copy>}
        <Button label={loading ? 'Sending code…' : 'Send code by WhatsApp'} icon="arrow-right" disabled={loading} onPress={() => {
          if (!phone.trim()) { setError('Enter your registered phone number.'); return; }
          setError(''); setNotice(''); setShowSmsFallback(false); void onLogin(phone.trim(), 'whatsapp').then(challenge => {
            setOtpChallenge(challenge); setOtpCode(''); setStage('verify'); setNotice(`A verification code was sent to ${challenge.phone}.`);
          }).catch(err => { setError(err instanceof Error ? err.message : 'Could not send a verification code.'); setShowSmsFallback(true); });
        }} />
        {showSmsFallback && <Button label={loading ? 'Sending SMS…' : 'Try SMS instead'} secondary disabled={loading || !phone.trim()} onPress={() => {
          setError(''); setNotice(''); void onLogin(phone.trim(), 'phone').then(challenge => {
            setOtpChallenge(challenge); setOtpCode(''); setStage('verify'); setNotice(`A verification code was sent by SMS to ${challenge.phone}.`);
          }).catch(err => setError(err instanceof Error ? err.message : 'Could not send an SMS code.'));
        }} />}
        <View style={ui.trustLine}><Icon name="shield-check-outline" size={16} tint={color.lilacMist} /><Copy variant="small" style={{ color: '#D9E9FD' }}>Your project remains private to your account.</Copy></View>
      </ScrollView>
    </>;

    if (stage === 'verify' && otpChallenge) return <ScrollView keyboardShouldPersistTaps="handled" contentContainerStyle={[responsiveContent, ui.loginContent]}>
      <View style={ui.loginHero}><View style={ui.heroIcon}><Icon name="shield-check-outline" size={34} /></View><Copy variant="label" style={{ color: color.lilacMist }}>{otpChallenge.channel === 'phone' ? 'SMS PHONE VERIFICATION' : 'WHATSAPP PHONE VERIFICATION'}</Copy><Copy variant="title" style={{ textAlign: 'center', fontSize: 27, color: color.white }}>Check your messages</Copy><Copy variant="small" style={{ textAlign: 'center', color: '#D9E9FD' }}>{`Enter the 6-digit code sent to ${otpChallenge.phone} by ${otpChallenge.channel === 'phone' ? 'SMS' : 'WhatsApp'}.`}</Copy></View>
      <Field label="Verification code" labelStyle={{ color: color.lilacMist }} placeholder="000000" value={otpCode} onChangeText={value => setOtpCode(value.replace(/\D/g, '').slice(0, 6))} keyboardType="number-pad" autoComplete="one-time-code" maxLength={6} />
      {!!error && <Copy variant="small" style={{ color: color.error }}>{error}</Copy>}
      <Button label={loading ? 'Verifying…' : 'Verify and continue'} icon="arrow-right" disabled={loading || otpCode.length !== 6} onPress={() => {
        setError(''); void onVerifyOtp(otpChallenge.challengeId, otpCode).catch(err => setError(err instanceof Error ? err.message : 'Could not verify the code.'));
      }} />
      <Button label={loading ? 'Sending…' : otpCooldown > 0 ? `Resend in ${otpCooldown}s` : `Resend via ${otpChallenge.channel === 'phone' ? 'SMS' : 'WhatsApp'}`} secondary disabled={loading || otpCooldown > 0} onPress={() => {
        setError(''); void onResendOtp(otpChallenge.challengeId, otpChallenge.channel ?? 'whatsapp').then(challenge => {
          setOtpChallenge(challenge); setOtpCode(''); setNotice(`A new code was sent by ${challenge.channel === 'phone' ? 'SMS' : 'WhatsApp'} to ${challenge.phone}.`);
        }).catch(err => setError(err instanceof Error ? err.message : 'Could not resend the code.'));
      }} />
      {otpChallenge.channel !== 'phone' && <Button label={loading ? 'Sending…' : otpCooldown > 0 ? `Try SMS in ${otpCooldown}s` : 'Try SMS instead'} secondary disabled={loading || otpCooldown > 0} onPress={() => {
        setError(''); void onResendOtp(otpChallenge.challengeId, 'phone').then(challenge => {
          setOtpChallenge(challenge); setOtpCode(''); setNotice(`A new code was sent by SMS to ${challenge.phone}.`);
        }).catch(err => setError(err instanceof Error ? err.message : 'Could not send an SMS code.'));
      }} />}
      {!!notice && <Copy variant="small" style={{ color: '#D9E9FD', textAlign: 'center' }}>{notice}</Copy>}
      <Button label="Change phone number" secondary disabled={loading} onPress={() => {
        setOtpChallenge(undefined); setOtpCode(''); setError(''); setNotice(''); setStage('login');
      }} />
    </ScrollView>;

    if (stage === 'home' && !loading && !project) return <>
      <ScrollView contentContainerStyle={responsiveContent}>
        <Card><View style={ui.updateRow}><View style={ui.updateIcon}><Icon name={workspaceError ? 'cloud-alert-outline' : 'home-city-outline'} /></View><View style={{ flex: 1 }}><Copy variant="section">{workspaceError ? 'Project connection unavailable' : 'No project linked yet'}</Copy><Copy variant="small">{workspaceError || 'Ask your project team to connect your customer account to a project.'}</Copy></View></View><Button label="Refresh project access" secondary icon="refresh" disabled={loading} onPress={() => void onRefresh().catch(err => setError(err instanceof Error ? err.message : 'Could not refresh your project.'))} /></Card>
      </ScrollView>
    </>;

    if (stage === 'tracking' && !activeDelivery) return <>
      <ScrollView contentContainerStyle={responsiveContent}><Card><Copy variant="section">No delivery records yet</Copy><Copy variant="small">When your team records a material delivery, its status will appear here.</Copy><Button label="Refresh deliveries" secondary icon="refresh" onPress={() => void onRefresh().catch(err => setError(err instanceof Error ? err.message : 'Could not refresh deliveries.'))} /></Card></ScrollView>{projectTabs()}
    </>;

    if (stage === 'tracking' && activeDelivery) return <>
      <ScrollView contentContainerStyle={responsiveContent}>
        {!!notice && <View style={ui.noticeBox}><Icon name="information-outline" size={18} /><Copy variant="small" style={{ flex: 1 }}>{notice}</Copy></View>}
        <View style={[ui.deliveryHeading, narrowLayout && ui.deliveryHeadingNarrow]}><View style={{ flex: 1, minWidth: 0 }}><Copy variant="label" numberOfLines={1} style={{ color: color.deepEmerald }}>DELIVERY · {activeDelivery.id}</Copy><Copy variant="title" style={{ fontSize: narrowLayout ? 22 : 25, color: color.ink }}>{activeDelivery.status === 'Delivered' ? 'Delivered to site' : liveLocation.active ? 'On the way to you' : 'Delivery not live yet'}</Copy></View><View style={ui.livePill}><View style={[ui.liveDot, !liveLocation.active && { backgroundColor: color.navInactive }]} /><Copy variant="label" style={{ color: liveLocation.active ? color.forest : color.muted, fontSize: 9 }}>{liveLocation.active ? 'LIVE' : activeDelivery.status === 'Delivered' ? 'ARRIVED' : 'WAITING'}</Copy></View></View>
        <Card><View style={ui.mapTop}><View><Copy variant="strong">Live delivery map</Copy><Copy variant="small">{liveLocation.active ? `Updated ${new Date(liveLocation.recordedAt).toLocaleTimeString()}` : activeDelivery.status === 'Delivered' ? 'Delivery completed' : 'Waiting for the project team to share GPS'}</Copy></View><Pressable accessibilityRole="button" accessibilityLabel="Refresh live location" onPress={() => void onRefresh().catch(err => setLocationError(err instanceof Error ? err.message : 'Could not refresh.'))} style={ui.roundIcon}><Icon name="refresh" size={17} /></Pressable></View>
          {Platform.OS !== 'android' || hasAndroidMapsKey ? (liveLocation.active || (project?.siteLatitude !== undefined && project?.siteLongitude !== undefined) ? <MapView ref={mapRef} style={ui.map} provider={Platform.OS === 'android' ? PROVIDER_GOOGLE : undefined} initialRegion={{ latitude: liveLocation.active ? liveLocation.latitude : project!.siteLatitude!, longitude: liveLocation.active ? liveLocation.longitude : project!.siteLongitude!, latitudeDelta: 0.035, longitudeDelta: 0.035 }}>
            {liveLocation.active && <Marker coordinate={{ latitude: liveLocation.latitude, longitude: liveLocation.longitude }} title="Delivery vehicle" description={`Last update ${new Date(liveLocation.recordedAt).toLocaleTimeString()}`} pinColor="#1768CE" />}
            {project?.siteLatitude !== undefined && project?.siteLongitude !== undefined && <Marker coordinate={{ latitude: project.siteLatitude, longitude: project.siteLongitude }} title="Project site" description={project.address || project.name} pinColor="#103D7A" />}
          </MapView> : <View style={[ui.map, ui.mapEmpty]}><Icon name="map-marker-radius-outline" size={32} tint={color.deepEmerald} /><Copy variant="strong">Site pin not set</Copy><Copy variant="small" style={{ textAlign: 'center' }}>Ask your project team to add the project site location.</Copy></View>) : <View style={[ui.map, ui.mapEmpty]}><Icon name="map-outline" size={32} tint={color.deepEmerald} /><Copy variant="strong">Map provider setup needed</Copy><Copy variant="small" style={{ textAlign: 'center' }}>The production Android build needs its restricted Google Maps SDK key.</Copy></View>}
          {!!locationError && <Copy variant="small" style={{ color: color.error }}>{locationError}</Copy>}
          <View style={ui.mapFooter}><Icon name="map-marker-radius-outline" size={17} /><Copy variant="small" style={{ flex: 1 }}>{shownProject.address || 'Project site'}</Copy>{project?.siteLatitude !== undefined && project?.siteLongitude !== undefined && <Pressable accessibilityRole="button" onPress={() => void Linking.openURL(`https://www.google.com/maps/dir/?api=1&destination=${project.siteLatitude},${project.siteLongitude}`)}><Copy variant="strong" style={{ color: color.deepEmerald }}>Directions</Copy></Pressable>}</View>
        </Card>
        <Card><View style={ui.rowBetween}><View><Copy variant="label">{activeDelivery.id}</Copy><Copy variant="section">{activeDelivery.item}</Copy><Copy variant="small">{activeDelivery.amount}</Copy></View><View style={[ui.roundIcon, activeDelivery.status === 'Delivered' && { backgroundColor: '#E5F7ED' }]}><Icon name={activeDelivery.icon} size={24} tint={activeDelivery.status === 'Delivered' ? '#2B8B5B' : color.forest} /></View></View>
          <View style={ui.timeline}>{['Order confirmed', 'Loaded at supplier', 'On the way', 'Received at site'].map((item, index) => <View key={item} style={ui.timelineRow}><View style={ui.timelineRail}><View style={[ui.timelineDot, index < (activeDelivery.status === 'Delivered' ? 4 : 3) && ui.timelineDotDone]} />{index < 3 && <View style={[ui.timelineLine, index < 2 && ui.timelineLineDone]} />}</View><View style={{ flex: 1, paddingBottom: 15 }}><Copy variant="strong" style={{ color: index < (activeDelivery.status === 'Delivered' ? 4 : 3) ? color.ink : color.muted }}>{item}</Copy><Copy variant="small" style={{ fontSize: 11 }}>{index < (activeDelivery.status === 'Delivered' ? 3 : 2) ? (index === 2 ? 'Today · 3:42 PM' : 'Today') : index === 3 && activeDelivery.status === 'Delivered' ? 'Today · 10:45 AM' : 'Waiting for update'}</Copy></View></View>)}</View>
        </Card>
        <View style={{ gap: 8 }}><Copy variant="section">Other deliveries</Copy>{deliveryRows.filter(row => row.id !== activeDelivery.id).map(row => <DeliveryCard key={row.id} item={row} onPress={() => setActiveDeliveryId(row.id)} />)}</View>
        <Card><View style={ui.rowBetween}><View><Copy variant="strong">Delivery contact</Copy><Copy variant="small">Site coordinator · Ahmed</Copy></View><Pressable accessibilityRole="button" accessibilityLabel="Contact site coordinator preview" onPress={() => setNotice('Contact actions will use the verified site contact in the connected app.')} style={ui.callButton}><Icon name="phone-outline" tint={color.forest} /><Copy variant="small" style={{ color: color.forest }}>Contact</Copy></Pressable></View></Card>
      </ScrollView>
      {projectTabs()}
    </>;

    if (stage === 'updates') return <>
      <ScrollView contentContainerStyle={responsiveContent}>
        <View style={{ gap: 4 }}><Copy variant="label" style={{ color: color.deepEmerald }}>SITE JOURNAL</Copy><Copy variant="title" style={{ fontSize: 26 }}>Progress, clearly shared.</Copy><Copy variant="small">Updates from the team working on your project.</Copy></View>
        {expenses.flatMap(item => (item.receipts ?? []).map(receipt => ({ item, receipt }))).sort((a, b) => b.receipt.date.localeCompare(a.receipt.date)).map(({ item, receipt }) => <Card key={receipt.id}><View style={ui.updateRow}><View style={ui.updateIcon}><Icon name="truck-check-outline" /></View><View style={{ flex: 1 }}><Copy variant="strong">{item.name} received at site</Copy><Copy variant="small">{receipt.quantity.toLocaleString()} {item.unit} received{receipt.notes ? ` · ${receipt.notes}` : ''}</Copy><Copy variant="label" style={{ fontSize: 9 }}>{receipt.date}</Copy></View></View></Card>)}
        {!expenses.some(item => (item.receipts?.length ?? 0) > 0) && <Card><Copy variant="section">No site updates yet</Copy><Copy variant="small">Delivery receipts and project updates from your team will appear here.</Copy></Card>}
        {!!notice && <View style={ui.noticeBox}><Icon name="information-outline" size={18} /><Copy variant="small" style={{ flex: 1 }}>{notice}</Copy></View>}
        <Card><View style={ui.rowBetween}><View style={{ flex: 1 }}><Copy variant="strong">Questions about an update?</Copy><Copy variant="small">Contact your site coordinator.</Copy></View><Icon name="message-question-outline" /></View><Button label="Message project team" secondary icon="message-text-outline" onPress={() => setNotice('Your site coordinator will be available here in the connected customer app.')} /></Card>
      </ScrollView>
      {projectTabs()}
    </>;

    if (stage === 'profile') return <>
      <ScrollView contentContainerStyle={responsiveContent}>
        <LinearGradient colors={[color.deepEmeraldDark, color.deepEmerald, '#2485D8']} start={{ x: 0, y: 0 }} end={{ x: 1, y: 1 }} style={ui.profileHero}>
          <View style={ui.profileHeroTop}><View style={ui.profileAvatar}><Copy variant="section" style={{ color: color.deepEmerald, fontSize: 21 }}>{customerInitials || 'C'}</Copy></View><View style={ui.profileCustomerBadge}><Icon name="account-outline" size={14} tint={color.lilacMist} /><Copy variant="label" style={ui.profileBadgeText}>CUSTOMER</Copy></View></View>
          <View style={ui.profileIdentity}><Copy variant="label" style={ui.profileEyebrow}>YOUR ACCOUNT</Copy><Copy variant="title" numberOfLines={1} style={ui.profileName}>{customerName}</Copy><Copy variant="small" numberOfLines={1} style={ui.profilePhone}>{phone || 'Phone not provided'}</Copy></View>
          <View style={ui.profilePrivacy}><Icon name="shield-check-outline" size={16} tint={color.lilacMist} /><Copy variant="small" style={ui.profilePrivacyText}>Private access to your project</Copy></View>
        </LinearGradient>
        <View style={ui.profileSectionHeading}><Copy variant="label">CONNECTED PROJECT</Copy><Copy variant="small">1 project</Copy></View>
        <Card><Pressable accessibilityRole="button" accessibilityLabel="Open project overview" onPress={() => { setTab('Overview'); setStage('home'); }} style={ui.profileProjectRow}><View style={ui.profileProjectIcon}><Icon name="home-city-outline" size={22} tint={color.deepEmerald} /></View><View style={{ flex: 1, minWidth: 0, gap: 3 }}><Copy variant="strong" numberOfLines={1}>{projectTitle}</Copy><Copy variant="small" numberOfLines={2}>{shownProject.address || workStageSummary}</Copy></View><Icon name="chevron-right" size={20} tint={color.navInactive} /></Pressable><View style={styles.divider} /><View style={ui.profileStageRow}><Copy variant="small">Current stage</Copy><View style={ui.profileStageBadge}><View style={ui.profileStageDot} /><Copy variant="label" style={ui.profileStageText}>{currentWorkStage}</Copy></View></View></Card>
        <Card><View style={ui.profileSupportRow}><View style={ui.profileSupportIcon}><Icon name="message-question-outline" size={20} tint={color.deepEmerald} /></View><View style={{ flex: 1, gap: 2 }}><Copy variant="strong">Need help?</Copy><Copy variant="small">Contact your project team</Copy></View><Pressable accessibilityRole="button" accessibilityLabel="Contact your project team" onPress={() => { setTab('Updates'); setStage('updates'); }} style={ui.profileSupportAction}><Icon name="arrow-right" size={19} tint={color.deepEmerald} /></Pressable></View></Card>
        <Button label="Sign out" secondary icon="logout" onPress={() => { setTab('Overview'); setOtpChallenge(undefined); setOtpCode(''); void onSignOut(); }} />
      </ScrollView>
      {projectTabs()}
    </>;

    return <>
      <ScrollView contentContainerStyle={responsiveContent}>
        <LinearGradient colors={['#061F19', '#0A3D2D', '#12664A']} start={{ x: 0, y: 0 }} end={{ x: 1, y: 1 }} style={[ui.projectHero, narrowLayout && ui.projectHeroNarrow]}>
          <View style={ui.heroMeta}><View style={ui.heroBadge}><View style={ui.liveDot} /><Copy variant="label" style={ui.heroBadgeText}>IN PROGRESS</Copy></View><View style={ui.heroProjectIcon}><Icon name="home-city-outline" size={21} tint="#E8F4E8" /></View></View>
          <Copy variant="small" style={ui.heroEyebrow}>YOUR PROJECT OVERVIEW</Copy><Copy variant="title" numberOfLines={2} style={ui.heroTitle}>{projectTitle}</Copy>
          <View style={ui.heroBottom}><View style={{ flex: 1, minWidth: 0 }}><Copy variant="small" style={ui.heroStageLabel}>CURRENT PROJECT STAGE</Copy><Copy variant="strong" numberOfLines={2} style={ui.heroStage}>{currentWorkStage}</Copy></View><ProgressRing progress={progress} /></View>
        </LinearGradient>
        <Card><View style={ui.financeHeader}><View style={{ flex: 1, minWidth: 0, gap: 3 }}><Copy variant="label">TOTAL PROJECT BUDGET</Copy><Copy variant="title" style={ui.financeTotal}>{formatMoney(budget)}</Copy></View><View style={ui.financeIcon}><Icon name="wallet-outline" size={21} tint={color.white} /></View></View><View style={ui.financeTrack}><LinearGradient colors={['#54A6F4', '#1768CE']} start={{ x: 0, y: 0 }} end={{ x: 1, y: 0 }} style={[ui.financeFill, { width: `${budgetUsed}%` }]} /></View><View style={ui.financeValues}><View style={{ flex: 1 }}><Copy variant="small">Spent to date</Copy><Copy variant="strong">{formatMoney(spend)}</Copy></View><View style={{ flex: 1, alignItems: 'flex-end' }}><Copy variant="small">Remaining</Copy><Copy variant="strong" style={{ color: color.deepEmerald }}>{formatMoney(remainingBudget)}</Copy></View></View><View style={ui.financeFooter}><View style={ui.financeDot} /><Copy variant="small" style={ui.financeCaption}>{budgetUsed}% of project budget used</Copy><Copy variant="label" style={ui.ledgerTag}>PROJECT LEDGER</Copy></View></Card>
        <TodayActivityPanel entries={todayActivity} />
        <Card><View style={ui.rowBetween}><View style={{ flex: 1, minWidth: 0 }}><Copy variant="label">PROJECT DETAILS</Copy><Copy variant="section">{shownProject.address || 'Project location'}</Copy><Copy variant="small">{shownProject.client || 'Customer'} · {workStageSummary}</Copy></View><View style={ui.roundIcon}><Icon name="map-marker-outline" /></View></View><View style={styles.divider} /><View style={[ui.rowBetween, narrowLayout && ui.detailRowNarrow]}><Copy variant="small">Next milestone</Copy><Copy variant="strong" style={narrowLayout && { textAlign: 'right', flexShrink: 1 }}>{nextWorkStage}</Copy></View></Card>
        <View style={ui.sectionHeading}><View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}><Copy variant="section">Delivery updates</Copy><View style={ui.countBadge}><Copy variant="label" style={{ fontSize: 9, color: color.forest }}>{deliveryRows.length}</Copy></View></View><Pressable accessibilityRole="button" onPress={() => { setTab('Deliveries'); setStage('tracking'); }}><Copy variant="strong" style={{ color: color.deepEmerald }}>View all</Copy></Pressable></View>
        {deliveryRows.slice(0, 1).map(item => <DeliveryProgressCard key={item.id} item={item} onPress={() => { setActiveDeliveryId(item.id); setTab('Deliveries'); setStage('tracking'); }} />)}
      </ScrollView>
      {projectTabs()}
    </>;
  }

  const authStage = !session || stage === 'login' || stage === 'verify';
  return <SafeAreaView edges={['top']} style={ui.safe}>{authStage ? <AuthBackdrop /> : <AppBackdrop />}<StatusBar barStyle={authStage ? 'light-content' : 'dark-content'} backgroundColor={authStage ? color.deepEmeraldDark : color.bg} /><KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : 'height'}>{screenContent()}</KeyboardAvoidingView></SafeAreaView>;
}

function DeliveryCard({ item, onPress }: { item: Delivery; onPress: () => void }) {
  const done = item.status === 'Delivered';
  const moving = item.status === 'On the way';
  const { width, fontScale } = useWindowDimensions();
  const compact = width < 390 || fontScale > 1.15;
  return <Pressable accessibilityRole="button" accessibilityLabel={`${item.item}, ${item.status}, ${item.eta}`} onPress={onPress} style={({ pressed }) => [pressed && { opacity: 0.75 }]}>
      <Card><View style={[ui.deliveryRow, compact && ui.deliveryRowCompact]}><View style={[ui.roundIcon, done && { backgroundColor: '#E5F7ED' }]}><Icon name={item.icon} tint={done ? '#2B8B5B' : color.forest} /></View><View style={{ flex: 1, minWidth: 0, gap: 2 }}><View style={[ui.rowBetween, compact && ui.deliveryMetaCompact]}><Copy variant="strong" numberOfLines={compact ? 2 : 1} style={{ flex: 1, flexShrink: 1 }}>{item.item}</Copy><View style={[ui.statusPill, done ? ui.statusDone : ui.statusMoving]}><Copy variant="label" style={{ color: done ? '#278453' : moving ? color.forest : color.muted, fontSize: 9 }}>{done ? 'DELIVERED' : moving ? 'IN TRANSIT' : item.status === 'Partially received' ? 'PARTIAL' : 'PENDING'}</Copy></View></View><Copy variant="small">{item.amount} · {item.eta}</Copy><Copy variant="small" style={{ color: done ? '#278453' : moving ? color.forest : color.muted, fontSize: 11 }}>{done ? item.time : moving ? 'Track live delivery  ›' : 'GPS updates when your team starts delivery'}</Copy></View></View></Card>
  </Pressable>;
}

function DeliveryProgressCard({ item, onPress }: { item: Delivery; onPress: () => void }) {
  const complete = item.progress >= 100;
  const partial = item.progress > 0 && !complete;
  const milestones = ['Ordered', 'Partial', 'Received'];
  const currentStep = complete ? 2 : partial ? 1 : 0;
  const remaining = Math.max(0, item.ordered - item.received);
  return <Pressable accessibilityRole="button" accessibilityLabel={`${item.item}, ${item.received} of ${item.ordered} ${item.unit} received. Open delivery tracking.`} onPress={onPress} style={({ pressed }) => pressed && { opacity: 0.78 }}>
    <Card><View style={ui.progressCardTop}><View style={ui.progressCardIcon}><Icon name={complete ? 'package-variant-closed' : 'truck-fast-outline'} size={20} tint={complete ? '#278453' : color.deepEmerald} /></View><View style={ui.progressCardTitle}><Copy variant="label" style={{ color: color.deepEmerald }}>DELIVERY PROGRESS</Copy><Copy variant="strong" numberOfLines={1}>{item.item}</Copy></View><Icon name="chevron-right" size={19} tint={color.navInactive} /></View>
      <View style={ui.progressQuantityRow}><Copy variant="small">Received <Copy variant="strong">{item.received.toLocaleString()} / {item.ordered.toLocaleString()} {item.unit}</Copy></Copy><Copy variant="label" style={[ui.progressPercent, complete && { color: '#278453' }]}>{item.progress}%</Copy></View>
      <View style={ui.deliveryProgressTrack}><LinearGradient colors={complete ? ['#41A978', '#23865A'] : ['#54A6F4', '#1768CE']} start={{ x: 0, y: 0 }} end={{ x: 1, y: 0 }} style={[ui.deliveryProgressFill, { width: `${item.progress}%` }]} /></View>
      <View style={ui.deliveryMilestones}>{milestones.map((label, index) => <View key={label} style={ui.deliveryMilestone}><View style={[ui.milestoneDot, index <= currentStep && ui.milestoneDotDone, index === currentStep && !complete && ui.milestoneDotCurrent]} /><Copy variant="small" style={[ui.milestoneLabel, index <= currentStep && ui.milestoneLabelActive]}>{label}</Copy></View>)}</View>
      <View style={ui.progressCardFooter}><View style={[ui.progressStatusDot, { backgroundColor: complete ? '#278453' : partial ? '#C18A20' : color.accent }]} /><Copy variant="small" style={{ flex: 1 }}>{complete ? 'All ordered quantity received' : partial ? `${remaining.toLocaleString()} ${item.unit} still pending` : item.eta === 'Expected date not set' ? 'Waiting for the first site receipt' : item.eta}</Copy><Copy variant="strong" style={{ color: color.deepEmerald }}>Track</Copy></View>
    </Card>
  </Pressable>;
}

function ProgressRing({ progress }: { progress: number }) {
  const radius = 23;
  const circumference = 2 * Math.PI * radius;
  return <View style={ui.progressRing} accessibilityLabel={`Project is ${progress}% complete`}>
    <Svg width={60} height={60} viewBox="0 0 60 60">
      <Circle cx={30} cy={30} r={radius} fill="none" stroke="#FFFFFF38" strokeWidth={4} />
      <Circle cx={30} cy={30} r={radius} fill="none" stroke="#C9F36A" strokeWidth={4} strokeLinecap="round" strokeDasharray={`${circumference} ${circumference}`} strokeDashoffset={circumference * (1 - progress / 100)} transform="rotate(-90 30 30)" />
    </Svg>
    <View style={ui.progressRingLabel}><Copy variant="strong" style={{ color: color.white, fontSize: 12 }}>{progress}%</Copy></View>
  </View>;
}

function formatMoney(value: number) {
  if (value >= 10_000_000) return `PKR ${(value / 10_000_000).toFixed(1).replace(/\.0$/, '')} Cr`;
  if (value >= 100_000) return `PKR ${(value / 100_000).toFixed(1).replace(/\.0$/, '')} L`;
  return 'PKR ' + Math.round(value).toLocaleString('en-PK');
}

function localDateKey(date = new Date()) {
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${date.getFullYear()}-${month}-${day}`;
}

function TodayActivityPanel({ entries }: { entries: SiteActivityEntry[] }) {
  const [expanded, setExpanded] = useState(false);
  const summary = entries.length === 0 ? 'No site activity recorded today' : `${entries.length} update${entries.length === 1 ? '' : 's'} recorded today`;
  return <Card>
    <Pressable accessibilityRole="button" accessibilityLabel={`Today on site. ${summary}. ${expanded ? 'Collapse' : 'Expand'} activity.`} accessibilityState={{ expanded }} onPress={() => setExpanded(value => !value)} style={ui.activityHeader}>
      <View style={ui.activityIcon}><Icon name="calendar-today-outline" size={21} tint={color.deepEmerald} /></View>
      <View style={ui.activityHeading}><Copy variant="label" style={ui.activityEyebrow}>TODAY ON SITE</Copy><Copy variant="small" numberOfLines={1}>{summary}</Copy></View>
      <View style={ui.activityCount}><Copy variant="label" style={{ color: color.deepEmerald, fontSize: 10 }}>{entries.length}</Copy></View>
      <Icon name={expanded ? 'chevron-up' : 'chevron-down'} size={20} tint={color.navInactive} />
    </Pressable>
    {expanded && <View style={ui.activityBody}>
      {entries.length > 0 ? entries.map(entry => <View key={entry.id} style={ui.activityRow}>
        <View style={ui.activityRowIcon}><Icon name={entry.icon} size={17} tint={color.deepEmerald} /></View>
        <View style={ui.activityCopy}><Copy variant="strong">{entry.title}</Copy><Copy variant="small">{entry.detail}</Copy></View>
      </View>) : <View style={ui.activityEmpty}><Copy variant="small">Today’s inventory changes, delivery receipts and site entries will appear here.</Copy></View>}
    </View>}
  </Card>;
}

const ui = StyleSheet.create({
  safe: { flex: 1, backgroundColor: color.bg },
  content: { width: '100%', maxWidth: 620, alignSelf: 'center', paddingHorizontal: 19, paddingTop: 19, paddingBottom: 104, gap: 15 },
  contentNarrow: { paddingHorizontal: 14, paddingTop: 15, gap: 13 },
  loginContent: { flexGrow: 1, justifyContent: 'center' },
  demoHint: { borderRadius: 15, borderWidth: 1, borderColor: '#7BC4A6', backgroundColor: '#EAF7F0', padding: 13, flexDirection: 'row', alignItems: 'center', gap: 10 },
  changeNumberLink: { flexDirection: 'row', alignItems: 'center', gap: 7, minHeight: 34, alignSelf: 'flex-start' },
  previewNote: { minHeight: 38, borderRadius: 13, paddingHorizontal: 11, paddingVertical: 8, flexDirection: 'row', alignItems: 'center', gap: 8, backgroundColor: '#EAF3FD', borderWidth: 1, borderColor: '#C6D8EE' },
  projectLinked: { flexDirection: 'row', alignItems: 'center', gap: 11 }, roundIcon: { width: 46, height: 46, borderRadius: 15, backgroundColor: '#E9F1FC', alignItems: 'center', justifyContent: 'center' },
  noticeBox: { flexDirection: 'row', alignItems: 'center', gap: 9, borderRadius: 13, backgroundColor: '#EAF3FD', padding: 12 }, credential: { gap: 4 },
  previewCodeRow: { flexDirection: 'row', alignItems: 'center', gap: 10 }, previewCodeIcon: { width: 38, height: 38, borderRadius: 12, backgroundColor: color.deepEmeraldDark, justifyContent: 'center', alignItems: 'center' },
  successHalo: { alignSelf: 'center', width: 106, height: 106, borderRadius: 60, backgroundColor: '#EAF3FD', justifyContent: 'center', alignItems: 'center' }, successIcon: { width: 70, height: 70, borderRadius: 40, backgroundColor: color.deepEmerald, alignItems: 'center', justifyContent: 'center' },
  loginHero: { alignItems: 'center', gap: 10, paddingVertical: 16, paddingHorizontal: 8 }, heroIcon: { width: 74, height: 74, borderRadius: 24, alignItems: 'center', justifyContent: 'center', backgroundColor: color.lilacMist, marginBottom: 7, shadowColor: '#102B50', shadowOpacity: 0.2, shadowRadius: 14, elevation: 3 },
  trustLine: { flexDirection: 'row', justifyContent: 'center', alignItems: 'center', gap: 6 }, centerLink: { alignSelf: 'center', minHeight: 44, justifyContent: 'center' },
  channelRow: { flexDirection: 'row', gap: 10 }, channelCard: { flex: 1, padding: 14, minHeight: 108, borderRadius: 18, borderWidth: 1, borderColor: color.line, backgroundColor: color.white, gap: 5 }, channelCardActive: { borderColor: color.deepEmerald, backgroundColor: '#EAF3FD' }, channelIcon: { width: 35, height: 35, borderRadius: 12, alignItems: 'center', justifyContent: 'center', backgroundColor: '#E9F1FC' },
  channelRowStack: { flexDirection: 'column' },
  tabRail: { position: 'absolute', bottom: 8, left: 36, right: 36, maxWidth: 480, alignSelf: 'center', minHeight: 74, paddingHorizontal: 8, paddingVertical: 8, borderRadius: 25, borderWidth: 1, borderColor: '#D9E3F0', backgroundColor: '#FFFFFFF5', flexDirection: 'row', justifyContent: 'space-around', shadowColor: '#12345A', shadowOpacity: 0.14, shadowRadius: 18, shadowOffset: { width: 0, height: 5 }, elevation: 12 },
  tabItem: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 3 }, tabIcon: { width: 36, height: 36, borderRadius: 18, alignItems: 'center', justifyContent: 'center' }, tabIconActive: { width: 40, height: 40, borderRadius: 20, overflow: 'hidden', backgroundColor: color.deepEmerald },
  projectHero: { minHeight: 220, alignSelf: 'stretch', marginHorizontal: -12, borderRadius: 26, padding: 20, gap: 9, overflow: 'hidden', borderWidth: 1, borderColor: '#2D7654' }, heroMeta: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }, heroBadge: { borderRadius: 20, flexDirection: 'row', alignItems: 'center', gap: 7, paddingHorizontal: 11, paddingVertical: 7, backgroundColor: '#FFFFFF14', borderWidth: 1, borderColor: '#FFFFFF30' }, heroBadgeText: { color: '#D6F887', fontSize: 9 }, liveDot: { width: 7, height: 7, borderRadius: 5, backgroundColor: '#C9F36A' }, heroProjectIcon: { width: 40, height: 40, borderRadius: 14, alignItems: 'center', justifyContent: 'center', backgroundColor: '#FFFFFF14', borderWidth: 1, borderColor: '#FFFFFF30' }, heroEyebrow: { color: '#D2E7D9', fontSize: 11, letterSpacing: 0.35 }, heroTitle: { color: color.white, fontSize: 25, lineHeight: 32, letterSpacing: -0.35 }, heroStageLabel: { color: '#C1D9CA', fontSize: 11 }, heroStage: { color: color.white },
  heroBottom: { flexDirection: 'row', alignItems: 'center', gap: 12, marginTop: 'auto' }, progressRing: { width: 60, height: 60, alignItems: 'center', justifyContent: 'center' }, progressRingLabel: { ...StyleSheet.absoluteFillObject, alignItems: 'center', justifyContent: 'center' },
  financeHeader: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 12 }, financeTotal: { fontSize: 26, lineHeight: 32, letterSpacing: -0.6 }, financeIcon: { width: 46, height: 46, borderRadius: 16, backgroundColor: color.deepEmerald, alignItems: 'center', justifyContent: 'center' }, financeTrack: { height: 8, borderRadius: 8, overflow: 'hidden', backgroundColor: '#E5EDF8' }, financeFill: { height: 8, borderRadius: 8 }, financeValues: { flexDirection: 'row', justifyContent: 'space-between', gap: 12 }, financeFooter: { flexDirection: 'row', alignItems: 'center', gap: 7 }, financeDot: { width: 7, height: 7, borderRadius: 4, backgroundColor: color.accent }, financeCaption: { flex: 1, fontSize: 11 }, ledgerTag: { color: color.navInactive, fontSize: 8, letterSpacing: 0.65 },
  sectionHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }, rowBetween: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', gap: 10 }, deliveryRow: { flexDirection: 'row', alignItems: 'center', gap: 12 }, statusPill: { paddingHorizontal: 8, paddingVertical: 5, borderRadius: 20, borderWidth: 1 }, statusDone: { borderColor: '#BFDACB', backgroundColor: '#EBF5EE' }, statusMoving: { borderColor: '#BFD0E6', backgroundColor: '#EDF4FC' },
  deliveryRowCompact: { alignItems: 'flex-start', gap: 9 }, deliveryMetaCompact: { alignItems: 'flex-start', flexWrap: 'wrap', gap: 6 },
  progressCardTop: { flexDirection: 'row', alignItems: 'center', gap: 10 }, progressCardIcon: { width: 42, height: 42, borderRadius: 14, alignItems: 'center', justifyContent: 'center', backgroundColor: '#E8F1FC' }, progressCardTitle: { flex: 1, minWidth: 0, gap: 3 }, progressQuantityRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8, marginTop: 14 }, progressPercent: { color: color.deepEmerald, fontSize: 10 }, deliveryProgressTrack: { height: 7, borderRadius: 8, overflow: 'hidden', backgroundColor: '#E5EDF8', marginTop: 7 }, deliveryProgressFill: { height: 7, borderRadius: 8 }, deliveryMilestones: { flexDirection: 'row', justifyContent: 'space-between', marginTop: 13 }, deliveryMilestone: { alignItems: 'center', gap: 5 }, milestoneDot: { width: 10, height: 10, borderRadius: 6, borderWidth: 1.5, borderColor: '#BAC8D9', backgroundColor: color.white }, milestoneDotDone: { borderColor: '#278453', backgroundColor: '#278453' }, milestoneDotCurrent: { width: 12, height: 12, borderWidth: 2, borderColor: color.accent }, milestoneLabel: { color: color.navInactive, fontSize: 9 }, milestoneLabelActive: { color: color.ink }, progressCardFooter: { flexDirection: 'row', alignItems: 'center', gap: 7, marginTop: 12, paddingTop: 10, borderTopWidth: 1, borderTopColor: color.line }, progressStatusDot: { width: 7, height: 7, borderRadius: 4 },
  deliveryHeading: { flexDirection: 'row', alignItems: 'center', gap: 8 }, livePill: { flexDirection: 'row', alignItems: 'center', gap: 5, borderRadius: 20, borderWidth: 1, borderColor: '#C8D7E9', backgroundColor: color.white, paddingHorizontal: 9, paddingVertical: 7 }, mapTop: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }, etaBadge: { flexDirection: 'row', alignItems: 'center', gap: 4, paddingHorizontal: 9, paddingVertical: 6, borderRadius: 11, backgroundColor: '#EDF4FC' },
  deliveryHeadingNarrow: { alignItems: 'flex-start', flexWrap: 'wrap' },
  projectHeroNarrow: { minHeight: 196, marginHorizontal: -8, borderRadius: 22, padding: 16, gap: 8 },
  activityHeader: { minHeight: 50, flexDirection: 'row', alignItems: 'center', gap: 10 }, activityIcon: { width: 42, height: 42, borderRadius: 14, alignItems: 'center', justifyContent: 'center', backgroundColor: '#E8F1FC' }, activityHeading: { flex: 1, minWidth: 0, gap: 3 }, activityEyebrow: { color: color.deepEmerald, fontSize: 9 }, activityCount: { minWidth: 26, height: 26, borderRadius: 13, alignItems: 'center', justifyContent: 'center', backgroundColor: '#E8F1FC' }, activityBody: { gap: 12, paddingTop: 12, borderTopWidth: 1, borderTopColor: color.line }, activityRow: { flexDirection: 'row', alignItems: 'flex-start', gap: 10 }, activityRowIcon: { width: 31, height: 31, borderRadius: 11, alignItems: 'center', justifyContent: 'center', backgroundColor: '#EDF4FC' }, activityCopy: { flex: 1, minWidth: 0, gap: 2 }, activityEmpty: { paddingVertical: 4 },
  detailRowNarrow: { alignItems: 'flex-start' },
  map: { height: 195, borderRadius: 17, overflow: 'hidden', position: 'relative', backgroundColor: '#E6F0FC' }, mapEmpty: { alignItems: 'center', justifyContent: 'center', gap: 8, padding: 18 }, loadingState: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 12 },
  mapPinStart: { position: 'absolute', top: 32, left: '12%', width: 29, height: 29, borderRadius: 16, backgroundColor: color.white, alignItems: 'center', justifyContent: 'center', elevation: 3 }, mapPinTruck: { position: 'absolute', top: '55%', left: '72%', width: 35, height: 35, borderRadius: 19, backgroundColor: color.deepEmerald, alignItems: 'center', justifyContent: 'center', borderWidth: 3, borderColor: color.voltYellow, elevation: 4 }, mapLabelSite: { position: 'absolute', top: '64%', right: 6, flexDirection: 'row', alignItems: 'center', gap: 2, backgroundColor: '#FFFDFEE8', borderRadius: 9, paddingHorizontal: 6, paddingVertical: 3 }, mapFooter: { flexDirection: 'row', alignItems: 'center', gap: 7 },
  timeline: { paddingTop: 13 }, timelineRow: { flexDirection: 'row', gap: 12 }, timelineRail: { width: 18, alignItems: 'center' }, timelineDot: { width: 12, height: 12, borderRadius: 8, borderWidth: 2, borderColor: color.lilacMist, backgroundColor: color.white, zIndex: 1 }, timelineDotDone: { borderColor: color.deepEmerald, backgroundColor: color.deepEmerald }, timelineLine: { position: 'absolute', top: 11, width: 2, height: 48, backgroundColor: color.line }, timelineLineDone: { backgroundColor: color.deepEmerald }, callButton: { flexDirection: 'row', alignItems: 'center', gap: 5, borderWidth: 1, borderColor: color.line, borderRadius: 12, paddingHorizontal: 12, paddingVertical: 9, backgroundColor: color.surface }, updateRow: { flexDirection: 'row', gap: 11, alignItems: 'flex-start' }, updateIcon: { width: 39, height: 39, borderRadius: 13, alignItems: 'center', justifyContent: 'center', backgroundColor: color.tint }, countBadge: { minWidth: 24, height: 24, paddingHorizontal: 6, borderRadius: 12, alignItems: 'center', justifyContent: 'center', backgroundColor: color.lilacMist },
  profileHero: { minHeight: 220, borderRadius: 27, borderWidth: 1, borderColor: '#225C9E', padding: 20, gap: 13, overflow: 'hidden' }, profileHeroTop: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }, profileAvatar: { width: 56, height: 56, borderRadius: 20, backgroundColor: color.white, alignItems: 'center', justifyContent: 'center' }, profileCustomerBadge: { flexDirection: 'row', alignItems: 'center', gap: 6, borderRadius: 18, paddingHorizontal: 10, paddingVertical: 7, backgroundColor: '#FFFFFF20', borderWidth: 1, borderColor: '#FFFFFF40' }, profileBadgeText: { color: color.lilacMist, fontSize: 9 }, profileIdentity: { gap: 2 }, profileEyebrow: { color: color.lilacMist, fontSize: 9 }, profileName: { color: color.white, fontSize: 24, lineHeight: 31 }, profilePhone: { color: '#D9E9FD' }, profilePrivacy: { flexDirection: 'row', alignItems: 'center', gap: 7, paddingTop: 8, borderTopWidth: 1, borderTopColor: '#FFFFFF35' }, profilePrivacyText: { color: '#D9E9FD', fontSize: 11 }, profileSectionHeading: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 2 }, profileProjectRow: { flexDirection: 'row', alignItems: 'center', gap: 12 }, profileProjectIcon: { width: 44, height: 44, borderRadius: 15, alignItems: 'center', justifyContent: 'center', backgroundColor: color.tint }, profileStageRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8 }, profileStageBadge: { maxWidth: '65%', flexDirection: 'row', alignItems: 'center', gap: 6, borderRadius: 18, paddingHorizontal: 10, paddingVertical: 7, backgroundColor: '#EAF3FD' }, profileStageDot: { width: 7, height: 7, borderRadius: 4, backgroundColor: color.accent }, profileStageText: { color: color.deepEmerald, fontSize: 9 }, profileSupportRow: { flexDirection: 'row', alignItems: 'center', gap: 11 }, profileSupportIcon: { width: 42, height: 42, borderRadius: 14, alignItems: 'center', justifyContent: 'center', backgroundColor: color.tint }, profileSupportAction: { width: 38, height: 38, borderRadius: 13, alignItems: 'center', justifyContent: 'center', backgroundColor: color.surface },
});

