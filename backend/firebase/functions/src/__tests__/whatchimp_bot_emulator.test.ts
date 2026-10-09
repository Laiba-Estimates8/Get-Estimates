import {test,after} from "node:test";
import {strict as assert} from "node:assert";
import * as admin from "firebase-admin";
import {randomBytes,createHash} from "node:crypto";
import {processBotAction} from "../whatchimp_bot_service";
import {maintainBotOperations,reconcileBotOperation} from "../whatchimp_bot_maintenance";
import {saveInquiryForm, updateInquiry} from "../whatchimp_lead_service";

const enabled=process.env.RUN_WHATCHIMP_EMULATOR==="1";
if(enabled) {
  if(process.env.FIRESTORE_EMULATOR_HOST!=="127.0.0.1:8188" || process.env.GCLOUD_PROJECT!=="demo-whatchimp-bot-tests")throw new Error("Refusing integration tests outside the isolated emulator");
  admin.initializeApp({projectId:"demo-whatchimp-bot-tests"});
}
after(async()=>{if(enabled)await admin.app().delete();});
const identity=()=>randomBytes(32).toString("hex");
const eventId="dummy-event";
const prepare=(contactKey:string,inboundText:string,event=eventId)=>processBotAction({action:"bot_prepare",contactKey,eventId:event,inboundText,phoneNumber:"923000000000"});
const opId=(contact:string,event=eventId)=>`wa_flow_${createHash("sha256").update(contact+":"+event).digest("hex")}`;
const finish=async(contactKey:string,p:Record<string,unknown>,assigned=false,delivered=true,event=eventId)=>{
  const payload={contactKey,eventId:event,token:p.token};
  const claim=await processBotAction({...payload,action:"bot_delivery_claim",assigned});
  await processBotAction({...payload,action:"bot_complete",delivered});
  return claim;
};

test("emulator: lead intake saves once before confirmation, imports form and schedules visit",{skip:!enabled},async()=>{
  const contact=identity();let seq=0;
  const inbound=(input:string)=>processBotAction({action:"bot_prepare",contactKey:contact,eventId:`lead-${++seq}`,inboundText:input,phoneNumber:"923000000000",leadIntake:true,attachments:seq===2?["https://example.com/dummy-reference.jpg"]:[]});
  let result=await inbound("Hello! Can I get more info on this?");
  await finish(contact,result,false,true,`lead-${seq}`);
  const threadId=String(result.threadId);
  await saveInquiryForm(threadId,"dummy-form",{name:"Dummy Customer",phone:"923000000000",site_address:"Dummy Site, Lahore",app_installed:"Yes"},"dummy-staff");
  result=await inbound("4");assert.match(String(result.reply),/kaunsa din/);await finish(contact,result,false,true,`lead-${seq}`);
  result=await inbound("Monday afternoon");
  const thread=(await admin.firestore().collection("support_threads").doc(threadId).get()).data()!;
  const ref=admin.firestore().collection("leads").doc(thread.leadId);
  const lead=(await ref.get()).data()!;
  assert.equal(lead.inquiryStage,"New Lead");assert.equal(lead.visitConfirmed,false);assert.equal(lead.customerName,"Dummy Customer");
  assert.equal(lead.referencePhotos.length,1);assert.match(String(result.reply),new RegExp(thread.leadId));
  const duplicate=await processBotAction({action:"bot_prepare",contactKey:contact,eventId:`lead-${seq}`,inboundText:"Monday afternoon",leadIntake:true});assert.equal(duplicate.duplicate,true);
  const claimed=await finish(contact,result,false,true,`lead-${seq}`);assert.match(String(claimed.reply),/visit abhi confirm nahi hui/);
  await updateInquiry(ref.id,"Contacted","dummy-staff");await updateInquiry(ref.id,"Visit Pending","dummy-staff");
  await assert.rejects(updateInquiry(ref.id,"Visit Scheduled","dummy-staff"));
  const staff=admin.firestore().collection("users").doc("dummy-lead-staff");await staff.set({role:"support"});
  await updateInquiry(ref.id,"Visit Scheduled","dummy-staff",Date.now()+86400000,staff.id);
  assert.equal((await ref.get()).data()?.visitConfirmed,true);
  await updateInquiry(ref.id,"Visit Completed","dummy-staff");await updateInquiry(ref.id,"Estimate Sent","dummy-staff");
  assert.equal((await ref.get()).data()?.status,"Quotation Sent");
  await assert.rejects(saveInquiryForm(threadId,"another-form",{name:"Other"},"dummy-staff"));
});

test("emulator: duplicate concurrent inbound creates one operation and one inbound message",{skip:!enabled},async()=>{
  const contact=identity();const results=await Promise.all([prepare(contact,"1"),prepare(contact,"1")]);
  assert.equal(results.filter(r=>r.duplicate).length,1);
  const first=results.find(r=>!r.duplicate)!;
  assert.equal((await admin.firestore().collection("support_threads").doc(String(first.threadId)).collection("messages").get()).size,1);
  const different=await prepare(contact,"details","event-b");assert.equal(different.busy,true);
  await finish(contact,first);
  assert.equal((await prepare(contact,"1")).duplicate,true);
});

