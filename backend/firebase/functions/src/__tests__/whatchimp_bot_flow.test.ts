import {test} from "node:test";
import {strict as assert} from "node:assert";
import {initialFlow, nextBotStep, message, renderTemplate, monetaryConcern, BotFlow} from "../whatchimp_bot_flow";

test("ad inquiry opens the welcome menu",()=>{
  assert.equal(nextBotStep(undefined,"Hello! Can I get more info on this?").templateId,"W01");
});
test("returning to a completed draft restores its review",()=>{
  let flow=nextBotStep(undefined,"1").flow;
  flow=nextBotStep(flow,"Main gate in Lahore").flow;
  flow=nextBotStep(flow,"10 feet wide, modern").flow;
  flow=nextBotStep(flow,"Menu").flow;
  const resumed=nextBotStep(flow,"1");
  assert.equal(resumed.flow.phase,"review");
  assert.match(resumed.reply,/10 feet wide, modern/);
  assert.doesNotMatch(resumed.reply,/Not provided/);
});

test("welcome preserves the supplied message and five selections",()=>{
  const result=nextBotStep(undefined,"hi");
  assert.equal(result.reply,renderTemplate("W01"));
  assert.match(result.reply,/5\. Talk to Support Team/);
});
for (const [number,service,id] of [["1","design","D01"],["2","interior","I01"],["3","architecture","A01"],["4","estimate","E01"]]) {
  test(`menu ${number} selects ${service}`,()=>{
    const result=nextBotStep(undefined,number);
    assert.equal(result.flow.service,service);assert.equal(result.templateId,id);assert.equal(result.handoff,false);
  });
}
test("support and monetary requests bypass collection",()=>{
  for(const input of ["5","۵","talk to support","Interior estimate cost","budget","discount","qeemat","قیمت"]){
    const result=nextBotStep(nextBotStep(undefined,"1").flow,input);
    assert.equal(result.handoff,true,input);assert.equal(result.flow.phase,"queued");
    assert.doesNotMatch(result.reply,/assigned|reference:/i);
  }
});
test("all pricing words follow the approved no-amount boundary",()=>{
  for (const word of ["price","pricing","cost","quote","rate","discount","budget"]) assert.equal(monetaryConcern(word),true);
});
test("numbers inside collection remain details; greetings do not reset",()=>{
  let flow=nextBotStep(undefined,"3").flow;
  flow=nextBotStep(flow,"Lahore, 30 x 60 feet, new plan").flow;
  const greeting=nextBotStep(flow,"hi");assert.deepEqual(greeting.flow.answers,flow.answers);
  const review=nextBotStep(greeting.flow,"2");assert.equal(review.flow.phase,"review");assert.equal(review.flow.answers.details,"2");
});
test("review, edit, back and send retain the brief",()=>{
  let flow=nextBotStep(undefined,"2").flow;
  flow=nextBotStep(flow,"Bedroom in Lahore").flow;
  flow=nextBotStep(flow,"12 x 14 feet, simple style").flow;
  assert.equal(flow.phase,"review");
  const edited=nextBotStep(flow,"Edit");assert.equal(edited.flow.step,0);assert.match(edited.flow.answers.brief,/Bedroom/);
  const back=nextBotStep(flow,"Back");assert.equal(back.flow.step,1);
  assert.equal(nextBotStep(flow,"Send").handoff,true);
});
test("menu retains draft and same service resumes it",()=>{
  const flow=nextBotStep(nextBotStep(undefined,"1").flow,"Main gate").flow;
  const menu=nextBotStep(flow,"Menu");assert.equal(menu.flow.answers.brief,"Main gate");
  const resume=nextBotStep(menu.flow,"1");assert.equal(resume.flow.step,1);
});
test("human ownership suppresses automation",()=>{
  for(const input of ["hi","5","price","Menu"]) assert.equal(nextBotStep(initialFlow(),input,{humanOwned:true}).reply,"");
});
test("queue updates do not duplicate handoffs; explicit retry reuses ticket",()=>{
  const flow={...initialFlow(),phase:"queued",ticketId:"GE-EXISTING"} as BotFlow;
  assert.equal(nextBotStep(flow,"5").handoff,false);
  const retry=nextBotStep(flow,"Retry");assert.equal(retry.handoff,true);assert.equal(retry.flow.ticketId,"GE-EXISTING");
});
test("closed ticket can resolve, rate 5, or reopen the same request",()=>{
  const flow={...initialFlow(),phase:"assigned",ticketId:"GE-EXISTING"} as BotFlow;
  const resolved=nextBotStep(flow,"Solved",{closedByStaff:true});assert.equal(resolved.flow.phase,"rating");
  const rating=nextBotStep(resolved.flow,"5");assert.equal(rating.flow.rating,5);assert.equal(rating.handoff,false);
  const reopen=nextBotStep(flow,"Not solved",{closedByStaff:true});assert.equal(reopen.handoff,true);assert.equal(reopen.flow.ticketId,"GE-EXISTING");
});
test("gallery URL is in design, interior and architecture guidance in all languages",()=>{
  for(const language of ["en","roman","ur"] as const) for(const id of ["D01","D02","D03","I01","I02","I03","A01","A02"]) assert.match(message(id,language),/https:\/\/getestimates\.pk\/homeowner\//);
});
test("unknown input and unprocessed attachment do not claim support assignment",()=>{
  assert.equal(nextBotStep(undefined,"banana").templateId,"C01");
  assert.equal(nextBotStep(undefined,"",{attachment:true}).templateId,"C04");
});
test("question guidance preserves collection state and links to gallery",()=>{
  const flow=nextBotStep(undefined,"1").flow;
  const result=nextBotStep(flow,"Which design style would look good?");
  assert.equal(result.flow.step,0);assert.match(result.reply,/Inspiration Gallery/);
});
