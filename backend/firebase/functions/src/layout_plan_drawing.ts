import type {LayoutFloorPlan, PlanRect} from "./layout_plan_geometry";

export interface WallEdge {x1: number; y1: number; x2: number; y2: number}

/** Union wall bands before outlining them, so shared partitions have no seams.
 * Openings are cut from that union, leaving actual wall returns at each jamb. */
export function buildArchitecturalWalls(plan: LayoutFloorPlan, thickness: number): {fills: PlanRect[]; edges: WallEdge[]} {
  const half = thickness / 2;
  const bands: PlanRect[] = [];
  for (const r of plan.rooms.filter(r => !r.outdoor)) {
    bands.push({x:r.x-half,y:r.y-half,width:r.width+thickness,depth:thickness});
    bands.push({x:r.x-half,y:r.y+r.depth-half,width:r.width+thickness,depth:thickness});
    bands.push({x:r.x-half,y:r.y-half,width:thickness,depth:r.depth+thickness});
    bands.push({x:r.x+r.width-half,y:r.y-half,width:thickness,depth:r.depth+thickness});
  }
  const cuts: PlanRect[] = plan.openings.map(o => o.horizontal
    ? {x:o.x,y:o.y-thickness,width:o.width,depth:thickness*2}
    : {x:o.x-thickness,y:o.y,width:thickness*2,depth:o.width});
  const unique = (values:number[]) => [...new Set(values.map(v=>Math.round(v*1e6)/1e6))].sort((a,b)=>a-b);
  const xs = unique([...bands,...cuts].flatMap(r=>[r.x,r.x+r.width]));
  const ys = unique([...bands,...cuts].flatMap(r=>[r.y,r.y+r.depth]));
  const inside = (r:PlanRect,x:number,y:number) => x>r.x&&x<r.x+r.width&&y>r.y&&y<r.y+r.depth;
  const occupied = ys.slice(1).map((_,j)=>xs.slice(1).map((_,i)=>{
    const x=(xs[i]+xs[i+1])/2,y=(ys[j]+ys[j+1])/2;
    return bands.some(r=>inside(r,x,y))&&!cuts.some(r=>inside(r,x,y));
  }));
  const fills:PlanRect[]=[],edges:WallEdge[]=[];
  for(let j=0;j<occupied.length;j++) {
    let start=-1;
    for(let i=0;i<xs.length-1;i++) {
      if(occupied[j][i]&&start<0)start=i;
      if(start>=0&&(!occupied[j][i]||i===xs.length-2)) {
        const end=occupied[j][i]?i+1:i;
        fills.push({x:xs[start],y:ys[j],width:xs[end]-xs[start],depth:ys[j+1]-ys[j]});start=-1;
      }
      if(!occupied[j][i])continue;
      const [x1,x2,y1,y2]=[xs[i],xs[i+1],ys[j],ys[j+1]];
      if(!occupied[j-1]?.[i])edges.push({x1,y1,x2,y2:y1});
      if(!occupied[j+1]?.[i])edges.push({x1,y1:y2,x2,y2});
      if(!occupied[j][i-1])edges.push({x1,y1,x2:x1,y2});
      if(!occupied[j][i+1])edges.push({x1:x2,y1,x2,y2});
    }
  }
  return {fills,edges};
}

/** Dimension stations come from actual room faces and window/door jambs. */
export function buildArchitecturalDimensionChains(plan: LayoutFloorPlan) {
  const enclosed=plan.rooms.filter(r=>!r.outdoor);
  const left=Math.min(...enclosed.map(r=>r.x)),right=Math.max(...enclosed.map(r=>r.x+r.width));
  const back=Math.max(...enclosed.map(r=>r.y+r.depth));
  const eq=(a:number,b:number)=>Math.abs(a-b)<1e-5;
  const points=(v:number[],max:number)=>[...new Set(v.filter(x=>x>=-1e-5&&x<=max+1e-5).map(x=>Math.round(x*1e6)/1e6))].sort((a,b)=>a-b);
  const leftPartitions=points([0,plan.depth,...enclosed.filter(r=>eq(r.x,left)).flatMap(r=>[r.y,r.y+r.depth])],plan.depth);
  const rightPartitions=points([0,plan.depth,...enclosed.filter(r=>eq(r.x+r.width,right)).flatMap(r=>[r.y,r.y+r.depth])],plan.depth);
  return {
    rear:points([0,plan.width,...enclosed.filter(r=>eq(r.y+r.depth,back)).flatMap(r=>[r.x,r.x+r.width])],plan.width),
    front:points([0,plan.width,...plan.rooms.filter(r=>!r.id.startsWith("side-")&&eq(r.y,0)).flatMap(r=>[r.x,r.x+r.width])],plan.width),
    leftPartitions,rightPartitions,
    leftOpenings:points([...leftPartitions,...plan.openings.filter(o=>!o.horizontal&&eq(o.x,left)).flatMap(o=>[o.y,o.y+o.width])],plan.depth),
    rightOpenings:points([...rightPartitions,...plan.openings.filter(o=>!o.horizontal&&eq(o.x,right)).flatMap(o=>[o.y,o.y+o.width])],plan.depth),
  };
}
