const fs=require('fs'),path=require('path'),{createRequire}=require('module');
const req=createRequire(path.join(process.cwd(),'backend/firebase/functions/package.json'));const {OAuth2Client}=req('google-auth-library');
(async()=>{const {isHomeownerRecipient}=await import(require('url').pathToFileURL(path.join(process.cwd(),'apps/admin-panel/src/utils/pushNotifications.js')));
const cfg=JSON.parse(fs.readFileSync(path.join(require('os').homedir(),'.config/configstore/firebase-tools.json'),'utf8'));const c=new OAuth2Client();c.setCredentials({access_token:cfg.tokens.access_token});
let page;let scanned=0;const matches=[];
do{const params=new URLSearchParams({pageSize:'300'});if(page)params.set('pageToken',page);for(const f of ['fullName','name','displayName','role','roles','phoneNumber','phone','email','employeeId','isAdmin','fcmTokens','fcmToken'])params.append('mask.fieldPaths',f);
const{data}=await c.request({url:'https://firestore.googleapis.com/v1/projects/get-estimates-pk/databases/(default)/documents/users?'+params,timeout:20000});
for(const doc of data.documents||[]){scanned++;const fields=doc.fields||{};const get=v=>v?.stringValue??v?.booleanValue??(v?.arrayValue?(v.arrayValue.values||[]).map(get):undefined);const user=Object.fromEntries(Object.entries(fields).map(([k,v])=>[k,get(v)]));const name=user.fullName||user.name||user.displayName||'';if(name.toLowerCase().replace(/[^a-z]/g,'').includes('safiullah')&&isHomeownerRecipient(user))matches.push({id:doc.name.split('/').pop(),name,phoneEnding:String(user.phoneNumber||user.phone||'').slice(-4),role:user.role,tokenCount:user.fcmTokens?.length||0,legacyToken:!!user.fcmToken});}
page=data.nextPageToken;}while(page);console.log(JSON.stringify({scanned,matches}));
})().catch(e=>{console.log('LOOKUP_ERROR',e.response?.status,e.response?.data?.error?.message||e.message);process.exitCode=1;});
