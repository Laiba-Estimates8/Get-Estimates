# WhatChimp implementation status — 18 September 2026

## Production state
Bot v2 remains disabled (WHATCHIMP_FLOW_VERSION=1). The user-approved Cloud Functions Admin role was saved and verified for the deployment account. All three direct runtime secret-access bindings were saved and verified. Firebase deployment then completed successfully for whatchimpConversationIngress, runWhatChimpSubscriberAction, reviewWhatChimpBotOperation and reconcileWhatChimpBotOperations in us-central1. Worker code has not been deployed; live callback authentication and end-to-end reply routing remain unverified.

Cloudflare login is verified for the existing account and Worker. A matching WHATCHIMP_WEBHOOK_SECRET was installed in Firebase Secret Manager (version 1) and the existing Worker. This is a live secret configuration change, not a code release. No customer/test messages were sent. The authorized test recipient is recorded in the conversation, not copied into this document.

## Provider templates
| Template | ID | Last observed status |
| --- | --- | --- |
| ge_welcome_vtwo | 444686 | Approved |
| ge_design_guidance_vtwo | 444687 | Submitted after gallery/footer revision |
| ge_interior_designing_vtwo | 444688 | Submitted; view confirms footer removed, no gallery in this older copy |
| ge_architecture_maps_vtwo | 444690 | Submitted after gallery/footer revision |
| ge_design_inspiration | 444718 | Submitted |
| ge_interior_inspiration | 444720 | Submitted |
| ge_architecture_inspiration | 444721 | Submitted |
| ge_estimate_requirements | 444723 | Pending |
| ge_support_request_received | 444724 | Pending |

All five new variants were saved and verified in WhatChimp. The three inspiration variants include https://getestimates.pk/homeowner/ and omit the two navigation footer lines. Original design and architecture copies were also revised and resubmitted. Submitted/Pending do not mean approved. Original interior was observed without the footer; its gallery variant is the intended replacement. The welcome's numbered main-menu option 5 is intentionally retained. Do not claim every legacy account template has been audited.

The 28-message local catalogue and review PDF omit the requested navigation footer lines. The gallery destination itself was not successfully verified. Templates do not establish reply routing.

## Routing findings
The saved incoming-message webhook toggle is OFF, confirmed again after inspecting settings. Outgoing, message-status and conversation-status webhooks are also OFF. No settings were published. Incoming forwarding being disabled prevents the external Worker receiving replies through this route. The observed provider settings expose a URL, but no custom signature/header controls; compatibility with the Worker's required HMAC headers remains unverified. Do not enable an unauthenticated endpoint or claim a verified callback contract.

## Local implementation and verification
- Firebase TypeScript build and Worker typecheck passed.
- 18 pure flow tests, 6 real Firestore emulator integration tests, and 2 provider-response tests passed.
- Integration coverage: duplicate/concurrent operations, failed assignment/retry, staff pause/resume/closure, crash review, retention/redaction, unresolved attention and stale completion protection.
- Added a 15-minute scheduled operation scan that flags ambiguous operations without resending; role-authorized staff review callable; internal audit notes; 30-day duplicate-operation payload redaction while retaining deduplication tombstones.
- Office Suite provider actions mirror confirmed assignment/resolve/reopen into shared support state locally. Changes made directly in the WhatChimp dashboard remain unsynchronized.
- Root schema, compatibility and migration docs updated. Existing root access rules already deny clients the operation/state collections; no rules/index/storage policy changes were needed.
- Graph impact checked; mixed unrelated work and stale/unindexed paths prevent exhaustive graph claims. Targeted source review supplements graph results.

## Remaining activation work
1. Deployment permissions are resolved and the four targeted backend functions are deployed. Verify real provider callbacks and responses before deploying/activating the Worker. The existing documented FABRICATOR_APPLE_APP_ID=6798559217 remains in local deployment dotenv.
2. Verify the actual incoming callback envelope, event identifier and supported authentication mechanism; connect forwarding only once replacement is ready.
3. Verify provider send/assignment acceptance bodies, external agent ownership/status synchronization and conflicting greeting behavior using only the authorized test contact.
4. Deploy the Worker with v2 gated off, run controlled end-to-end tests, then enable v2 only after acceptance passes.
5. Wait for approval of revised templates and select the clean versions.

## Limits
No general rollout or end-to-end success is claimed. There is no dedicated review dashboard; review is through an authorized callable and audit notes. Recovery scans 200 operations per run, so scan latency grows with retained tombstones. Redaction covers duplicate operation payload only; original conversation/attachment retention is unchanged. Staff closure is evaluated on the next customer message; no proactive resolution notice is scheduled. The bot provides deterministic brief collection/general guidance, not attachment analysis or specialist consultation. Automated pricing is absent.



## Latest deployment verification
Cloud Functions Admin was explicitly approved and saved. Firebase returned Successful create operation for all four target functions and Deploy complete with exit code 0. No Worker release, customer messages or full bot activation occurred. Existing local tests remain the last code verification; this deployment did not substitute for live routing tests.


