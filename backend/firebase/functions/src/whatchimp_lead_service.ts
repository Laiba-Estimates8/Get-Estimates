import * as admin from "firebase-admin";
import {LEAD_STAGES, leadPrefill} from "./whatchimp_lead_flow";

/** Called by authenticated staff actions, never directly by a customer. */
export async function updateInquiry(leadId:string,stage:string,actor:string,visitAt?:number,assignedTo?:string):Promise<void> {
  if(!/^GE-[A-F0-9]{16}$/.test(leadId) || !LEAD_STAGES.includes(stage as typeof LEAD_STAGES[number])) throw new Error("invalid_lead_or_stage");
  const db=admin.firestore();
  const ref=db.collection("leads").doc(leadId);
  await db.runTransaction(async tx=>{
    const snap=await tx.get(ref);const lead=snap.data();
    if(!lead || lead.sourceChannel!=="whatchimp") throw new Error("lead_not_found");
    const current=LEAD_STAGES.indexOf(lead.inquiryStage);
    const next=LEAD_STAGES.indexOf(stage as typeof LEAD_STAGES[number]);
    if(next!==current && next!==current+1) throw new Error("invalid_stage_transition");
    const assignee=assignedTo || lead.assignedTo;
    if(assignedTo) {
      const staff=await tx.get(db.collection("users").doc(assignedTo));
      const roles=[staff.data()?.role,...(Array.isArray(staff.data()?.roles)?staff.data()!.roles:[])].map(v=>String(v).toLowerCase());
      if(!staff.exists || !roles.some(r=>["support","cx","admin","superadmin","super_admin","operationsmanager","mag","sales","fse"].includes(r))) throw new Error("invalid_staff_assignee");
    }
    const date=visitAt===undefined?lead.visitAt?.toMillis():visitAt;
    if(stage==="Visit Scheduled" && (!assignee || !Number.isFinite(date) || date<=Date.now())) throw new Error("future_visit_and_assignee_required");
    if(visitAt!==undefined && stage!=="Visit Scheduled") throw new Error("visit_time_only_when_scheduling");
    const status=["New","In Progress","In Progress","In Progress","Visit Complete","Quotation Sent"][next];
    tx.update(ref,{inquiryStage:stage,status,updatedAt:admin.firestore.Timestamp.now(),updatedBy:actor,
      ...(assignedTo?{assignedTo}:{}),
      ...(stage==="Visit Scheduled"?{visitAt:admin.firestore.Timestamp.fromMillis(date),visitConfirmed:true}:{}),
    });
    tx.set(db.collection("support_threads").doc(lead.conversationId).collection("internal_notes").doc(),{
      text:`Lead ${leadId}: ${lead.inquiryStage} → ${stage}`,authorId:actor,createdAt:admin.firestore.Timestamp.now(),
    });
  });
}

/** Explicit association prevents matching unrelated projects merely by phone. */
export async function saveInquiryForm(threadId:string,formId:string,fields:Record<string,unknown>,actor:string):Promise<void> {
  if(!/^whatchimp_[a-f0-9]{40}$/.test(threadId) || !/^[a-zA-Z0-9_-]{1,100}$/.test(formId)) throw new Error("invalid_form_identity");
  const ref=admin.firestore().collection("support_threads").doc(threadId);
  await admin.firestore().runTransaction(async tx=>{
    const snap=await tx.get(ref);if(!snap.exists) throw new Error("conversation_not_found");
    if(snap.data()?.leadId) throw new Error("lead_already_saved");
    const existing=snap.data()?.leadIntakePrefill || {};
    if(snap.data()?.leadFormId && snap.data()?.leadFormId!==formId) throw new Error("different_project_form_requires_review");
    tx.update(ref,{leadFormId:formId,leadIntakePrefill:{...leadPrefill(fields),...existing},leadFormImportedBy:actor,updatedAt:admin.firestore.Timestamp.now()});
  });
}
