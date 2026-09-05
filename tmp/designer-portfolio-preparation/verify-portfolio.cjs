const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const root=path.resolve('output/designer-portfolio-2026-09-05');
const m=JSON.parse(fs.readFileSync(path.join(root,'manifest.json'),'utf8'));
const base=path.resolve('backend/firebase/rules-tests/node_modules/firebase-tools/lib');
const auth=require(path.join(base,'auth'));const {requireAuth}=require(path.join(base,'requireAuth'));const api=require(path.join(base,'apiv2'));
const endpoint='https://firestore.googleapis.com/v1/projects/get-estimates-pk/databases/(default)/documents/';
async function get(p){const r=await fetch(endpoint+p,{headers:{Authorization:`Bearer ${await api.getAccessToken()}`}});if(!r.ok)throw Error('Read failed '+r.status);return r.json();}
function plain(v){if(v.stringValue!==undefined)return v.stringValue;if(v.booleanValue!==undefined)return v.booleanValue;if(v.integerValue!==undefined)return Number(v.integerValue);if(v.timestampValue)return v.timestampValue;if(v.arrayValue)return (v.arrayValue.values||[]).map(plain);if(v.mapValue)return Object.fromEntries(Object.entries(v.mapValue.fields||{}).map(([k,x])=>[k,plain(x)]));return null;}
(async()=>{
 const options={project:'get-estimates-pk',nonInteractive:true};const account=auth.getGlobalDefaultAccount();if(account)auth.setActiveAccount(options,account);await requireAuth(options);
 const user=await get('users/'+m.uid);const rawProjects=user.fields.architectWorkspace.mapValue.fields.projects.arrayValue.values;const projects=rawProjects.map(plain);
 const before=JSON.parse(fs.readFileSync(path.join(root,'workspace-before.json'),'utf8'));const old=before.architectWorkspace?.mapValue?.fields?.projects?.arrayValue?.values||[];assert.deepEqual(rawProjects.slice(0,old.length),old);
 const drafts=await Promise.all(m.designs.map(d=>get('product_drafts/'+d.id).then(doc=>plain({mapValue:{fields:doc.fields}}))));
 const added=m.projects.map(p=>{const hits=projects.filter(x=>x.id===p.id);assert.equal(hits.length,1);assert.equal(hits[0].title,p.title);assert.equal(hits[0].status,p.status);assert.equal(hits[0].client,p.client);assert.ok(hits[0].description.includes('sample'));assert.ok(Object.keys(hits[0]).every(k=>['id','title','client','status','description','descriptionHtml','assetUrls','uploadOperationId'].includes(k)), 'Project must remain editable by current app');return hits[0];});
 for(const d of drafts){assert.equal(d.uid,m.uid);assert.equal(d.status,'pending');assert.equal(d.assetUrls.length,3);assert.equal(new Set(d.assetUrls).size,3);assert.ok(d.description.includes('Sample'));}
 const receipts=await Promise.all(m.projects.map(p=>get(`users/${m.uid}/designerProjectUploadReceipts/${p.id}`)));assert.equal(receipts.length,5);
 const urls=[...drafts.flatMap(d=>d.assetUrls),...added.flatMap(p=>p.assetUrls)];let verified=0;
 for(let i=0;i<urls.length;i+=5){await Promise.all(urls.slice(i,i+5).map(async url=>{const r=await fetch(url,{method:'HEAD'});assert.equal(r.status,200);assert.ok(r.headers.get('content-type')?.startsWith('image/'));assert.ok(Number(r.headers.get('content-length'))>0);verified++;}));}
 const pub=plain({mapValue:{fields:(await get('architect_public_profiles/'+m.uid)).fields}});
 const projected=(pub.projects||[]).filter(p=>m.projects.some(x=>x.id===p.id));assert.equal(projected.length,5,'Public projection is not current yet');
 const report={uid:m.uid,verifiedAt:new Date().toISOString(),addedDesigns:drafts.map(d=>({title:d.title,status:d.status,images:d.assetUrls.length,category:d.categoryId,subcategory:d.subCategoryId})),addedProjects:added.map(p=>({title:p.title,location:p.client,status:p.status,images:p.assetUrls.length})),existingProjectsPreserved:old.length,totalProjects:projects.length,verifiedImageLinks:verified,receipts:receipts.length,publicProjectsVerified:projected.length};
 fs.writeFileSync(path.join(root,'verification.json'),JSON.stringify(report,null,2));console.log(JSON.stringify(report,null,2));
})().catch(e=>{console.error(e.message);process.exitCode=1});

