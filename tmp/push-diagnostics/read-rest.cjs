const fs=require('fs'), path=require('path'), {createRequire}=require('module');
const req=createRequire(path.join(process.cwd(),'backend/firebase/functions/package.json'));
const {OAuth2Client}=req('google-auth-library');
(async()=>{
 const cfg=JSON.parse(fs.readFileSync(path.join(require('os').homedir(),'.config/configstore/firebase-tools.json'),'utf8'));
 const client=new OAuth2Client();client.setCredentials({access_token:cfg.tokens.access_token});
 const base='https://firestore.googleapis.com/v1/projects/get-estimates-pk/databases/(default)/documents';
 const {data}=await client.request({url:base+':runQuery',method:'POST',timeout:20000,data:{structuredQuery:{from:[{collectionId:'notifications'}],orderBy:[{field:{fieldPath:'createdAt'},direction:'DESCENDING'}],limit:30}}});
 for(const row of data){const d=row.document;if(!d)continue;const n=d.fields;console.log('NOTIFICATION',JSON.stringify({id:d.name.split('/').pop(),created:n.createdAt?.timestampValue,action:n.action?.stringValue,read:n.isRead?.booleanValue}));if(n.action?.stringValue!=='announcement')continue;
 const uid=n.targetUserId?.stringValue;if(!uid)continue;
 const u=(await client.request({url:base+'/users/'+encodeURIComponent(uid),timeout:20000})).data.fields;
 console.log('RECIPIENT',JSON.stringify({id:uid,tokenCount:u.fcmTokens?.arrayValue?.values?.length||0,legacyToken:!!u.fcmToken?.stringValue,tokenUpdated:u.fcmTokenLastUpdatedAt?.timestampValue}));}
})().catch(e=>{console.log('REST_ERROR',e.response?.status,e.response?.data?.error?.message||e.message);process.exitCode=1;});
