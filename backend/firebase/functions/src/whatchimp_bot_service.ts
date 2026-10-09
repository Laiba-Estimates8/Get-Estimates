import * as admin from "firebase-admin";
import {createHash, randomUUID} from "node:crypto";
import {BotDecision, BotFlow, message, nextBotStep} from "./whatchimp_bot_flow";
import {leadConfirmation, nextLeadStep} from "./whatchimp_lead_flow";

const clean = (value: unknown, length=4000):string => typeof value === "string" ? value.trim().slice(0,length) : "";
const hash = (value:string):string => createHash("sha256").update(value).digest("hex");
/** Called only after ingress HMAC verification. No client may claim operations. */
export async function processBotAction(body:Record<string,unknown>):Promise<Record<string,unknown>> {
  const db=admin.firestore();
  const contact=clean(body.contactKey,64);
  const event=clean(body.eventId,180);
  if (!/^[a-f0-9]{64}$/.test(contact) || !event) throw new Error("invalid_bot_identity");
  const threadId=`whatchimp_${contact.slice(0,40)}`;
  const threadRef=db.collection("support_threads").doc(threadId);
  // Existing server-only collection: no new client-readable control records.
  const stateRef=db.collection("support_message_operations").doc(`wa_state_${contact}`);
  const operationRef=db.collection("support_message_operations").doc(`wa_flow_${hash(contact+":"+event)}`);
  const now=admin.firestore.Timestamp.now();
  const action=clean(body.action,40);
  return db.runTransaction(async transaction=>{
    const [stateSnap,opSnap,threadSnap]=await Promise.all([transaction.get(stateRef),transaction.get(operationRef),transaction.get(threadRef)]);
    const state=stateSnap.data() || {};
    const operation=opSnap.data() || {};
    const thread=threadSnap.data() || {};
    if(action==="bot_prepare") {
      if(opSnap.exists) return {ok:true,duplicate:true,threadId,stage:operation.stage};
      if(state.activeUntil?.toMillis() > now.toMillis()) return {ok:false,busy:true};
      const token=randomUUID();
      const input=clean(body.inboundText);
      const attachments=Array.isArray(body.attachments) ? body.attachments.slice(0,10).map(v=>clean(v,1500)).filter(Boolean):[];
      const referencePhotos=[...new Set([...(Array.isArray(state.referencePhotos)?state.referencePhotos:[]),...attachments])].slice(-100);
      const closed=["closed","resolved"].includes(thread.status);
      const paused=thread.handlingMode==="human" || thread.botReplyEnabled===false || thread.aiReplyEnabled===false;
      const pendingRetry=state.flow?.phase==="queued" && thread.assignmentStatus==="pending" && /^retry$/i.test(input);
      let currentFlow=state.flow as BotFlow | undefined;
      if(currentFlow?.phase==="assigned" && thread.handlingMode==="bot" && thread.botReplyEnabled===true && thread.aiReplyEnabled===true && !closed) currentFlow={...currentFlow,phase:"menu"};
      const stepOptions={humanOwned:paused&&!closed&&!pendingRetry,closedByStaff:closed,attachment:attachments.length>0};
      const decision=body.leadIntake===true || currentFlow?.leadIntake ? nextLeadStep(currentFlow,input,{
        ...stepOptions,phone:clean(body.phoneNumber,20),prefill:thread.leadIntakePrefill,
        location:clean(body.locationText,300),
      }):nextBotStep(currentFlow,input,stepOptions);
      if(decision.reason==="lead_ready") {
        const leadId=`GE-${hash(contact+":"+event).slice(0,16).toUpperCase()}`;
        decision.flow.leadId=leadId;
        transaction.create(db.collection("leads").doc(leadId),{
          customerName:decision.flow.answers.name,phone:decision.flow.answers.phone,
          address:decision.flow.answers.site_address,service:decision.flow.service,
          appInstalled:decision.flow.answers.app_installed,preferredTime:decision.flow.answers.preferred_time,
          status:"New",inquiryStage:"New Lead",assignedTo:null,
          providerAssignedTo:null,assignmentStatus:"pending",leadSource:"Social media",
          sourceChannel:"whatchimp",conversationId:threadId,reference:leadId,
          referencePhotos,createdBy:"whatchimp_bot",createdAt:now,updatedAt:now,
          visitConfirmed:false,
        });
        decision.reply=leadConfirmation(decision.flow);
      }
      if(decision.handoff && !decision.flow.ticketId) decision.flow.ticketId=`GE-${hash(contact+":"+event).slice(0,12).toUpperCase()}`;
      const ticketId=decision.flow.ticketId || clean(thread.supportTicketId,120);
      const suppressed=!decision.reply;
      transaction.set(stateRef,{flow:decision.flow,referencePhotos,activeEvent:event,activeUntil:admin.firestore.Timestamp.fromMillis(now.toMillis()+(suppressed?0:60000)),updatedAt:now},{merge:true});
      if(decision.flow.leadId && decision.reason!=="lead_ready" && attachments.length) transaction.update(db.collection("leads").doc(decision.flow.leadId),{referencePhotos,updatedAt:now});
      transaction.create(operationRef,{threadId,eventId:event,token,decision,stage:suppressed?"complete":"prepared",createdAt:now,updatedAt:now,transport:"whatchimp_bot_v2"});
      transaction.set(threadRef,{
        subject:decision.flow.service?`WhatsApp - ${decision.flow.service}`:thread.subject || "WhatsApp Conversation",
        status:decision.handoff?"open":thread.status || "open",
        threadType:"whatsapp_support",sourceApp:"whatsapp",sourceChannel:"whatchimp",requesterRole:"whatsapp_customer",customerName:thread.customerName || "WhatsApp Customer",
        providerContactKey:contact,supportTicketId:ticketId,lastMessage:input || "Attachment received",
        lastCustomerMessageAt:now,sessionExpiresAt:admin.firestore.Timestamp.fromMillis(now.toMillis()+86400000),
        unreadCount:admin.firestore.FieldValue.increment(1),updatedAt:now,createdAt:thread.createdAt || now,
        botFlowVersion:2,botService:decision.flow.service || "",botRequestSummary:decision.flow.answers,
        ...(decision.flow.leadId?{leadId:decision.flow.leadId}:{}),
        botNeedsAttention:suppressed?Boolean(thread.botNeedsAttention):true,botOperationStatus:suppressed?(thread.botOperationStatus || "agent_owned"):"processing",
        ...(decision.flow.rating ? {supportRating:decision.flow.rating}:{}),
        ...(decision.handoff?{handlingMode:"human",botReplyEnabled:false,aiReplyEnabled:false,assignmentStatus:"pending",handoffReason:decision.reason}:{}),
        ...(/\burgent\b|فوری/i.test(input)?{urgent:true}:{}),
      },{merge:true});
      transaction.set(threadRef.collection("messages").doc(`in_${hash(event)}`),{senderId:"whatchimp_customer",senderType:"customer",text:input || "Attachment received",attachments,sourceChannel:"whatchimp",providerMessageId:event,createdAt:now});
      const phone=clean(body.phoneNumber,20).replace(/\D/g,"");
      if(/^\d{10,15}$/.test(phone)) transaction.set(db.collection("support_provider_destinations").doc(threadId),{phoneE164:phone,provider:"whatchimp",updatedAt:now},{merge:true});
      return {ok:true,threadId,token,ticketId,reply:decision.reply,handoff:decision.handoff,reason:decision.reason,suppressed,language:decision.flow.language};
    }
    if(!opSnap.exists || clean(body.token,80)!==operation.token) return {ok:false,error:"invalid_operation"};
    const decision=operation.decision as BotDecision;
    if(action==="bot_delivery_claim") {
      // The claim is persisted BEFORE the external send. Never automatically
      // resend an ambiguous/crashed send: staff can reconcile its outcome.
      if(operation.stage!=="prepared") return {ok:true,duplicate:true,stage:operation.stage};
      if(state.activeEvent!==event) return {ok:false,error:"superseded_operation"};
      const assigned=body.assigned===true;
      const reply=decision.reason==="lead_ready"?decision.reply:decision.handoff?message(assigned?"S02":"S03",decision.flow.language,{ticket_id:decision.flow.ticketId!}):decision.reply;
      transaction.update(operationRef,{stage:"delivery_started",reply,assigned,updatedAt:now});
      if(decision.handoff) {
        if(decision.flow.leadId) transaction.update(db.collection("leads").doc(decision.flow.leadId),{
          assignmentStatus:assigned?"assigned":"pending",
          providerAssignedTo:assigned?clean(body.assignedMemberId,80)||null:null,updatedAt:now,
        });
        decision.flow.phase=assigned?"assigned":"queued";
        transaction.update(threadRef,{assignmentStatus:assigned?"assigned":"pending",assignmentError:assigned?"":clean(body.assignmentError,100) || "assignment_failed",updatedAt:now});
        transaction.set(stateRef,{flow:decision.flow},{merge:true});
      }
      return {ok:true,reply};
    }
    if(action==="bot_complete") {
      if(operation.stage==="complete") return {ok:true,duplicate:true};
      if(operation.stage!=="delivery_started") return {ok:false,error:"invalid_stage"};
      const delivered=body.delivered===true;
      transaction.update(operationRef,{stage:"complete",deliveryStatus:delivered?"accepted":"failed_or_unknown",updatedAt:now});
      transaction.set(threadRef.collection("messages").doc(`bot_${hash(event)}`),{senderId:"support_ai",senderType:"assistant",text:operation.reply,deliveryStatus:delivered?"accepted":"failed_or_unknown",transport:"whatchimp",sourceChannel:"whatchimp",createdAt:now});
      if(state.activeEvent===event) transaction.update(threadRef,{lastDeliveryStatus:delivered?"accepted":"failed_or_unknown",botNeedsAttention:!delivered || (decision.handoff && !operation.assigned),botOperationStatus:delivered?"complete":"delivery_needs_review",updatedAt:now});
      if(state.activeEvent===event) transaction.set(stateRef,{activeUntil:now},{merge:true});
      return {ok:true,threadId};
    }
    return {ok:false,error:"unknown_action"};
  });
}
