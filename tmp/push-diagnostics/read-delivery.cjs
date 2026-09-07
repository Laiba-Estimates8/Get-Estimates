const fs=require('fs'),path=require('path'),{createRequire}=require('module');const req=createRequire(path.join(process.cwd(),'backend/firebase/functions/package.json'));const {OAuth2Client}=req('google-auth-library');
(async()=>{const cfg=JSON.parse(fs.readFileSync(path.join(require('os').homedir(),'.config/configstore/firebase-tools.json'),'utf8'));const c=new OAuth2Client();c.setCredentials({access_token:cfg.tokens.access_token});
const calls=[
['LOGS',{url:'https://logging.googleapis.com/v2/entries:list',method:'POST',data:{resourceNames:['projects/get-estimates-pk'],filter:'resource.labels.service_name="sendpushonnotificationcreate" AND timestamp>="2026-09-05T00:00:00Z"',orderBy:'timestamp desc',pageSize:20}}],
['INVOKER_POLICY',{url:'https://run.googleapis.com/v2/projects/get-estimates-pk/locations/us-central1/services/sendpushonnotificationcreate:getIamPolicy'}],
['TRIGGER',{url:'https://eventarc.googleapis.com/v1/projects/get-estimates-pk/locations/nam5/triggers/sendpushonnotificationcreate-407585'}]
];for(const [label,opts]of calls){try{const{data}=await c.request({...opts,timeout:20000});console.log(label,JSON.stringify(label==='LOGS'?data.entries?.map(e=>({time:e.timestamp,severity:e.severity,status:e.httpRequest?.status,text:e.textPayload,json:e.jsonPayload})):data));}catch(e){console.log(label,e.response?.status,e.response?.data?.error?.message||e.message);}}
})().catch(e=>console.log(e.message));
