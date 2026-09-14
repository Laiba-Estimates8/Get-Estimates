import fs from 'node:fs/promises';
import assert from 'node:assert/strict';
import { Workbook, SpreadsheetFile } from '@oai/artifact-tool';
import { createGaugeCalculatorDefaults } from '../../../apps/admin-panel/src/data/gaugeCalculatorDefaults.js';
import { calculateAreaPrice, createGaugeInput } from '../../../apps/admin-panel/src/utils/gaugeCalculator.js';

const out = new URL('./', import.meta.url).pathname.replace(/^\/(\w:)/, '$1');
const wb = Workbook.create();
const c = wb.worksheets.add('Calculator');
const s = wb.worksheets.add('Settings');
const val=(sh,a,v)=>sh.getRange(a).values=[[v]];
const formula=(sh,a,v)=>sh.getRange(a).formulas=[[v]];
const number='#,##0.00;[Red](#,##0.00);"—"';
const currency='"PKR "#,##0.00;[Red]("PKR "#,##0.00);"PKR 0.00"';
for(const sh of [c,s]) {
  sh.showGridLines=false;
  sh.getRange('A1:H39').format.font={name:'Arial',size:11,color:'#243B35'};
  sh.getRange('A1:H39').format.rowHeight=24;
  sh.getRange('A1:A39').format.columnWidth=3;
  sh.getRange('B1:B39').format.columnWidth=29;
  sh.getRange('C1:C39').format.columnWidth=22;
  sh.getRange('D1:D39').format.columnWidth=18;
  sh.getRange('E1:E39').format.columnWidth=23;
  sh.getRange('F1:F39').format.columnWidth=23;
  sh.getRange('G1:H39').format.columnWidth=18;
  sh.getRange('B2').format.font={name:'Arial',size:17,bold:true,color:'#173E35'};
  sh.getRange('B3:H3').format.font={name:'Arial',size:10,color:'#61736C'};
}
c.tabColor='#173E35';s.tabColor='#739689';
const band=(sh,a)=>{sh.getRange(a).format.fill='#234F42';sh.getRange(a).format.font={name:'Arial',color:'#FFFFFF',bold:true};};
const editable=(sh,a)=>{sh.getRange(a).format.fill='#FFF2CC';sh.getRange(a).format.font.color='#234F42';};
val(s,'B2','Calculator settings');
val(s,'B3','Source: saved admin settings and approved charges, 11 September 2026. Update yellow cells when rates change.');
s.getRange('B5:G7').values=[['Material','PKR/kg','Labour / sq ft','Finishing / order','Accessories / order','Installation / sq ft'],['Mild steel',300,300,15000,22000,500],['Wrought Iron',400,700,null,null,500]];
band(s,'B5:G5');s.getRange('B5:G5').format.wrapText=true;s.getRange('B5:G5').format.rowHeight=34;
editable(s,'C6:G7');s.getRange('C6:G7').setNumberFormat(number);
val(s,'B9','Wrought Iron finishing and accessories use the entries and modes on the Calculator sheet.');
s.getRange('E7:F7').format.fill='#F1F3F2';
s.getRange('B11:F17').values=[['Material','Gauge','Thickness (mm)','Weight (kg/sq ft)','Status'],['Mild steel','16 Gauge',1.5,1.125,'active'],['Mild steel','14 Gauge',2,1.5,'active'],['Mild steel','12 Gauge',2.5,1.875,'active'],['Mild steel','10 Gauge',3,2.25,'active'],['Wrought Iron','2 Sutar',6,450,'active'],['Wrought Iron','4 Sutar',12,900,'active']];
band(s,'B11:F11');editable(s,'D12:F17');s.getRange('D12:D17').setNumberFormat('0.0');s.getRange('E12:E17').setNumberFormat('0.000');
s.getRange('F12:F17').dataValidation={rule:{type:'list',values:['active','inactive']}};
val(s,'B19','Wrought Iron weights 450 and 900 are copied exactly from the saved admin settings.');
val(s,'B20','Product rate overrides (optional). One active row per product, gauge and material.');
s.getRange('B22:F22').values=[['Product','Gauge','Material','PKR/kg','Status']];band(s,'B22:F22');
editable(s,'B23:F32');
s.getRange('F23:F32').dataValidation={rule:{type:'list',values:['active','inactive']}};
val(s,'B35','Offline workbook: master settings do not automatically sync with the admin panel.');
val(s,'B36','Percent charges use material cost. Discount uses the subtotal including all charges.');
val(s,'B37','Mild Steel fixed finishing/accessories apply once per order, regardless of area or quantity.');

