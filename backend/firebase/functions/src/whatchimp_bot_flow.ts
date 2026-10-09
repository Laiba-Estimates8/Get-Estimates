import {BOT_TEMPLATES} from "./whatchimp_bot_templates";

export type Service = "design" | "interior" | "architecture" | "estimate";
export type Language = "en" | "roman" | "ur";
export interface BotFlow {
  version: 2;
  phase: "menu" | "collect" | "review" | "queued" | "assigned" | "resolution" | "rating" | "closed";
  service?: Service;
  step: number;
  language: Language;
  answers: Record<string, string>;
  ticketId?: string;
  rating?: number;
  leadIntake?: boolean;
  intakeField?: string;
  leadId?: string;
}
export interface BotDecision {
  flow: BotFlow;
  reply: string;
  handoff: boolean;
  reason: string;
  templateId: string;
}
export const initialFlow = (): BotFlow => ({version: 2, phase: "menu", step: 0, language: "en", answers: {}});
const serviceIds: Record<Service, [string, string, string]> = {
  design: ["D01", "D02", "D04"], interior: ["I01", "I02", "I04"],
  architecture: ["A01", "A02", "A03"], estimate: ["E01", "E02", "E03"],
};
const names: Record<Service, string> = {design: "Design guidance", interior: "Interior designing", architecture: "Architecture / house maps", estimate: "Estimate requirements"};
const money = /\b(price|pricing|cost|quote|quotation|rate|discount|budget|charges|payment|qeemat|keemat|pais[ae]|kitn[ae].*(?:ka|ki|lage)|mehnga|sasta)\b|قیمت|قیمتیں|خرچ|بجٹ|رعایت|رقم/i;
const human = /^(?:5|۵|٥)$|\b(human|agent|support|talk to|call me|team se|baat kar|rabta)\b|سپورٹ|رابطہ|بات کر/i;
const greeting = /^(hi|hello|hey|salam|assalam[- ]?o[- ]?alaikum|aoa|السلام علیکم)[.!\s]*$|^hello!?\s*can i get more info on this\?*$/i;
export function monetaryConcern(text: string): boolean { return money.test(text); }
export function renderTemplate(id: string, fields: Record<string, string> = {}): string {
  const template = BOT_TEMPLATES[id];
  if (!template) throw new Error(`Unknown template ${id}`);
  return template.body.replace(/\{([a-z_]+)\}/g, (_, key: string) => fields[key] || "Not provided");
}
function languageFor(text: string, previous: Language): Language {
  if (/^(english|en)$/i.test(text)) return "en";
  if (/^(roman urdu|roman)$/i.test(text)) return "roman";
  if (/^(urdu|اردو)$/i.test(text) || /[\u0600-\u06ff]/.test(text)) return "ur";
  if (/\b(mujhe|chahiye|karwana|karna|bata|hai|hain|kaise|salam|qeemat|keemat)\b/i.test(text)) return "roman";
  return previous;
}
const localized: Record<Exclude<Language,"en">, Record<string,string>> = {
  roman: {
    W01: "Assalam-o-Alaikum aur Get Estimates mein khush aamdeed. Main AI Assistant hoon aur services, design, interior, house maps aur estimate ki tayyari mein madad kar sakta hoon.\n\n1. Design guidance\n2. Interior designing\n3. Architecture / house maps\n4. Estimate requirements\n5. Support Team se baat\n\nHar price, cost, quote, rate, discount ya budget concern ke liye Support Team details review karke amount confirm karegi.",
    D01: "Kis cheez ka design chahiye? Main gate, railing/grill, staircase, doors/windows, kitchen/wardrobe, ceiling/pergola ya doosri category batayein. Reference photo bhi bhej sakte hain.",
    D02: "Modern, simple, classic ya custom style? Approximate size aur indoor/outdoor use batayein. Agar unsure hain to Need guidance likhein.",
    I01: "Kis space ka interior chahiye: bedroom, living room, kitchen, office/shop ya complete home? City bhi batayein.",
    I02: "Approximate size, preferred style aur existing space ki photos/reference share karein. Jo details abhi maloom nahi, unhein skip kar sakte hain.",
    A01: "New house map, front elevation, plan changes ya drawing review? Service, city aur plot size unit ke saath batayein.",
    A02: "Kitne floors aur kya requirements hain? Bedrooms, bathrooms, parking, separate entrance ya rental portion batayein. Drawing/PDF bhi bhej sakte hain.",
    E01: "Estimate ke liye item/service aur city batayein. BOQ, drawing ya photo ho to share karein. Amount Support Team review ke baad confirm karegi.",
    E02: "Available size/unit, quantity, material/finish aur installation ya supply-only details batayein. Unsure hon to Need guidance likhein.",
    S01: "Aap ki Support Team request conversation aur shared details ke saath process ho rahi hai.",
    S02: "Aap ki request Support Team ko assign ho gayi hai.\nReference: {ticket_id}\nTeam isi chat mein rabta karegi.",
    S03: "Aap ki request Support Team ki queue mein save ho gayi hai. Agent assignment abhi pending hai.\nReference: {ticket_id}\nAdditional details yahin bhejein.",
    S04: "Technical issue ki wajah se request submit nahi ho saki. Dobara koshish ke liye Retry bhejein.",
    C01: "Option samajh nahi aaya. 1-5 mein se number ya requirement bhejein. Menu se options dekhein.",
    C04: "Attachment mili hai lekin uska content read/transcribe nahi hua. Text mein short description bhejein ya support ke liye 5 likhein.",
    C06: "Kya issue solve ho gaya? Solved se complete karein, Not solved se Support Team ko dobara bhejein.",
    C07: "Support experience ko 1 se 5 tak rate karein: 1 lowest aur 5 highest. Comment bhi bhej sakte hain.",
  },
  ur: {
    W01: "السلام علیکم، Get Estimates میں خوش آمدید۔ میں AI اسسٹنٹ ہوں اور ڈیزائن، انٹیریئر، گھر کے نقشے اور تخمینے کی تیاری میں رہنمائی کر سکتا ہوں۔\n\n1. ڈیزائن رہنمائی\n2. انٹیریئر ڈیزائننگ\n3. آرکیٹیکچر / گھر کے نقشے\n4. تخمینے کی ضروریات\n5. سپورٹ ٹیم سے بات\n\nقیمت، خرچ، کوٹیشن، ریٹ، رعایت یا بجٹ کے لیے سپورٹ ٹیم تفصیلات دیکھ کر رقم کی تصدیق کرے گی۔",
    D01: "کس چیز کا ڈیزائن چاہیے؟ گیٹ، ریلنگ، سیڑھی، دروازے، کھڑکیاں، کچن، وارڈروب یا چھت؟ ریفرنس تصویر بھی بھیج سکتے ہیں۔",
    D02: "جدید، سادہ، کلاسک یا کسٹم انداز؟ اندازاً سائز اور اندرونی یا بیرونی استعمال بتائیں۔ معلوم نہ ہو تو Need guidance لکھیں۔",
    I01: "کس جگہ کا انٹیریئر چاہیے: بیڈروم، لیونگ روم، کچن، آفس، دکان یا مکمل گھر؟ شہر بھی بتائیں۔",
    I02: "اندازاً سائز، پسندیدہ انداز اور موجودہ جگہ کی تصاویر یا ریفرنس شیئر کریں۔ غیر معلوم تفصیلات چھوڑ سکتے ہیں۔",
    A01: "نیا نقشہ، فرنٹ ایلیویشن، نقشے میں تبدیلی یا ڈرائنگ کا جائزہ؟ سروس، شہر اور پلاٹ کا سائز یونٹ کے ساتھ بتائیں۔",
    A02: "کتنی منزلیں اور کیا ضروریات ہیں؟ کمرے، باتھ روم، پارکنگ، الگ داخلی راستہ یا کرائے کا حصہ بتائیں۔ ڈرائنگ بھی بھیج سکتے ہیں۔",
    E01: "تخمینے کے لیے آئٹم یا سروس اور شہر بتائیں۔ ڈرائنگ، تصویر یا BOQ شیئر کر سکتے ہیں۔ رقم سپورٹ ٹیم تصدیق کرے گی۔",
    E02: "دستیاب سائز، یونٹ، تعداد، میٹریل، فنش اور انسٹالیشن کی ضرورت بتائیں۔ معلوم نہ ہو تو Need guidance لکھیں۔",
    S01: "آپ کی سپورٹ درخواست گفتگو اور دستیاب تفصیلات کے ساتھ پراسیس ہو رہی ہے۔",
    S02: "آپ کی درخواست سپورٹ ٹیم کو تفویض ہو گئی ہے۔\nریفرنس: {ticket_id}\nٹیم اسی چیٹ میں رابطہ کرے گی۔",
    S03: "آپ کی درخواست سپورٹ کی قطار میں محفوظ ہے۔ ایجنٹ کی تقرری ابھی باقی ہے۔\nریفرنس: {ticket_id}",
    S04: "تکنیکی مسئلے کی وجہ سے درخواست جمع نہیں ہوئی۔ دوبارہ کوشش کے لیے Retry بھیجیں۔",
    C01: "آپ کا انتخاب سمجھ نہیں آیا۔ 1 سے 5 تک نمبر یا ضرورت لکھیں۔ اختیارات کے لیے Menu بھیجیں۔",
    C04: "فائل موصول ہوئی لیکن مواد پڑھا نہیں جا سکا۔ مختصر تفصیل لکھیں یا سپورٹ کے لیے 5 بھیجیں۔",
    C06: "کیا مسئلہ حل ہو گیا؟ حل ہو تو Solved، ورنہ Not solved بھیجیں۔",
    C07: "سپورٹ کو 1 سے 5 تک ریٹنگ دیں۔ 1 کم ترین اور 5 بہترین ہے۔ تبصرہ بھی بھیج سکتے ہیں۔",
  },
};
export function message(id: string, language: Language, fields: Record<string,string> = {}): string {
  let value = language === "en" ? renderTemplate(id,fields) : (localized[language][id] || renderTemplate(id,fields));
  if (language !== "en" && /^(D0[123]|I0[123]|A0[12])$/.test(id) && !value.includes("https://getestimates.pk/homeowner/")) {
    value += language === "roman" ? "\n\nApne khwabon ke ghar ka pehla qadam uthayein. Hamari Inspiration Gallery visit karein:\nhttps://getestimates.pk/homeowner/\nPasand ka design save karke hamare saath share karein." : "\n\nاپنے خوابوں کے گھر کی طرف پہلا قدم اٹھائیں۔ ہماری انسپائریشن گیلری دیکھیں:\nhttps://getestimates.pk/homeowner/\nپسندیدہ ڈیزائن محفوظ کریں اور ہمارے ساتھ شیئر کریں۔";
  }
  return value.replace(/\{([a-z_]+)\}/g,(_,key:string)=>fields[key] || "Not provided");
}
function selectService(text:string): Service | undefined {
  if (/^(1|۱|١|design(?: guidance)?|designs)$/i.test(text)) return "design";
  if (/^(2|۲|٢)$|\binterior\b|انٹیریئر/i.test(text)) return "interior";
  if (/^(3|۳|٣)$|\b(architecture|house map|floor plan|elevation|naksha)\b|نقشہ/i.test(text)) return "architecture";
  if (/^(4|۴|٤)$|\bestimate(?: requirements)?\b|تخمین/i.test(text)) return "estimate";
  return undefined;
}
function summary(flow:BotFlow):string {
  const header = flow.language === "ur" ? "آپ کی درخواست" : flow.language === "roman" ? "Aap ki request" : "Your request";
  return `${header}: ${names[flow.service!]}\n\n${Object.values(flow.answers).join("\n\n")}\n\nSend - ${flow.language === "en" ? "Request Support Team review" : flow.language === "roman" ? "Support Team ko bhejein" : "سپورٹ ٹیم کو بھیجیں"}\nEdit - ${flow.language === "en" ? "Update details" : flow.language === "roman" ? "Details change karein" : "تفصیلات تبدیل کریں"}`;
}
export function nextBotStep(previous:BotFlow | undefined, input:string, options:{humanOwned?:boolean; closedByStaff?:boolean; attachment?:boolean} = {}):BotDecision {
  const flow:BotFlow = previous?.version === 2 ? JSON.parse(JSON.stringify(previous)) : initialFlow();
  const text=input.trim().slice(0,4000);
  flow.language=languageFor(text,flow.language);
  const done=(id:string,reason:string,reply?:string,handoff=false):BotDecision=>({flow,reply:reply ?? message(id,flow.language,{category:flow.answers.brief || "your project",space:flow.answers.brief || "your space",ticket_id:flow.ticketId || ""}),handoff,reason,templateId:id});
  const transfer=(reason:string)=>{flow.phase="queued";return done("S01",reason,undefined,true);};
  if (options.closedByStaff && ["queued","assigned"].includes(flow.phase)) flow.phase="resolution";
  if (flow.phase === "resolution") {
    if (/^(not solved|unresolved|nahi|نہیں)$/i.test(text)) return transfer("reopen");
    if (/^(solved|resolved|yes|haan|ہاں)$/i.test(text)) {flow.phase="rating";return done("C07","rating_requested");}
    if (human.test(text) || money.test(text)) return transfer("reopen");
    return done("C06","resolution_check");
  }
  if (flow.phase === "rating") {
    const digits=text.replace(/[۰-۹٠-٩]/g,c=>String(c.charCodeAt(0)-(c>="۰"?1776:1632)));
    const rating=/^(?:rate\s*)?([1-5])(?:\s|$)/i.exec(digits);
    if (rating) {flow.rating=Number(rating[1]);flow.phase="closed";return done("C07","rated",flow.language==="ur"?"آپ کی رائے کا شکریہ۔":flow.language==="roman"?"Aap ki feedback ka shukriya.":"Thank you. Your support rating has been recorded.");}
    if (/^not solved$/i.test(text)) return transfer("reopen");
    if (!human.test(text) && !money.test(text)) return done("C07","rating_requested");
  }
  if (options.humanOwned || flow.phase==="assigned") return done("S05","agent_owned","");
  if (flow.phase==="queued" && !/^(retry)$/i.test(text)) return done("S05","queue_update","");
  if (human.test(text) || money.test(text) || /^retry$/i.test(text)) return transfer(money.test(text)?"monetary_concern":"support_requested");
  if (/^new request$/i.test(text) || flow.phase==="closed") Object.assign(flow,initialFlow(),{language:flow.language});
  if (/^(menu|start|restart)$/i.test(text)) {flow.phase="menu";return done("W01","menu");}
  if (options.attachment && !text) return done("C04","attachment_description_needed");
  if (/^(send|submit)$/i.test(text) && flow.service) return transfer("consultation_requested");
  if (/^(edit|back)$/i.test(text) && flow.service) {
    flow.phase="collect";flow.step=/^edit$/i.test(text)?0:Math.max(0,flow.step-1);
    return done(serviceIds[flow.service][flow.step],"edit");
  }
  if (/^(english|en|roman urdu|roman|urdu|اردو)$/i.test(text) || greeting.test(text)) {
    return flow.service && flow.phase!=="menu" ? done(flow.phase==="review"?serviceIds[flow.service][2]:serviceIds[flow.service][flow.step],"continue",flow.phase==="review"?summary(flow):undefined) : done("W01","welcome");
  }
  // Bare numeric replies are selections only in the menu. During collection,
  // numbers such as a quantity of 2 or 4 remain answers (5 is the support escape).
  const selected=flow.phase==="menu"?selectService(text):undefined;
  if (selected) {
    if (flow.service!==selected) {flow.answers={};flow.step=0;}
    flow.service=selected;flow.phase=flow.step>=2?"review":"collect";
    if (flow.phase==="review") return done(serviceIds[selected][2],"review",summary(flow));
    return done(serviceIds[selected][flow.step],"service_selected");
  }
  if (flow.phase==="collect" && flow.service) {
    if (/\?|\b(which|how|suggest|recommend|ideas|best|kaise|konsa)\b/i.test(text) && !/^need guidance$/i.test(text)) {
      const guidance=flow.language==="en" ? "Start with the purpose of your space, its dimensions and the style you love. Simple layouts and coordinated materials help create a balanced design. Compare references in our Inspiration Gallery and share one you like:\nhttps://getestimates.pk/homeowner/\n\nTell us what you want to refine, or reply Send for a specialist review." : flow.language==="roman" ? "Space ka use, size aur pasand ka style se shuru karein. Inspiration Gallery mein ideas dekhein aur pasand ka reference bhejein:\nhttps://getestimates.pk/homeowner/\nSpecialist review ke liye Send bhejein." : "جگہ کے استعمال، سائز اور پسندیدہ انداز سے شروع کریں۔ گیلری سے پسندیدہ ریفرنس شیئر کریں:\nhttps://getestimates.pk/homeowner/\nماہر کے جائزے کے لیے Send بھیجیں۔";
      return done("D03","design_guidance",guidance);
    }
    if (!text || /^need guidance$/i.test(text)) {
      const help=flow.language==="ur"?"جو تفصیلات معلوم ہیں لکھیں، یا سپورٹ کے لیے Send بھیجیں۔":flow.language==="roman"?"Jo details maloom hain bhejein, ya support ke liye Send likhein.":"Share what you know, or reply Send to request Support Team guidance with the available details.";
      return done(serviceIds[flow.service][flow.step],"guidance",help);
    }
    flow.answers[flow.step===0?"brief":"details"]=text;
    if(flow.step===0){flow.step=1;return done(serviceIds[flow.service][1],"details_requested");}
    flow.phase="review";flow.step=2;return done(serviceIds[flow.service][2],"review",summary(flow));
  }
  if (flow.phase==="review") return done(serviceIds[flow.service!][2],"review",summary(flow));
  return done("C01","unknown_selection");
}