## Native menu routing saved - 18 September 2026
The existing greeting remains unchanged. Five exact-match native WhatChimp keyword flows were created, connected to Text response blocks, saved, and verified in the persisted Keyword Replies list:

| Keyword | Flow | ID |
| --- | --- | --- |
| 1 | Design Guidance | 2121642 |
| 2 | Interior Designing | 2121643 |
| 3 | Architecture Maps | 2121653 |
| 4 | Estimate Requirements | 2121676 |
| 5 | Support Team | 2121679 |

Options 1-3 include the Inspiration Gallery link. All five replies omit the requested navigation footer. Option 4 asks for name, WhatsApp confirmation, site address, work scope, measurements, attachments, app-install status and preferred call/visit time; it does not claim a confirmed appointment or persisted CRM lead. Option 5 assigns Support Team (16887) and Tahoor Zia (307801), then sends an acknowledgement. Assignment settings and the connecting edge were observed in the editor before save.

These are native keyword Text replies, separate from Meta-approved message templates and the disabled Worker v2 flow. No Worker deployment or callback change was made. Real inbound test messages were requested from the authorized test contact; end-to-end delivery and resulting assignment are pending. Browser connection timed out opening the test conversation. Structured lead creation and visit scheduling remain outstanding.

## Lead intake extension — local verification only
The new candidate includes Roman Urdu one-question intake, validated staff-associated prefill, atomic lead saving and a post-save reference response. Office Suite has a local inquiry panel for six ordered stages and explicit staff visit scheduling. Existing collection policies were reviewed; no root rule/index/storage policy changes were needed.

24 pure flow tests and 7 Firestore emulator integration tests passed, plus Firebase build and Worker typecheck. These do not prove provider delivery or a Meta lead connection. WhatChimp's connected Get Estimates (Read-Only) ad account showed no campaigns in its table, and Data Collection showed no input flows. This is scoped to the observed account, not proof that no Meta ads exist.

The exact ad/form is still unidentified. Staff prefill import is implemented, but automatic Meta form submission ingestion is not. Actual location payload mapping, repeat-project lifecycle, external ownership synchronization and end-to-end tests remain outstanding. No new candidate deployment, Worker activation or customer message occurred in this revision.
Office Suite scoped Flutter analysis passed with no issues for the new feature and the modified lead screen. Browser acceptance is outstanding.

## Video-based routing decision — 18 September 2026
Reviewed the supplied video's extracted frames detail-01/03/05/08/10/13/16. Ads Manager shows a WhatsApp destination preview; Apply now opens a form inside the WhatsApp preview. Visible fields: Name, WhatsApp Number, Site Address, Get Estimate App Installed? (Yes / Installing now). The recording does not demonstrate a completed submission or its webhook payload.

Decision: do not depend on a campaign name to design the journey. An authenticated, recognizable submission from this estimation form should create an estimation lead immediately, preserving the four submitted fields and form/message identity for deduplication. Preferred time is follow-up enrichment, not a prerequisite for preserving the submitted lead. Ask only missing details. For this form default service to Estimate; retain menu options 1–5 for ordinary chats. Ask for preferred contact/visit day and time, then update the same lead. Confirm the visit only after staff assignment and scheduling. If only an ad chat message arrives without structured form data, use one-question-at-a-time collection and never pretend submitted details were received.

This refines the local candidate, which currently persists only after every intake answer. Submission-event parsing, early lead persistence, enrichment and real delivery tests must be implemented before calling this decision live. The exact provider submission envelope/authentication still needs verification; campaign identification is not itself a business-flow blocker. No live configuration or code behavior was changed by this video review.

## Lead backend deployment attempt — 18 September 2026
User explicitly requested activation of the new flow. Targeted Firebase deployment includes whatchimpConversationIngress, updateWhatChimpLead and importWhatChimpLeadForm. Predeploy TypeScript build passed; source uploaded; cloud create/update operations started. Completion is pending.

WhatChimp settings again showed incoming/outgoing/status callbacks disabled. Incoming toggle was enabled locally only to inspect its URL field; Publish Changes was never clicked. The panel exposes a URL and no signing/header configuration. Attempted to restore the local toggle, but the browser timed out, so its unsaved visual state is uncertain. Do not publish this form until compatibility is resolved. The Worker requires timestamp/HMAC headers, and there is no verified provider contract producing these headers. Existing native keyword replies remain separate. No Worker activation or customer test message was sent.

### Confirmed deployment result
Firebase CLI exited 0 with Deploy complete: whatchimpConversationIngress updated successfully; updateWhatChimpLead and importWhatChimpLeadForm created successfully in us-central1. This deploys the existing tested full-intake candidate, not the later proposed immediate-form-submission enrichment revision. Worker remains version 1; no webhook setting published; no end-to-end customer test performed. Native menu flows remain separate. Full activation is incomplete because provider authentication, form submission mapping and browser access are unresolved.
