import fs from "node:fs/promises";
import { SpreadsheetFile, Workbook } from "@oai/artifact-tool";

const root = "C:/Users/laiba/OneDrive/Desktop/Get-Estimates";
const out = `${root}/outputs/01a05610-8cf0-7820-8524-067cf9b27e12/Get_Estimates_Off_Page_SEO_Master_Tracker.xlsx`;
const previews = `${root}/tmp/spreadsheets/previews`;
const wb = Workbook.create();
const font = "Arial", navy = "#17324D", blue = "#2F6B9A", text = "#24313D";
const green = "#E8F5E9", amber = "#FFF3CD", red = "#FDECEC", pale = "#EAF2F8";
const checked = new Date("2026-09-05T00:00:00+05:00");

function title(sheet, name, note, last) {
  sheet.showGridLines = false;
  sheet.getRange(`A1:${last}1`).merge();
  sheet.getRange("A1").values = [[name]];
  sheet.getRange("A1").format.font = {name:font,size:18,bold:true,color:navy};
  sheet.getRange(`A2:${last}2`).merge();
  sheet.getRange("A2").values = [[note]];
  sheet.getRange("A2").format.font = {name:font,size:10,italic:true,color:"#52606D"};
  sheet.getRange(`A3:${last}3`).format.borders = {bottom:{style:"thin",color:blue}};
}
function header(range) {
  range.format.fill = navy;
  range.format.font = {name:font,size:10,bold:true,color:"#FFFFFF"};
  range.format.horizontalAlignment = "center";
  range.format.verticalAlignment = "center";
  range.format.wrapText = true;
  range.format.rowHeight = 34;
}
function body(range, height=46) {
  range.format.font = {name:font,size:10,color:text};
  range.format.verticalAlignment = "top";
  range.format.wrapText = true;
  range.format.rowHeight = height;
  range.format.borders = {insideHorizontal:{style:"thin",color:"#DCE3EA"}};
}

const dash = wb.worksheets.add("Dashboard");
title(dash,"Get Estimates Off-Page SEO","Live evidence baseline and operating tracker | 5 September 2026","E");
dash.getRange("A5:E5").merge(); dash.getRange("A5").values=[["Current measurement baseline"]];
dash.getRange("A5").format={fill:pale,font:{name:font,size:11,bold:true,color:navy}};
dash.getRange("A6:B6").values=[["Metric","Value"]]; dash.getRange("D6:E6").values=[["Metric","Value"]];
header(dash.getRange("A6:B6")); header(dash.getRange("D6:E6"));
dash.getRange("A7:A11").values=[["GSC external links"],["GSC linking domains"],["Verified backlinks"],["Rejected supplied blog links"],["Live entity/citation profiles"]];
dash.getRange("B7:B11").formulas=[["=1"],["=1"],["=COUNTIF('Backlink Register'!$N$6:$N$50,\"Yes\")"],["=COUNTIF('Backlink Register'!$M$6:$M$50,\"Reject\")"],["=COUNTIF('Entity & Citations'!$F$6:$F$50,\"Live\")"]];
dash.getRange("D7:E11").values=[["Accepted linking site","bebee.com"],["Accepted target","https://getestimates.pk/"],["Supplied pages live",8],["Supplied links usable",0],["Setup status","In progress"]];
body(dash.getRange("A7:B11"),24); body(dash.getRange("D7:E11"),24);
dash.getRange("A13:E13").values=[["Priority task","Status","Evidence","Next action","Approval/input"]]; header(dash.getRange("A13:E13"));
dash.getRange("A14:E19").values=[
 ["Correct/rewrite 8 supplied blog pages","Blocked","7 links lead to a 404 target; 1 page has no link","Edit only if ownership is confirmed; otherwise reject","Page ownership and publishing access"],
 ["Establish clean backlink baseline","Completed","GSC: 1 external link from 1 domain","Recheck weekly","No"],
 ["Correct Trustpilot location","Pending","Public result shows United States","Correct the claimed business profile","Trustpilot access"],
 ["Verify Google Business Profile","Pending","Previously reported created; not refreshed today","Inspect NAP, categories, website, services and photos","GBP manager access"],
 ["Verify Bing Places","Pending","No verified listing evidence","Create or claim with canonical business information","Bing account access"],
 ["Launch clean editorial outreach","Ready","ADA, IAP, Graana and partner routes qualified","Prepare unique pitches, then obtain action-time approval","Yes before sends/submissions"]
]; body(dash.getRange("A14:E19"),62);
for (const [word,fill,color] of [["Completed",green,"#1B5E20"],["Pending",amber,"#7A5A00"],["Blocked",red,"#9C1C1C"],["Ready",pale,navy]]) dash.getRange("B14:B19").conditionalFormats.add("containsText",{text:word,format:{fill,font:{color,bold:true}}});
dash.getRange("A21:E21").merge(); dash.getRange("A21").values=[["Verified backlink rule: live source + detected link + 200 destination + Search Console evidence + Accept quality decision."]];
dash.getRange("A21").format={fill:"#F5F7FA",font:{name:font,size:9,italic:true,color:"#52606D"},wrapText:true,rowHeight:28};
for (const [c,w] of [["A:A",27],["B:B",18],["C:C",30],["D:D",31],["E:E",40]]) dash.getRange(c).format.columnWidth=w;

