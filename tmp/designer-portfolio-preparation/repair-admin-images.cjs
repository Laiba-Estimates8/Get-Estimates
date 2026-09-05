const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const base=path.resolve('backend/firebase/rules-tests/node_modules/firebase-tools/lib');
const auth=require(path.join(base,'auth')), {requireAuth}=require(path.join(base,'requireAuth')),api=require(path.join(base,'apiv2'));
const uid='4JQl6U9FrHOnxPiwptk5pCNxPRX2';
const root='https://firestore.googleapis.com/v1/projects/get-estimates-pk/databases/(default)/documents';
const out=path.resolve('output/designer-admin-image-repair-2026-09-05');
async function request(url,body){const r=await fetch(url,{method:body?'POST':'GET',headers:{Authorization:`Bearer ${await api.getAccessToken()}`,'Content-Type':'application/json'},...(body?{body:JSON.stringify(body)}:{})});if(!r.ok)throw Error('Firestore request failed '+r.status);return r.json();}
const string=v=>v?.stringValue||'';
const list=v=>(v?.arrayValue?.values||[]).map(string).filter(Boolean);
const value=s=>({stringValue:s});
const array=arr=>({arrayValue:{values:arr.map(value)}});
(async()=>{
 const options={project:'get-estimates-pk',nonInteractive:true};const account=auth.getGlobalDefaultAccount();if(account)auth.setActiveAccount(options,account);await requireAuth(options);
 const results=await request(root+':runQuery',{structuredQuery:{from:[{collectionId:'product_drafts'}],where:{fieldFilter:{field:{fieldPath:'uid'},op:'EQUAL',value:value(uid)}}}});
 const docs=results.filter(r=>r.document).map(r=>r.document); const targets=[];
 for(const doc of docs){const f=doc.fields;
  if(string(f.type)!=='architect_design'||string(f.ownerRole)!=='architect'||!['pending','draft','rejected'].includes(string(f.status)))continue;
  // Existing admin-managed images remain authoritative; repair missing images only.
  if(string(f.imageUrl)||list(f.imageUrls).length||list(f.galleryImageUrls).length||(f.images?.arrayValue?.values||[]).length)continue;
  const urls=[...new Set([string(f.assetUrl),...list(f.assetUrls)].filter(Boolean))];if(!urls.length)continue;
  for(const url of urls){const r=await fetch(url,{method:'HEAD'});assert.equal(r.status,200);assert.ok(r.headers.get('content-type')?.startsWith('image/'));}
  const fields={imageUrl:value(urls[0]),imageUrls:array(urls),galleryImageUrls:array(urls),thumbnailUrl:value(urls[0]),storagePath:value(string(f.assetPath)||list(f.assetPaths)[0]||'')};
  targets.push({doc,fields,count:urls.length});
 }
 fs.mkdirSync(out,{recursive:true});
 const report={uid,scanned:docs.length,repairable:targets.map(t=>({id:t.doc.name.split('/').pop(),title:string(t.doc.fields.title),images:t.count}))};
 console.log(JSON.stringify(report));
 if(!process.argv.includes('--apply'))return;
 if(!targets.length)return;
 fs.writeFileSync(path.join(out,'before-'+Date.now()+'.json'),JSON.stringify(targets.map(t=>t.doc),null,2));
 await request(root+':commit',{writes:targets.map(t=>({update:{name:t.doc.name,fields:t.fields},updateMask:{fieldPaths:Object.keys(t.fields)},currentDocument:{updateTime:t.doc.updateTime}}))});
 for(const t of targets){const got=await request('https://firestore.googleapis.com/v1/'+t.doc.name);for(const [key,v] of Object.entries(t.doc.fields))assert.deepEqual(got.fields[key],v,'Existing field changed: '+key);for(const [key,v] of Object.entries(t.fields))assert.deepEqual(got.fields[key],v);}
 report.repaired=targets.length;report.verifiedAt=new Date().toISOString();fs.writeFileSync(path.join(out,'verification.json'),JSON.stringify(report,null,2));console.log('Verified '+targets.length+' repaired drafts; existing fields preserved.');
})().catch(e=>{console.error(e.message);process.exitCode=1});
