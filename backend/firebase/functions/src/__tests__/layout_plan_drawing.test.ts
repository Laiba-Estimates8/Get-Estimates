import assert from "node:assert/strict";
import test from "node:test";
import {buildArchitecturalWalls,buildArchitecturalDimensionChains} from "../layout_plan_drawing";
import {buildLayoutFloorPlan,LayoutFloorPlan,PlanRoom} from "../layout_plan_geometry";

test("wall union gives shared partitions one thickness and cuts actual door openings",()=>{
  const room=(id:string,x:number):PlanRoom=>({id,label:id,kind:"bedroom",x,y:0,width:10,depth:10,labelX:x+5,labelY:5,furniture:[]});
  const plan:LayoutFloorPlan={width:20,depth:10,rooms:[room("a",0),room("b",10)],openings:[],warnings:[]};
  const a=buildArchitecturalWalls(plan,0.5);
  assert.equal(a.fills.reduce((sum,r)=>sum+r.width*r.depth,0),34.75);
  plan.openings.push({from:"a",to:"b",kind:"door",x:10,y:3,width:3,horizontal:false,inward:1});
  const b=buildArchitecturalWalls(plan,0.5);
  assert.equal(b.fills.reduce((sum,r)=>sum+r.width*r.depth,0),33.25);
  assert.equal(b.fills.some(r=>r.x<10&&r.x+r.width>10&&r.y<4&&r.y+r.depth>4),false);
  assert.ok(b.edges.some(e=>e.y1===3&&e.y2===3&&e.x1<=9.75&&e.x2>=10.25),"door jamb returns must remain");
});

test("architectural dimension chains include actual partition positions and window jambs in native units",()=>{
  const brief={city:"Lahore",width:35,depth:70,unit:"ft" as const,roadSide:"South",floors:1,bedrooms:4,bathrooms:3,kitchens:1,parking:1,household:4};
  const p=buildLayoutFloorPlan(brief,0),c=buildArchitecturalDimensionChains(p);
  assert.deepEqual(c.rear,[0,3,15.25,19.75,32,35]);
  for(const side of [c.leftOpenings,c.rightOpenings]) {
    assert.equal(side[0],0);assert.equal(side.at(-1),70);
    assert.ok(side.length>c.leftPartitions.length);
    assert.equal(side.reduce((sum,v,i)=>i?sum+v-side[i-1]:sum,0),70);
  }
  const window=p.openings.find(o=>o.kind==="window"&&!o.horizontal&&o.x===3)!;
  assert.ok(c.leftOpenings.includes(window.y)&&c.leftOpenings.includes(window.y+window.width));
  const metric=buildArchitecturalDimensionChains(buildLayoutFloorPlan({...brief,unit:"m",width:35*.3048,depth:70*.3048},0));
  c.rear.forEach((v,i)=>assert.ok(Math.abs(v*.3048-metric.rear[i])<1e-5));
});