const links = wb.worksheets.add("Backlink Register");
title(links,"Backlink Register","Malformed, missing, irrelevant and unverified links are excluded.","N");
links.getRange("A5:N5").values=[["Checked","Source domain","Source URL","Source status","Link present","Destination URL","Destination status","Anchor","Rel","Relevance","Index evidence","GSC detected","Decision","Verified"]]; header(links.getRange("A5:N5"));
links.getRange("A6:M14").values=[
 [checked,"bebee.com","https://bebee.com/pk/companies/get-estimates",200,"Yes","https://getestimates.pk/",200,"getestimates pk","Not recorded","Strong brand/entity","Found in search","Yes","Accept"],
 [checked,"pointblog.net","https://interiordesignservicespa552079.pointblog.net/understanding-keyword-intent-a-prioritization-guide-97066523",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"-----------------------------------------","None observed","None","Not found in exact site query","No","Reject"],
 [checked,"blogdigy.com","https://high656552.blogdigy.com/understanding-keyword-intent-a-prioritization-guide-70269512",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"Transactional","None observed","None","Not found in exact site query","No","Reject"],
 [checked,"blog5.net","https://transactional429367.blog5.net/97000693/understanding-keyword-intent-a-prioritization-guide",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"Informational/Commercial","None observed","None","Not found in exact site query","No","Reject"],
 [checked,"mpeblog.com","https://very-high892308.mpeblog.com/78365929/understanding-keyword-intent-a-prioritization-guide",200,"No","",null,"","","None","Not found in exact site query","No","Reject"],
 [checked,"blognody.com","https://commercial542099.blognody.com/54050553/understanding-keyword-intent-a-prioritization-guide",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"? High","None observed","None","Not found in exact site query","No","Reject"],
 [checked,"activoblog.com","https://homerenovationcalculator973318.activoblog.com/226316/understanding-keyword-intent-a-prioritization-guide",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"click here","None observed","None","Not found in exact site query","No","Reject"],
 [checked,"veronicablog.com","https://house-layout-plans-pakis729711.veronicablog.com/62288213/understanding-keyword-intent-a-prioritization-guide",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"? High","None observed","None","Not found in exact site query","No","Reject"],
 [checked,"newsyblog.com","https://constructioncostestimate226224.newsyblog.com/1018645/understanding-keyword-intent-a-prioritization-guide",200,"Yes","https://getestimates.pk/https://getestimates.pk/",404,"Transactional","None observed","None","Not found in exact site query","No","Reject"]
];
links.getRange("N6").formulas=[["=IF(AND(D6=200,E6=\"Yes\",G6=200,L6=\"Yes\",M6=\"Accept\"),\"Yes\",\"No\")"]]; links.getRange("N6:N14").fillDown();
links.getRange("A6:A14").format.numberFormat="yyyy-mm-dd"; body(links.getRange("A6:N14"),64);
links.tables.add("A5:N14",true,"BacklinkRegisterTable").style="TableStyleMedium2"; links.freezePanes.freezeRows(5);
links.getRange("M6:M50").dataValidation={rule:{type:"list",values:["Accept","Fix required","Monitor","Reject"]}};
links.getRange("N6:N50").conditionalFormats.add("containsText",{text:"Yes",format:{fill:green,font:{color:"#1B5E20",bold:true}}});
links.getRange("N6:N50").conditionalFormats.add("containsText",{text:"No",format:{fill:red,font:{color:"#9C1C1C"}}});
for (const [c,w] of [["A:A",12],["B:B",20],["C:C",49],["D:E",13],["F:F",39],["G:G",14],["H:J",20],["K:N",18]]) links.getRange(c).format.columnWidth=w;

