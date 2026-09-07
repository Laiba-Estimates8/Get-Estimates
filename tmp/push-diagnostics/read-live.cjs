const {createRequire} = require('node:module');
const path = require('node:path');
const req = createRequire(path.join(process.cwd(), 'backend/firebase/functions/package.json'));
const {OAuth2Client} = req('google-auth-library');
const {Firestore} = req('@google-cloud/firestore');
(async () => {
 const cfg = JSON.parse(require('node:fs').readFileSync(path.join(require('node:os').homedir(), '.config/configstore/firebase-tools.json'), 'utf8'));
 const client = new OAuth2Client();
 if (!cfg.tokens?.access_token) throw new Error('Firebase CLI login unavailable');
 client.setCredentials({access_token: cfg.tokens.access_token});
 try {
 const {data} = await client.request({url:'https://cloudfunctions.googleapis.com/v2/projects/get-estimates-pk/locations/us-central1/functions/sendPushOnNotificationCreate', timeout:20000});
 console.log('FUNCTION', JSON.stringify({state:data.state, updated:data.updateTime, eventTrigger:data.eventTrigger, service:data.serviceConfig?.service}));
 } catch(e) { console.log('FUNCTION_ERROR', e.response?.status || e.code || e.message); }
 const db = new Firestore({projectId:'get-estimates-pk', authClient:client, preferRest:true});
 const snap = await db.collection('notifications').orderBy('createdAt','desc').limit(30).get();
 console.log('RECENT_NOTIFICATIONS',snap.size);
 for (const doc of snap.docs.filter(d=>d.data().action==='announcement')) {
 const n=doc.data(); const u= n.targetUserId ? (await db.collection('users').doc(n.targetUserId).get()).data() : {};
 console.log('ANNOUNCEMENT',JSON.stringify({id:doc.id,created:n.createdAt?.toDate(),hasRecipient:!!u,targetId:n.targetUserId,tokenCount:Array.isArray(u?.fcmTokens)?u.fcmTokens.length:0,legacyToken:!!u?.fcmToken,read:n.isRead,delivery:n.pushDelivery||null}));
 }
 await db.terminate();
})().catch(e=>{console.error('DIAGNOSTIC_ERROR',e.code,e.details||e.message);process.exitCode=1;});
