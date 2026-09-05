const fs=require('node:fs'),path=require('node:path');
const root=path.resolve('output/designer-portfolio-2026-09-05');const m=JSON.parse(fs.readFileSync(path.join(root,'manifest.json'),'utf8'));
const base=path.resolve('backend/firebase/rules-tests/node_modules/firebase-tools/lib');const auth=require(path.join(base,'auth'));const {requireAuth}=require(path.join(base,'requireAuth'));const api=require(path.join(base,'apiv2'));
const docs='projects/get-estimates-pk/databases/(default)/documents';const endpoint='https://firestore.googleapis.com/v1/'+docs;
(async()=>{
 const options={project:'get-estimates-pk',nonInteractive:true};const account=auth.getGlobalDefaultAccount();if(account)auth.setActiveAccount(options,account);await requireAuth(options);
 for(let attempt=0;attempt<4;attempt++){
 const headers={Authorization:`Bearer ${await api.getAccessToken()}`,'Content-Type':'application/json'};
 const r=await fetch(endpoint+'/users/'+m.uid,{headers});if(!r.ok)throw Error('User read failed');const user=await r.json();const ws=user.fields.architectWorkspace.mapValue.fields;let changed=0;
 for(const item of ws.projects.arrayValue.values){const f=item.mapValue.fields;if(m.projects.some(p=>p.id===f.id?.stringValue)){
   if(f.sample||f.batchId){delete f.sample;delete f.batchId;changed++;}
 }}
 if(!changed){console.log('Project fields already match editor contract.');return;}
 ws.revision={integerValue:String(Number(ws.revision?.integerValue||0)+1)};
 const response=await fetch(endpoint+':commit',{method:'POST',headers,body:JSON.stringify({writes:[{update:{name:docs+'/users/'+m.uid,fields:{architectWorkspace:{mapValue:{fields:ws}},updatedAt:{timestampValue:new Date().toISOString()}}},updateMask:{fieldPaths:['architectWorkspace','updatedAt']},currentDocument:{updateTime:user.updateTime}}]})});
 if(response.ok){console.log('Aligned '+changed+' newly imported project records with the existing editor contract. Sample disclosure remains in descriptions.');return;}
 if(![409,412].includes(response.status))throw Error('Update failed '+response.status);
 }
 throw Error('Concurrent updates prevented reconciliation');
})().catch(e=>{console.error(e.message);process.exitCode=1});