const entity = wb.worksheets.add("Entity & Citations");
title(entity,"Entity and Citation Register","Public footprint and NAP consistency baseline.","I");
entity.getRange("A5:I5").values=[["Platform","Public URL","Type","Public name","Website link","Status","Consistency","Required action","Checked"]]; header(entity.getRange("A5:I5"));
entity.getRange("A6:I14").values=[
 ["Official website","https://getestimates.pk/","Owned website","Get Estimates","https://getestimates.pk/","Live","Canonical","Maintain",checked],
 ["LinkedIn","https://pk.linkedin.com/company/get-estimates","Social profile","Get Estimates","https://getestimates.pk/","Live","Consistent","Maintain and publish useful resources",checked],
 ["BeBee","https://bebee.com/pk/companies/get-estimates","Company profile","Get Estimates","https://getestimates.pk/","Live","Consistent","Claim if practical and maintain link",checked],
 ["Trustpilot","https://www.trustpilot.com/categories/architectural_designer?page=6","Review presence","Get Estimates","https://getestimates.pk/","Live","Location conflict","Correct United States location and complete claimed profile",checked],
 ["Apple App Store","https://apps.apple.com/au/app/get-estimates/id6768656026","App listing","Get Estimates","https://getestimates.pk/","Live","Brand consistent","Confirm website/support URLs in App Store Connect",checked],
 ["APKPure","https://apkpure.net/get-estimates/app.getestimates.hw","Third-party app listing","Get Estimates","","Live","Brand consistent","Monitor; do not claim as controlled citation",checked],
 ["Google Business Profile","https://business.google.com/","Local profile","Get Estimates","","Needs verification","Not re-audited","Inspect ownership, NAP, categories, services, website and photos",checked],
 ["Bing Places","https://www.bingplaces.com/","Local profile","Get Estimates","","Needs verification","No current evidence","Create or claim using canonical business information",checked],
 ["Google Search Console","https://search.google.com/search-console/links?resource_id=sc-domain%3Agetestimates.pk","Measurement","getestimates.pk","https://getestimates.pk/","Live","Verified property","Review Links weekly and export monthly",checked]
]; entity.getRange("I6:I14").format.numberFormat="yyyy-mm-dd"; body(entity.getRange("A6:I14"),52);
entity.tables.add("A5:I14",true,"EntityCitationTable").style="TableStyleMedium2"; entity.freezePanes.freezeRows(5);
entity.getRange("F6:F50").conditionalFormats.add("containsText",{text:"Live",format:{fill:green,font:{color:"#1B5E20",bold:true}}});
entity.getRange("F6:F50").conditionalFormats.add("containsText",{text:"Needs verification",format:{fill:amber,font:{color:"#7A5A00",bold:true}}});
for (const [c,w] of [["A:A",23],["B:B",45],["C:E",20],["F:G",18],["H:H",45],["I:I",13]]) entity.getRange(c).format.columnWidth=w;

