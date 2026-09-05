const path=require('node:path');
const base=path.resolve('backend/firebase/rules-tests/node_modules/firebase-tools/lib');
const auth=require(path.join(base,'auth'));
const {requireAuth}=require(path.join(base,'requireAuth'));
const {Client}=require(path.join(base,'apiv2'));
(async()=>{
 const options={project:'get-estimates-pk',nonInteractive:true}; const account=auth.getGlobalDefaultAccount(); if(account) auth.setActiveAccount(options,account); await requireAuth(options);
 const client=new Client({urlPrefix:'https://firestore.googleapis.com'});
 const r=await client.get('/v1/projects/get-estimates-pk/databases/(default)/documents/users/4JQl6U9FrHOnxPiwptk5pCNxPRX2');
 const f=r.body.fields; const w=f.architectWorkspace?.mapValue?.fields;
 console.log(JSON.stringify({uid:'4JQl6U9FrHOnxPiwptk5pCNxPRX2',name:f.name?.stringValue,profileName:w?.profileName?.stringValue,roles:f.roles?.arrayValue?.values?.map(v=>v.stringValue),projects:w?.projects?.arrayValue?.values?.length||0}));
})().catch(e=>{console.error(e.message);process.exitCode=1});
