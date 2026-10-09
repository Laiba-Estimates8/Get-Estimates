import {test} from "node:test";
import {strict as assert} from "node:assert";
import {leadConfirmation, leadPhone, nextLeadStep} from "../whatchimp_lead_flow";
import {BotFlow} from "../whatchimp_bot_flow";
const options={phone:"923000000000"};
test("ad greeting selects service then asks one question at a time",()=>{
  let result=nextLeadStep(undefined,"Hello! Can I get more info on this?",options);
  assert.match(result.reply,/khush aamdeed/);
  result=nextLeadStep(result.flow,"4",options);assert.equal(result.flow.intakeField,"name");
  for(const [input,next] of [["Dummy Customer","phone"],["Yes","site_address"],["Dummy Site, Lahore","app_installed"],["Installing now","preferred_time"]]) {
    result=nextLeadStep(result.flow,input,options);assert.equal(result.flow.intakeField,next);assert.equal(result.handoff,false);
  }
  result=nextLeadStep(result.flow,"Monday afternoon",options);
  assert.equal(result.reason,"lead_ready");assert.equal(result.reply,"");assert.equal(result.handoff,true);
  assert.throws(()=>leadConfirmation(result.flow));
  result.flow.leadId="GE-DUMMY";assert.match(leadConfirmation(result.flow),/visit abhi confirm nahi hui/);
});
test("verified form prefill skips existing values",()=>{
  const result=nextLeadStep(undefined,"2",{...options,prefill:{name:"Dummy",phone:"03000000000",site_address:"Dummy Site",app_installed:"Yes"}});
  assert.equal(result.flow.intakeField,"preferred_time");assert.match(result.reply,/kaunsa din/);
});
test("form arriving mid conversation does not overwrite or re-ask",()=>{
  const flow=nextLeadStep(undefined,"1",options).flow;
  const result=nextLeadStep(flow,"hello",{...options,prefill:{name:"Dummy",phone:"923000000000"}});
  assert.equal(result.flow.intakeField,"site_address");assert.equal(result.flow.answers.name,"Dummy");
});
test("invalid phone and app state remain on current question",()=>{
  let flow=nextLeadStep(undefined,"4",options).flow;
  flow=nextLeadStep(flow,"Dummy",options).flow;
  assert.equal(nextLeadStep(flow,"no",options).flow.intakeField,"phone");
  flow=nextLeadStep(flow,"Yes",options).flow;flow=nextLeadStep(flow,"Dummy site",options).flow;
  assert.equal(nextLeadStep(flow,"maybe",options).flow.intakeField,"app_installed");
  assert.equal(leadPhone("03199360204"),"923199360204");
});
test("attachment does not answer a name; location answers address",()=>{
  const flow=nextLeadStep(undefined,"4",options).flow;
  assert.equal(nextLeadStep(flow,"",{...options,attachment:true}).flow.intakeField,"name");
  const address:BotFlow={...flow,intakeField:"site_address",answers:{name:"Dummy",phone:options.phone}};
  assert.equal(nextLeadStep(address,"",{...options,location:"31.5, 74.3"}).flow.answers.site_address,"31.5, 74.3");
});
test("human-owned chats stay silent and support escape remains",()=>{
  const flow=nextLeadStep(undefined,"4",options).flow;
  assert.equal(nextLeadStep(flow,"5",options).handoff,true);
  assert.equal(nextLeadStep(flow,"price?",options).handoff,true);
  assert.equal(nextLeadStep(flow,"hello",{...options,humanOwned:true}).reply,"");
});