const opp = wb.worksheets.add("Opportunity Pipeline");
title(opp,"Opportunity Pipeline","Free and relevant routes only. No message or form was submitted in this run.","J");
opp.getRange("A5:J5").values=[["Priority","Organization","Official route","Opportunity","Fit","Proposed asset","Target URL","Status","Approval before action","Next step"]]; header(opp.getRange("A5:J5"));
opp.getRange("A6:J13").values=[
 ["P1","ADA Magazine Pakistan","https://adapk.com/contact-us/","Editorial pitch","High","Pakistan homeowner estimation and design-planning guide","https://getestimates.pk/","Qualified","Yes","Draft an editor-specific pitch to editor@adapk.com"],
 ["P1","Institute of Architects Pakistan","https://iap.com.pk/homepage/","Research/publication partnership","High","Privacy-safe homeowner planning trends or checklist","https://getestimates.pk/","Qualified","Yes","Confirm the suitable publication or partnership contact"],
 ["P1","Graana","https://www.graana.com/blog/","PropTech/editorial pitch","High","Home renovation budgeting and estimate-readiness guide","https://getestimates.pk/","Qualified","Yes","Locate current editorial contact and tailor pitch"],
 ["P1","PCATP","https://pcatp.org.pk/","Industry partnership/resource","Medium","Homeowner design brief and estimate checklist","https://getestimates.pk/","Research","Yes","Confirm eligibility and a non-paid resource route"],
 ["P2","ArchDaily","https://www.archdaily.com/submit-a-project","Project submission","Low","Only a genuine built project completed after 2014","https://getestimates.pk/","Conditional","Yes","Use only with an eligible built project and image rights"],
 ["P2","Architizer","https://architizer.com/blog/inside-architizer/pro-tips/editors-guide-how-to-get-editorial-coverage-for-your-architecture-project/amp/","Project/editorial profile","Low","Genuine project with strong images and details","https://getestimates.pk/","Conditional","Yes","Do not use without an eligible firm/project"],
 ["P1","Verified fabricator partners","Internal partner list","Partner mention","High","Estimate checklist or main-gate gallery","https://getestimates.pk/inspiration-gallery/doors-gate/main-gate/","Needs partner list","Yes","Select real partners with active websites"],
 ["P1","Registered architecture firms","https://pcatp.org.pk/registered-firms.php","Expert quote/partner research","High","Joint homeowner planning resource","https://getestimates.pk/","Research","Yes","Shortlist Lahore firms with legitimate websites"]
]; body(opp.getRange("A6:J13"),62); opp.tables.add("A5:J13",true,"OpportunityPipelineTable").style="TableStyleMedium2"; opp.freezePanes.freezeRows(5);
for (const [c,w] of [["A:A",10],["B:B",26],["C:C",44],["D:E",20],["F:G",38],["H:I",19],["J:J",46]]) opp.getRange(c).format.columnWidth=w;

const plan = wb.worksheets.add("Master Action Plan");
title(plan,"Master Action Plan","Checklist derived from the supplied Off-Page SEO master plan.","H");
plan.getRange("A5:H5").values=[["Priority","Workstream","Completion condition","Status","Evidence","Next action","Owner/input","Frequency"]]; header(plan.getRange("A5:H5"));
plan.getRange("A6:H22").values=[
 ["P0","Backlink measurement","GSC and crawler baseline recorded","Partial","GSC: 1 external link / 1 domain","Add a second backlink crawler export","SEO","Weekly"],
 ["P0","Business information","Canonical brand, URL, address, phone and socials approved","Partial","Website, email and Lahore address found; phone not confirmed","Confirm official public phone and descriptor","Management","Quarterly"],
 ["P0","Entity consistency","Important profiles use consistent identity","In progress","LinkedIn and BeBee consistent; Trustpilot location conflict","Correct Trustpilot; inspect app profile URLs","Profile owners","Monthly"],
 ["P0","Local citations","Legitimate Pakistan/local footprint established","Pending","No verified citation set beyond current profiles","Verify GBP and Bing Places; add relevant listings","Local SEO","Monthly"],
 ["P1","Editorial pipeline","Qualified publishers and tailored pitches maintained","Established","ADA, IAP, Graana and conditional global routes logged","Prepare unique pitches and get send approval","PR/SEO","Weekly"],
 ["P1","Guest contributions","Original accepted and published contributions","Pending","No verified placement","Create one original Pakistan homeowner-planning article","Content","Weekly"],
 ["P1","Partnership links","Real relevant partner mentions","Pending","Partner route defined; partner list needed","Select verified fabricators/architects with websites","Partnerships","Weekly"],
 ["P1","Brand mentions","Monitoring and reclamation active","Started","Public search baseline captured","Create recurring exact and variant brand searches","SEO","Daily"],
 ["P1","Reviews","Authentic review process active","Pending","Trustpilot presence has 0 reviews in public result","Correct profile and prepare post-service request flow","Customer success","Ongoing"],
 ["P1","Community distribution","Useful, non-spam participation cadence","Pending","LinkedIn profile active","Promote resources without repetitive homepage links","Social","Weekly"],
 ["P1","Linkable assets","Multiple original assets live and promoted","Partial","Homepage and category planning pages live","Publish renovation checklist and cost guides","Content/Product","Monthly"],
 ["P1","Competitor gap","3-10 true competitors analyzed per category","Pending","No current backlink database export","Define competitors and compare referring domains","SEO","Monthly"],
 ["P2","Broken/lost links","Reclamation process active","Started","Register records destination status","Review new/lost links and repair 404 targets","SEO/Web","Monthly"],
 ["P2","Anchor governance","Natural anchor and target distribution tracked","Active","Register captures anchor and destination","Review after every acquired link","SEO","Monthly"],
 ["P2","Quality control","Spam/PBN/irrelevant links rejected","Active","8 supplied low-quality or malformed pages rejected","Do not count or replicate them","SEO","Every link"],
 ["P2","Digital PR","Repeatable hooks and journalist outreach","Pending","No verified placement","Develop privacy-safe Pakistan cost-trend story","PR/Data","Monthly"],
 ["P2","Reporting","Monthly dashboard and evidence register maintained","Active","This workbook established","Refresh GSC, placements, referrals and conversions","SEO","Monthly"]
]; body(plan.getRange("A6:H22"),58); plan.tables.add("A5:H22",true,"MasterActionTable").style="TableStyleMedium2"; plan.freezePanes.freezeRows(5);
for (const [word,fill,color] of [["Active",green,"#1B5E20"],["Pending",amber,"#7A5A00"],["Partial",amber,"#7A5A00"]]) plan.getRange("D6:D50").conditionalFormats.add("containsText",{text:word,format:{fill,font:{color,bold:true}}});
for (const [c,w] of [["A:A",10],["B:B",25],["C:C",39],["D:D",17],["E:F",40],["G:H",18]]) plan.getRange(c).format.columnWidth=w;

