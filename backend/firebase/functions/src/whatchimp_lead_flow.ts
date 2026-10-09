import {BotDecision, BotFlow, initialFlow, monetaryConcern, nextBotStep, Service} from "./whatchimp_bot_flow";

export const LEAD_STAGES = ["New Lead", "Contacted", "Visit Pending", "Visit Scheduled", "Visit Completed", "Estimate Sent"] as const;
export const LEAD_OPENING = "Assalam-o-Alaikum! Get Estimates mein khush aamdeed. 🏡\n\nApne project ki estimation aur site visit ke liye apni details share karein. Hamari team aap se rabta karke requirements samjhegi aur visit ka munasib waqt tay karegi.\n\nAap ko kis service ki zaroorat hai?\n1. Design guidance\n2. Interior designing\n3. Architecture / house map\n4. Estimate\n5. Support Team";
export const SERVICE_NAMES: Record<Service, string> = {design:"Design guidance",interior:"Interior designing",architecture:"Architecture / house map",estimate:"Estimate"};
const fields = ["name", "phone", "site_address", "app_installed", "preferred_time"] as const;
const questions: Record<string,string> = {
  name:"Aap ka naam kya hai?",
  phone:"Kya isi WhatsApp number par aap se rabta karein? Yes likhein, ya doosra WhatsApp number country code ke saath bhejein.",
  site_address:"Site ka address, area aur city share karein. Location pin bhi bhej sakte hain.",
  app_installed:"Kya Get Estimates app installed hai? Yes / Installing now",
  preferred_time:"Team ke rabtay ya site visit ke liye kaunsa din aur waqt aap ko suit karta hai?",
};
export function leadPhone(value: string): string {
  let digits=value.replace(/[\s()+-]/g,"");
  if(/^03\d{9}$/.test(digits)) digits="92"+digits.slice(1);
  return /^[1-9]\d{9,14}$/.test(digits)?digits:"";
}
/** Only validated, server-associated form data may be supplied as prefill. */
export function leadPrefill(value: Record<string,unknown>): Record<string,string> {
  const result:Record<string,string>={};
  for(const field of fields) if(typeof value[field]==="string") {
    const text=(value[field] as string).trim().slice(0,1000);
    if(text) result[field]=text;
  }
  if(result.phone) result.phone=leadPhone(result.phone);
  if(result.app_installed && !/^(yes|installing now)$/i.test(result.app_installed)) delete result.app_installed;
  return result;
}
export function leadConfirmation(flow:BotFlow):string {
  if(!flow.leadId) throw new Error("lead_reference_required");
  return `Shukriya, ${flow.answers.name}! Aap ki estimation request hamari team ko mil gayi hai. ✅\n\nService: ${SERVICE_NAMES[flow.service!]}\nSite: ${flow.answers.site_address}\nPreferred day/time: ${flow.answers.preferred_time}\nReference: ${flow.leadId}\n\nHamari team aap se rabta karke details aur visit ka waqt confirm karegi. Filhal aap ka preferred time note kiya gaya hai; visit abhi confirm nahi hui.`;
}
export function nextLeadStep(previous:BotFlow|undefined,input:string,options:{phone:string;prefill?:Record<string,unknown>;humanOwned?:boolean;closedByStaff?:boolean;attachment?:boolean;location?:string}):BotDecision {
  if(options.humanOwned || previous && ["queued","assigned","resolution","rating","closed"].includes(previous.phase)) return nextBotStep(previous,input,options);
  const flow:BotFlow=previous?.leadIntake?JSON.parse(JSON.stringify(previous)):{...initialFlow(),leadIntake:true,language:"roman",answers:leadPrefill(options.prefill||{})};
  const imported=leadPrefill(options.prefill||{});
  const suppliedCurrent=!!flow.intakeField && !!imported[flow.intakeField] && !flow.answers[flow.intakeField];
  flow.answers={...imported,...flow.answers};
  const text=input.trim().slice(0,1000);
  const answer=(reply:string,reason:string):BotDecision=>({flow,reply,reason,handoff:false,templateId:"LEAD"});
  if(/^(5|support|agent|human)$/i.test(text) || monetaryConcern(text)) return nextBotStep(flow,"5",options);
  if(!flow.service) {
    const selected=nextBotStep(undefined,text).flow.service;
    if(!selected) return answer(LEAD_OPENING,"lead_service_requested");
    flow.service=selected;flow.phase="collect";
    const missing=fields.find(f=>!flow.answers[f]);
    flow.intakeField=missing;
    if(missing) return answer((selected!=="estimate"?"Apne project ke ideas ke liye hamari Inspiration Gallery visit karein:\nhttps://getestimates.pk/homeowner/\n\n":"")+questions[missing],"lead_question");
  } else if(flow.intakeField && !suppliedCurrent) {
    const field=flow.intakeField;
    if(/^(hi|hello|salam|aoa|menu)$/i.test(text)) return answer(questions[field],"lead_resume");
    let value=text;
    if(field==="phone") {
      value=/^(yes|haan|han|ji|same)$/i.test(text)?leadPhone(options.phone):leadPhone(text);
      if(!value) return answer(questions.phone,"lead_invalid_phone");
    } else if(field==="app_installed") {
      if(/^(yes|haan|installed)$/i.test(text)) value="Yes";
      else if(/^(installing now|installing|abhi install)$/i.test(text)) value="Installing now";
      else return answer(questions.app_installed,"lead_invalid_app_status");
    } else if(field==="site_address" && options.location) value=options.location;
    if(!value || field==="name" && value.length<2) return answer(questions[field],"lead_missing_answer");
    flow.answers[field]=value;
  }
  const missing=fields.find(f=>!flow.answers[f]);
  if(missing){flow.intakeField=missing;return answer(questions[missing],"lead_question");}
  delete flow.intakeField;
  flow.phase="queued";
  // Persistence layer replaces this only after the lead is included in the transaction.
  return {...answer("","lead_ready"),handoff:true};
}