test("emulator: assignment failure saves queue and Retry reuses ticket",{skip:!enabled},async()=>{
  const contact=identity();const p=await prepare(contact,"5");
  const claim=await finish(contact,p,false);assert.match(String(claim.reply),/pending|not been assigned/i);
  const retry=await prepare(contact,"Retry","retry-event");assert.equal(retry.ticketId,p.ticketId);assert.equal(retry.handoff,true);
  const success=await finish(contact,retry,true,true,"retry-event");assert.match(String(success.reply),/assigned/i);
});

test("emulator: staff pause, explicit resume, closure and rating",{skip:!enabled},async()=>{
  const contact=identity();const p=await prepare(contact,"5");await finish(contact,p,true);
  const thread=admin.firestore().collection("support_threads").doc(String(p.threadId));
  assert.equal((await prepare(contact,"hi","human-message")).suppressed,true);
  await thread.update({handlingMode:"bot",botReplyEnabled:true,aiReplyEnabled:true});
  const resumed=await prepare(contact,"Menu","resume");assert.equal(resumed.suppressed,false);await finish(contact,resumed,false,true,"resume");
  const handoff=await prepare(contact,"5","again");await finish(contact,handoff,true,true,"again");
  await thread.update({status:"closed"});
  const solved=await prepare(contact,"Solved","solved");assert.match(String(solved.reply),/rate|rating|experience/i);await finish(contact,solved,false,true,"solved");
  const rating=await prepare(contact,"5","rating");assert.equal(rating.handoff,false);await finish(contact,rating,false,true,"rating");
  assert.equal((await thread.get()).data()?.supportRating,5);
});

test("emulator: expired send is flagged once, reviewed with audit, redacted after 30 days",{skip:!enabled},async()=>{
  const contact=identity();const p=await prepare(contact,"1");
  const ref=admin.firestore().collection("support_message_operations").doc(opId(contact));
  const old=Date.now()-180000;await ref.update({updatedAt:admin.firestore.Timestamp.fromMillis(old)});
  await maintainBotOperations();assert.equal((await ref.get()).data()?.stage,"needs_review");
  assert.equal((await processBotAction({action:"bot_delivery_claim",contactKey:contact,eventId,token:p.token})).duplicate,true);
  const notes=admin.firestore().collection("support_threads").doc(String(p.threadId)).collection("internal_notes");
  await maintainBotOperations();assert.equal((await notes.get()).size,1);
  await reconcileBotOperation(ref.id,"not_sent","dummy-support-user","Verified no provider send; manual follow-up required.");
  assert.equal((await ref.get()).data()?.deliveryStatus,"not_sent");assert.equal((await notes.get()).size,2);
  await ref.update({updatedAt:admin.firestore.Timestamp.fromMillis(Date.now()-31*86400000)});
  await maintainBotOperations();const retained=(await ref.get()).data()!;
  assert.equal(retained.decision,undefined);assert.equal(retained.token,undefined);assert.ok(retained.redactedAt);
  assert.equal((await prepare(contact,"1")).duplicate,true);
});

test("emulator: queued updates preserve attention",{skip:!enabled},async()=>{
  const contact=identity();const p=await prepare(contact,"5");await finish(contact,p,false,false);
  await prepare(contact,"More details","extra");
  const thread=admin.firestore().collection("support_threads").doc(String(p.threadId));
  assert.equal((await thread.get()).data()?.botNeedsAttention,true);
  const ref=admin.firestore().collection("support_message_operations").doc(opId(contact));
  await ref.update({updatedAt:admin.firestore.Timestamp.fromMillis(Date.now()-180000)});
  await maintainBotOperations();assert.equal((await ref.get()).data()?.stage,"needs_review");
});

test("emulator: late completion cannot overwrite the newer delivery failure",{skip:!enabled},async()=>{
  const contact=identity();const first=await prepare(contact,"1");
  await processBotAction({action:"bot_delivery_claim",contactKey:contact,eventId,token:first.token});
  await admin.firestore().collection("support_message_operations").doc(`wa_state_${contact}`).update({activeUntil:admin.firestore.Timestamp.fromMillis(Date.now()-1)});
  const second=await prepare(contact,"5","new-event");await finish(contact,second,false,false,"new-event");
  await processBotAction({action:"bot_complete",contactKey:contact,eventId,token:first.token,delivered:true});
  const thread=(await admin.firestore().collection("support_threads").doc(String(first.threadId)).get()).data()!;
  assert.equal(thread.botNeedsAttention,true);assert.equal(thread.lastDeliveryStatus,"failed_or_unknown");
});
