import * as admin from "firebase-admin";

const RETENTION_MS=30*24*60*60*1000;
/** No provider calls or automatic resend. Keep deduplication tombstones indefinitely. */
export async function maintainBotOperations(nowMs=Date.now()):Promise<{reviewed:number;redacted:number}> {
  const db=admin.firestore();
  const cursorRef=db.collection("support_message_operations").doc("wa_maintenance_cursor");
  const cursor=(await cursorRef.get()).data()?.lastId;
  let query=db.collection("support_message_operations").where("transport","==","whatchimp_bot_v2").orderBy(admin.firestore.FieldPath.documentId()).limit(200);
  if(typeof cursor==="string" && cursor) query=query.startAfter(cursor);
  const page=await query.get();
  let reviewed=0,redacted=0;
  for(const snap of page.docs) {
    const result=await db.runTransaction(async tx=>{
      const latest=await tx.get(snap.ref);const op=latest.data();if(!op)return "skip";
      const age=nowMs-(op.updatedAt?.toMillis?.() ?? nowMs);
      const threadRef=db.collection("support_threads").doc(op.threadId);
      const thread=await tx.get(threadRef);
      if((["prepared","delivery_started"].includes(op.stage) || (op.stage==="complete" && op.deliveryStatus==="failed_or_unknown")) && age>120000) {
        const now=admin.firestore.Timestamp.fromMillis(nowMs);
        tx.update(snap.ref,{stage:"needs_review",previousStage:op.stage,reviewReason:"interrupted_or_unknown_delivery",updatedAt:now});
        if(thread.exists) {
          tx.update(threadRef,{botNeedsAttention:true,botOperationStatus:"delivery_needs_review",updatedAt:now});
          tx.set(threadRef.collection("internal_notes").doc(snap.id),{text:"Bot delivery needs review. Check the provider conversation before composing a replacement; the original may already have been sent.",operationId:snap.id,source:"whatchimp_bot_reconciliation",createdAt:now});
        }
        return "reviewed";
      }
      if(op.stage==="complete" && age>RETENTION_MS && !op.redactedAt) {
        tx.update(snap.ref,{decision:admin.firestore.FieldValue.delete(),reply:admin.firestore.FieldValue.delete(),token:admin.firestore.FieldValue.delete(),reviewNote:admin.firestore.FieldValue.delete(),redactedAt:admin.firestore.Timestamp.fromMillis(nowMs)});
        return "redacted";
      }
      return "skip";
    });
    if(result==="reviewed")reviewed++;if(result==="redacted")redacted++;
  }
  await cursorRef.set({lastId:page.size===200?page.docs[page.size-1].id:"",updatedAt:admin.firestore.Timestamp.fromMillis(nowMs)});
  return {reviewed,redacted};
}

/** Invoked after support-role authorization; records a human review, never resends. */
export async function reconcileBotOperation(operationId:string, outcome:string, staffUid:string, note:string):Promise<void> {
  if(!/^wa_flow_[a-f0-9]{64}$/.test(operationId) || !["accepted","not_sent"].includes(outcome) || !staffUid || !note.trim()) throw new Error("invalid_reconciliation");
  const db=admin.firestore();const ref=db.collection("support_message_operations").doc(operationId);
  await db.runTransaction(async tx=>{
    const snap=await tx.get(ref);const op=snap.data();
    if(!op || op.stage!=="needs_review")throw new Error("operation_not_awaiting_review");
    const threadRef=db.collection("support_threads").doc(op.threadId);
    const thread=await tx.get(threadRef);
    const related=await tx.get(db.collection("support_message_operations").where("threadId","==",op.threadId).limit(500));
    const now=admin.firestore.Timestamp.now();
    tx.update(ref,{stage:"complete",deliveryStatus:outcome,reviewedBy:staffUid,reviewNote:note.trim().slice(0,1000),updatedAt:now});
    if(thread.exists)tx.set(threadRef.collection("internal_notes").doc(`${operationId}_review`),{text:note.trim().slice(0,1000),outcome,staffUid,operationId,createdAt:now});
    const stillPending=related.size===500 || thread.data()?.assignmentStatus==="pending" || related.docs.some(other=>other.id!==operationId && (["prepared","delivery_started","needs_review"].includes(other.data().stage) || other.data().deliveryStatus==="failed_or_unknown"));
    if(thread.exists)tx.update(threadRef,{botNeedsAttention:stillPending,botOperationStatus:stillPending?"delivery_needs_review":"reviewed",updatedAt:now});
  });
}