const info = wb.worksheets.add("Business Information");
title(info,"Canonical Business Information","Use only approved values for profiles, listings and outreach signatures.","D");
info.getRange("A5:D5").values=[["Field","Value","Evidence","Status"]]; header(info.getRange("A5:D5"));
info.getRange("A6:D15").values=[
 ["Brand name","Get Estimates","Official website and LinkedIn","Approved"],
 ["Legal/developer name","GET ESTIMATES (SMC-PRIVATE) LIMITED","Apple App Store","Verify for public use"],
 ["Official website","https://getestimates.pk/","Live website","Approved"],
 ["Public email","hello@getestimates.pk","Live website contact section","Approved"],
 ["Public phone","","No current live website evidence","Management input required"],
 ["Address","124, Block L, Johar Town, Lahore","Live website contact section","Verify exact postal format"],
 ["Industry","Construction","LinkedIn","Approved"],
 ["Short descriptor","Home construction estimates and design-planning platform for Pakistan","Official website and app listing","Recommended"],
 ["LinkedIn","https://pk.linkedin.com/company/get-estimates","Public profile","Approved"],
 ["Primary market","Pakistan","Official website and app listing","Approved"]
]; body(info.getRange("A6:D15"),38); info.tables.add("A5:D15",true,"BusinessInformationTable").style="TableStyleMedium2"; info.getRange("B10").format.fill=amber;
for (const [c,w] of [["A:A",24],["B:B",49],["C:C",40],["D:D",24]]) info.getRange(c).format.columnWidth=w;

const inspect1 = await wb.inspect({kind:"table",sheetId:"Dashboard",range:"A5:E21",include:"values,formulas",tableMaxRows:25,tableMaxCols:8}); console.log(inspect1.ndjson);
const inspect2 = await wb.inspect({kind:"table",sheetId:"Backlink Register",range:"A5:N14",include:"values,formulas",tableMaxRows:15,tableMaxCols:14}); console.log(inspect2.ndjson);
const errors = await wb.inspect({kind:"match",searchTerm:"#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!",options:{useRegex:true,maxResults:300},summary:"final formula error scan"}); console.log(errors.ndjson);

await fs.mkdir(previews,{recursive:true});
for (const [sheetName,range,scale] of [["Dashboard","A1:E21",0.9],["Backlink Register","A1:N14",0.55],["Entity & Citations","A1:I14",0.7],["Opportunity Pipeline","A1:J13",0.6],["Master Action Plan","A1:H22",0.65],["Business Information","A1:D15",0.9]]) {
 const png=await wb.render({sheetName,range,scale,format:"png"});
 await fs.writeFile(`${previews}/${sheetName.replaceAll(" ","_").replaceAll("&","and")}.png`,new Uint8Array(await png.arrayBuffer()));
}
await fs.mkdir(out.substring(0,out.lastIndexOf("/")),{recursive:true});
const xlsx=await SpreadsheetFile.exportXlsx(wb); await xlsx.save(out); console.log(`SAVED ${out}`);
