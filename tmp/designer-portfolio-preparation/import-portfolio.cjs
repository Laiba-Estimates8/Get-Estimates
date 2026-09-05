const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const root=path.resolve('output/designer-portfolio-2026-09-05');
const manifest=JSON.parse(fs.readFileSync(path.join(root,'manifest.json'),'utf8'));
const base=path.resolve('backend/firebase/rules-tests/node_modules/firebase-tools/lib');
const auth=require(path.join(base,'auth'));
const {requireAuth}=require(path.join(base,'requireAuth'));
const api=require(path.join(base,'apiv2'));
const uid=manifest.uid, project='get-estimates-pk', bucket='get-estimates-pk.firebasestorage.app';
const documents=`projects/${project}/databases/(default)/documents`;
const endpoint=`https://firestore.googleapis.com/v1/${documents}`;
const checkpointPath=path.join(root,'upload-checkpoint.json');
const checkpoint=fs.existsSync(checkpointPath)?JSON.parse(fs.readFileSync(checkpointPath,'utf8')):{};
function saveCheckpoint(){fs.writeFileSync(checkpointPath,JSON.stringify(checkpoint,null,2));}
function encode(v){
 if(v===null)return {nullValue:null};
 if(Array.isArray(v))return {arrayValue:{values:v.map(encode)}};
 if(typeof v==='string')return {stringValue:v};
 if(typeof v==='boolean')return {booleanValue:v};
 if(typeof v==='number')return Number.isInteger(v)?{integerValue:String(v)}:{doubleValue:v};
 return {mapValue:{fields:Object.fromEntries(Object.entries(v).map(([k,x])=>[k,encode(x)]))}};
}
const fields=v=>encode(v).mapValue.fields;
async function request(url,method='GET',body,headers={}){
 const token=await api.getAccessToken();
 const response=await fetch(url,{method,headers:{Authorization:`Bearer ${token}`,...headers},body});
 const text=await response.text();let data;try{data=JSON.parse(text);}catch{data={};}
 if(!response.ok){const e=new Error(`${method} failed (${response.status}): ${data.error?.message||response.statusText}`);e.status=response.status;throw e;}
 return data;
}
async function json(url,method,body){return request(url,method,JSON.stringify(body),{'Content-Type':'application/json'});}
async function getDoc(p){try{return await request(endpoint+'/'+p);}catch(e){if(e.status===404)return null;throw e;}}
async function upload(local,objectName){
 const bytes=fs.readFileSync(path.join(root,local)); const sha=crypto.createHash('sha256').update(bytes).digest('hex');
 if(checkpoint[objectName]){if(checkpoint[objectName].sha!==sha)throw Error('Checkpoint image changed');return checkpoint[objectName];}
 const token=crypto.randomUUID();const boundary='portfolio-'+crypto.randomUUID();
 const metadata={name:objectName,contentType:'image/png',metadata:{ownerUid:uid,role:'architect',sample:'true',batchId:manifest.batchId,sha256:sha,firebaseStorageDownloadTokens:token}};
 const body=Buffer.concat([Buffer.from(`--${boundary}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n${JSON.stringify(metadata)}\r\n--${boundary}\r\nContent-Type: image/png\r\n\r\n`),bytes,Buffer.from(`\r\n--${boundary}--\r\n`)]);
 let result;
 try{result=await request(`https://storage.googleapis.com/upload/storage/v1/b/${bucket}/o?uploadType=multipart&ifGenerationMatch=0`,'POST',body,{'Content-Type':`multipart/related; boundary=${boundary}`});}
 catch(e){if(e.status!==412)throw e;result=await request(`https://storage.googleapis.com/storage/v1/b/${bucket}/o/${encodeURIComponent(objectName)}`);if(result.metadata?.sha256!==sha||result.metadata?.ownerUid!==uid)throw Error('Existing object does not match this import');}
 const entry={path:objectName,url:`https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(objectName)}?alt=media&token=${result.metadata.firebaseStorageDownloadTokens}`,sha,size:Number(result.size)};
 checkpoint[objectName]=entry;saveCheckpoint();console.log('Uploaded',objectName.split('/').slice(-2).join('/'));return entry;
}
async function main(){
 if(uid!=='4JQl6U9FrHOnxPiwptk5pCNxPRX2'||manifest.designs.length!==6||manifest.projects.length!==5)throw Error('Unexpected import scope');
 const options={project,nonInteractive:true};const account=auth.getGlobalDefaultAccount();if(account)auth.setActiveAccount(options,account);await requireAuth(options);
 const user=await getDoc(`users/${uid}`);if(!user)throw Error('Target user missing');
 const roles=user.fields.roles?.arrayValue?.values?.map(v=>v.stringValue)||[];if(!roles.includes('architect'))throw Error('Target is not an architect');
 const oldWs=user.fields.architectWorkspace?.mapValue?.fields||{};
 console.log(JSON.stringify({targetUid:uid,name:user.fields.name?.stringValue,existingProjects:oldWs.projects?.arrayValue?.values?.length||0,addDesigns:6,addProjects:5}));
 if(!process.argv.includes('--apply'))return;
 const prior=await getDoc('product_drafts/'+manifest.designs[0].id);
 if(prior){console.log('Batch already exists; verify instead of adding duplicates.');return;}
 const backup=path.join(root,'workspace-before.json');if(!fs.existsSync(backup))fs.writeFileSync(backup,JSON.stringify({uid,updateTime:user.updateTime,architectWorkspace:user.fields.architectWorkspace||null},null,2));
 const drafts=[];const projects=[];
 const now=new Date().toISOString();
 const escape=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
 for(const d of manifest.designs){
  if(d.images.length<3)throw Error('Design needs three pictures');
  const assets=[];for(let i=0;i<d.images.length;i++)assets.push(await upload(d.images[i],`architect_designs/${uid}/${manifest.batchId}/${d.id}/photo-${i+1}.png`));
  const record={type:'architect_design',role:'architect',ownerRole:'architect',uid,createdBy:uid,title:d.title,fileName:path.basename(d.images[0]),fileNames:d.images.map(p=>path.basename(p)),assetUrl:assets[0].url,assetUrls:assets.map(a=>a.url),assetPath:assets[0].path,assetPaths:assets.map(a=>a.path),category:d.categoryLabel,categoryId:d.categoryId,categoryLabel:d.categoryLabel,subCategoryId:d.subcategoryId||'',subCategory:d.subcategoryLabel,subCategoryLabel:d.subcategoryLabel,tags:[d.categoryLabel,d.location,'concept'],categoryTags:d.categoryTags,features:[],description:d.description,descriptionText:d.description,descriptionHtml:`<p>${escape(d.description)}</p>`,location:d.location,status:'pending',source:'architect_design_upload_workspace',sample:true,batchId:manifest.batchId};
  const f=fields(record);f.createdAt={timestampValue:now};f.updatedAt={timestampValue:now};drafts.push({id:d.id,fields:f});
 }
 for(const p of manifest.projects){
  const assets=[];for(let i=0;i<p.images.length;i++)assets.push(await upload(p.images[i],`architect_projects/${uid}/${manifest.batchId}/${p.id}/asset_${i}.png`));
  projects.push({id:p.id,title:p.title,client:p.client,status:p.status,description:p.description,descriptionHtml:`<p>${escape(p.description)}</p>`,assetUrls:assets.map(a=>a.url),uploadOperationId:p.id});
 }
 for(let attempt=0;attempt<4;attempt++){
  const latest=await getDoc(`users/${uid}`);const ws=latest.fields.architectWorkspace?.mapValue?.fields||{};const current=ws.projects?.arrayValue?.values||[];
  if(current.some(v=>projects.some(p=>p.id===v.mapValue?.fields?.id?.stringValue)))throw Error('Project batch already present; aborting duplicate');
  const next={...ws,projects:{arrayValue:{values:[...current,...projects.map(encode)]}},revision:{integerValue:String(Number(ws.revision?.integerValue||0)+1)}};
  const writes=[{update:{name:`${documents}/users/${uid}`,fields:{architectWorkspace:{mapValue:{fields:next}},updatedAt:{timestampValue:now}}},updateMask:{fieldPaths:['architectWorkspace','updatedAt']},currentDocument:{updateTime:latest.updateTime}},...drafts.map(d=>({update:{name:`${documents}/product_drafts/${d.id}`,fields:d.fields},currentDocument:{exists:false}})),...projects.map(p=>({update:{name:`${documents}/users/${uid}/designerProjectUploadReceipts/${p.id}`,fields:{...fields({operationId:p.id,projectId:p.id,ownerUid:uid}),committedAt:{timestampValue:now}}},currentDocument:{exists:false}}))];
  try{await json(endpoint+':commit','POST',{writes});break;}catch(e){if(![409,412].includes(e.status)||attempt===3)throw e;}
 }
 fs.writeFileSync(path.join(root,'import-result.json'),JSON.stringify({uid,batchId:manifest.batchId,createdAt:now,designIds:drafts.map(d=>d.id),projectIds:projects.map(p=>p.id),designImageCounts:manifest.designs.map(d=>d.images.length),projectImageCounts:projects.map(p=>p.assetUrls.length)},null,2));
 console.log('Committed 6 pending designs, 5 sample projects and 5 upload receipts atomically.');
}
main().catch(e=>{console.error(e.message);process.exitCode=1});