val(c,'B2','Gauge & Weight Calculator');
val(c,'B3','Edit yellow cells. Select a matching gauge after changing material. Example: 6 × 20 ft, 14 Gauge.');
val(c,'B5','TOTAL PRODUCT PRICE');formula(c,'C5','=F31');c.getRange('B5:D5').format.fill='#E8F1EA';
c.getRange('C5').setNumberFormat(currency);c.getRange('B5:C5').format.font.bold=true;c.getRange('C5').format.font.size=16;c.getRange('B5:F5').format.rowHeight=32;
val(c,'B6','Price per sq ft');formula(c,'C6','=IF(ISNUMBER(F31),F31/F12,"")');c.getRange('C6').setNumberFormat(currency);
val(c,'B8','PRODUCT INPUTS');band(c,'B8:C8');val(c,'E8','MATERIAL CALCULATION');band(c,'E8:F8');
for(const [r,label,v] of [[9,'Material','Mild steel'],[10,'Product','Main Gate'],[11,'Gauge','14 Gauge'],[12,'Height (ft)',6],[13,'Width (ft)',20],[14,'Quantity (pieces)',1]]){val(c,`B${r}`,label);val(c,`C${r}`,v);editable(c,`C${r}`);}
c.getRange('C9').dataValidation={rule:{type:'list',formula1:"'Settings'!$B$6:$B$7"}};
c.getRange('C11').dataValidation={rule:{type:'list',formula1:'INDIRECT(IF($C$9="Mild steel","Settings!$C$12:$C$15","Settings!$C$16:$C$17"))'}};
c.getRange('C12:C13').dataValidation={rule:{type:'decimal',operator:'greaterThan',formula1:0}};
c.getRange('C14').dataValidation={rule:{type:'whole',operator:'between',formula1:1,formula2:1000000}};
const matchGauge='Settings!$B$12:$B$17,$C$9,Settings!$C$12:$C$17,$C$11,Settings!$F$12:$F$17,"active"';
const override='Settings!$B$23:$B$32,$C$10,Settings!$C$23:$C$32,$C$11,Settings!$D$23:$D$32,$C$9,Settings!$F$23:$F$32,"active"';
val(c,'E9','Thickness (mm)');formula(c,'F9',`=IF(COUNTIFS(${matchGauge})=1,SUMIFS(Settings!$D$12:$D$17,${matchGauge}),"")`);
val(c,'E10','Weight (kg/sq ft)');formula(c,'F10',`=IF(COUNTIFS(${matchGauge})=1,SUMIFS(Settings!$E$12:$E$17,${matchGauge}),"")`);
val(c,'E11','Rate (PKR/kg)');formula(c,'F11',`=IF(COUNTIFS(${override})=1,SUMIFS(Settings!$E$23:$E$32,${override}),SUMIFS(Settings!$C$6:$C$7,Settings!$B$6:$B$7,C9))`);
val(c,'E12','Total area (sq ft)');formula(c,'F12','=IF(AND(ISNUMBER(C12),ISNUMBER(C13),ISNUMBER(C14),C12>0,C13>0,C14>=1,MOD(C14,1)=0),C12*C13*C14,"")');
val(c,'E13','Total weight (kg)');formula(c,'F13','=IF(AND(ISNUMBER(F12),ISNUMBER(F10),F10>0,F9>0),F12*F10,"")');
val(c,'E14','Material cost (PKR)');formula(c,'F14','=IF(AND(ISNUMBER(F13),F11>0),F13*F11,"")');
c.getRange('F9:F13').setNumberFormat('0.00');c.getRange('F10').setNumberFormat('0.000');c.getRange('F14').setNumberFormat(currency);
val(c,'B16','Area = height × width × quantity. Weight = area × kg/sq ft.');
c.getRange('B18:F18').values=[['CHARGE','ENTRY / RATE','MODE','APPLIED RATE','TOTAL (PKR)']];band(c,'B18:F18');
const charges=['Labour / Fabrication','Finishing','Paint / Powder Coating','Accessories','Installation','Transportation','Other charges'];
charges.forEach((label,i)=>{const r=19+i;val(c,`B${r}`,label);val(c,`C${r}`,0);val(c,`D${r}`,'PKR');formula(c,`E${r}`,`=C${r}`);editable(c,`C${r}:D${r}`);c.getRange(`D${r}`).dataValidation={rule:{type:'list',values:['PKR','%']}};});
formula(c,'C19','=SUMIFS(Settings!$D$6:$D$7,Settings!$B$6:$B$7,C9)');val(c,'D19','PKR/sq ft');
formula(c,'C23','=SUMIFS(Settings!$G$6:$G$7,Settings!$B$6:$B$7,C9)');val(c,'D23','PKR/sq ft');
for(const r of [19,23]) {c.getRange(`C${r}:D${r}`).format.fill='#E8F1EA';c.getRange(`D${r}`).dataValidation={rule:{type:'list',values:['PKR/sq ft']}};}
formula(c,'E20','=IF(C9="Mild steel",Settings!E6,C20)');formula(c,'E22','=IF(C9="Mild steel",Settings!F6,C22)');
for(let r=19;r<=25;r++) {
 const multiplier=[19,23].includes(r)?'$F$12':([20,22].includes(r)?`IF($C$9="Mild steel",1,IF(D${r}="%",$F$14/100,1))`:`IF(D${r}="%",$F$14/100,1)`);
 formula(c,`F${r}`,`=IF(ISNUMBER($F$14),E${r}*${multiplier},"")`);
}
c.getRange('C19:F25').setNumberFormat(number);c.getRange('D19:D25').setNumberFormat('General');
val(c,'B27','Mild Steel: finishing and accessories entries are ignored; applied rates are fixed.');
val(c,'B28','For percentage mode, enter 10 for 10%. Yellow cells are editable.');
val(c,'E29','Subtotal (PKR)');formula(c,'F29','=IF(ISNUMBER(F14),SUM(F14,F19:F25),"")');
val(c,'B30','Discount');val(c,'C30',0);val(c,'D30','%');editable(c,'C30:D30');c.getRange('D30').dataValidation={rule:{type:'list',values:['PKR','%']}};
formula(c,'F30','=IF(ISNUMBER(F29),C30*IF(D30="%",F29/100,1),"")');
val(c,'E31','FINAL PRICE (PKR)');formula(c,'F31','=IF(C34="Ready",F29-F30,"Unavailable")');band(c,'E31:F31');c.getRange('F29:F31').setNumberFormat(currency);
val(c,'B33','Calculation status');
formula(c,'C34',`=IF(NOT(ISNUMBER(F12)),"Enter valid dimensions and quantity",IF(OR(F9<=0,F10<=0,NOT(ISNUMBER(F10))),"Select an active gauge with a configured weight",IF(F11<=0,"Configure a positive material rate",IF(C10="","Enter a product",IF(COUNTIFS(${override})>1,"Duplicate active product rate overrides",IF(OR(C19<0,C21<0,C23<0,C24<0,C25<0,C30<0,AND(C9<>"Mild steel",OR(C20<0,C22<0))),"Charges cannot be negative",IF(OR(AND(D30="%",C30>100),F30>F29),"Discount exceeds subtotal",IF(F29>90071992547409.9,"Calculation exceeds supported range","Ready"))))))))`);
c.getRange('C34').conditionalFormats.add('cellIs',{operator:'notEqual',formula:'"Ready"',format:{font:{color:'#B42318',bold:true}}});
const status=c.getRange('C34').formulas[0][0];
const entriesInvalid='OR(COUNT(C19,C21,C23,C24,C25,C30)<>6,AND(C9<>"Mild steel",COUNT(C20,C22)<>2),AND(D21<>"PKR",D21<>"%"),AND(D24<>"PKR",D24<>"%"),AND(D25<>"PKR",D25<>"%"),AND(D30<>"PKR",D30<>"%"),AND(C9<>"Mild steel",OR(AND(D20<>"PKR",D20<>"%"),AND(D22<>"PKR",D22<>"%"))))';
formula(c,'C34',`=IF(${entriesInvalid},"Enter valid charge values and modes",${status.slice(1)})`);
for(const r of [19,20,21,22,23,24,25,30]) c.getRange(`C${r}`).dataValidation={rule:{type:'decimal',operator:'greaterThanOrEqual',formula1:0}};
c.getRange('B36').values=[['Standalone Excel copy. Save a separate file to retain each estimate.']];

// Compare actual spreadsheet recalculations against the production calculation code.
const config=createGaugeCalculatorDefaults();
config.gauges.find(g=>g.id==='wrought-iron-2-sutar').weightPerFoot=450;
config.gauges.find(g=>g.id==='wrought-iron-4-sutar').weightPerFoot=900;
const comparisons=[];
for(const [material,gauge,h,w,q,paint,mode,discount] of [
 ['Mild steel','14 Gauge',6,20,1,0,'PKR',0],
 ['Mild steel','16 Gauge',6,20,2,10,'%',10],
 ['Wrought Iron','2 Sutar',3,4,1,500,'PKR',0],
 ['Wrought Iron','4 Sutar',2,3,2,5,'%',5],
]) {
 val(c,'C9',material);val(c,'C11',gauge);val(c,'C12',h);val(c,'C13',w);val(c,'C14',q);val(c,'C21',paint);val(c,'D21',mode);val(c,'C30',discount);
 const input={...createGaugeInput(config),materialId:material==='Mild steel'?'mild-steel':'wrought-iron',gaugeId:config.gauges.find(g=>g.name===gauge).id,height:h,width:w,quantity:q};
 input.charges.paint={mode:mode==='%'?'percent':'fixed',value:paint};input.discount={mode:'percent',value:discount};
 const expected=calculateAreaPrice(config,input);wb.recalculate();
 const actual=c.getRange('F31').values[0][0];assert.ok(Math.abs(actual-expected.finalPrice)<0.00001,`${material}: ${actual} vs ${expected.finalPrice}`);
 comparisons.push({material,gauge,actual,expected:expected.finalPrice});
}
// Negative/blank dimensions and mismatched material-gauge must not produce a price.
val(c,'C12','');wb.recalculate();assert.equal(c.getRange('F31').values[0][0],'Unavailable');
val(c,'C12',6);val(c,'C9','Mild steel');wb.recalculate();assert.equal(c.getRange('F31').values[0][0],'Unavailable');
val(c,'C11','14 Gauge');val(c,'C13',20);val(c,'C14',1);val(c,'C21',0);val(c,'D21','PKR');val(c,'C30',101);wb.recalculate();assert.equal(c.getRange('F31').values[0][0],'Unavailable');
val(c,'C30',0);wb.recalculate();
assert.equal(c.getRange('F31').values[0][0],187000);
val(c,'C21','');wb.recalculate();assert.equal(c.getRange('F31').values[0][0],'Unavailable');val(c,'C21',0);
s.getRange('B23:F23').values=[['Main Gate','14 Gauge','Mild steel',350,'active']];
wb.recalculate();assert.equal(c.getRange('F14').values[0][0],63000);
s.getRange('B23:F23').clear({applyTo:'contents'});wb.recalculate();
console.log(JSON.stringify(comparisons));
console.log((await wb.inspect({kind:'table',range:'Calculator!E9:F14',include:'values,formulas',tableMaxRows:6,tableMaxCols:2})).ndjson);
console.log((await wb.inspect({kind:'match',searchTerm:'#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!',options:{useRegex:true,maxResults:20}})).ndjson);
for(const [sh,range] of [[c,'B2:F36'],[s,'B2:G37']]) {
 const png=await wb.render({sheetName:sh.name,range,scale:1.5,format:'png'});
 await fs.writeFile(out+sh.name+'.png',new Uint8Array(await png.arrayBuffer()));
}
const file=await SpreadsheetFile.exportXlsx(wb);await file.save(out+'Gauge_Weight_Calculator.xlsx');
await fs.writeFile(out+'verification.json',JSON.stringify(comparisons,null,2));
console.log('Created '+out+'Gauge_Weight_Calculator.xlsx');
