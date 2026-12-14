// Deterministic route/economy estimate. Does not replace a human playthrough.
// Run Godot tools/export_balance.gd first, then: node tools/simulate_balance.mjs layout.json report.json
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const P=JSON.parse(fs.readFileSync(path.join(root,'assets/campaign.json'),'utf8'));
const layout=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const nodes=P.nodes, nodeById=Object.fromEntries(nodes.map(n=>[n.id,n]));
function stats(owned){
 const s={...P.base_stats};
 for(const op of ['max','add','mul']) for(const n of nodes) if(owned.has(n.id)) for(const [k,v] of Object.entries(n.effects[op]??{})) s[k]=op==='max'?Math.max(s[k],v):op==='add'?s[k]+v:s[k]*v;
 s.move*=s.move_bonus;s.sprint*=s.move_bonus;return s;
}
function density(t){return P.density_scale*(.35+.65*Math.exp(-(((t.x+6)/17)**4)-(((t.z-8)/5.8)**4))+.45*Math.exp(-(((t.x+8)/10)**2)-(((t.z+3.2)/3.6)**2)));}
for(const sample of layout.statsChecks??[]){
 const actual=stats(new Set(sample.owned));
 for(const key of Object.keys(actual))if(Math.abs(actual[key]-sample.stats[key])>1e-8)throw new Error('Godot/simulator stat mismatch: '+key);
}
const tileBase=layout.tiles.map(t=>({...t,density:t.density??density(t)}));
const D=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
function run(config){
 const tiles=tileBase.map(t=>({...t,h:t.max})),total=tiles.reduce((s,t)=>s+t.max*t.density*8,0);
 let remaining=total,coins=0,bag=0,time=0,position={x:16,z:2},owned=new Set(),s=stats(owned),state='work',destination=null,manualTarget=null;
 let manualMass=0,droneMass=0,travelSeconds=0,menuSeconds=0,workSeconds=0,meltSeconds=0,repairMass=0;
 const heater={x:9,z:-3},npc={x:14,z:-1.8},repairPos=[{x:-4,z:1.7},{x:18,z:12},{x:-7,z:-5.8}],repaired=[false,false,false];
 const log=[],history=[],milestones={},drones=Array.from({length:4},()=>({x:9,z:-3}));
 let menuLeft=0,chosenNode=null,firstPurchase=null,repairIndex=-1;
 function progress(){return 1-remaining/total;}
 function available(){return nodes.filter(n=>!owned.has(n.id)&&n.req.every(p=>owned.has(p))&&progress()+1e-6>=n.clear_gate);}
 function nextNode(){const av=available();return av.sort((a,b)=>score(a)-score(b))[0];}
 function score(n){let score=n.cost;if(config.policy==='production')score*=n.id.startsWith('move_')?1.7:n.id.startsWith('tool_')?.8:n.id.startsWith('bag_')?.85:1;if(config.policy==='automation')score*=n.id.startsWith('auto_')?.65:n.id.startsWith('bag_')?.9:1.2;return score;}
 function bank(amount){amount=Math.min(bag,amount);bag-=amount;coins+=amount*P.coin_per_mass*s.coin_multiplier;}
 function remove(t,work){const h=Math.min(t.h,work/t.density);t.h-=h;let m=h*t.density*8;remaining-=m;return m;}
 function clear(target,radius,power,manual){let amount=0;for(const t of tiles){if(t.h<=0)continue;let d=D(t,target);if(d>radius)continue;let work=power*(manual?(.45+.55*(1-d/radius)):1);if(manual&&s.remote_full<=0)work=Math.min(work,(s.capacity-bag)/8);if(work<=0)break;let m=remove(t,work);amount+=m;if(manual)bag+=m;else coins+=m*P.coin_per_mass*s.coin_multiplier*s.drone_yield;}return amount;}
 function nearest(origin,range=200,excluded=new Set()){let best=null,dist=Infinity;for(const t of tiles){if(t.h<=1e-10||excluded.has(t.i)||D(t,position)>range)continue;let d=D(origin,t);if(d<dist){dist=d;best=t;}}return best;}
 function go(to,after){destination={...to,after};state='travel';}
 function zoneProgress(z){let rem=0,max=0;for(const t of tiles)if(t.zone===z){rem+=t.h*t.density;max+=t.max*t.density;}return 1-rem/max;}
 function affordableRepair(){for(let i=0;i<3;i++)if(!repaired[i]&&zoneProgress(i)>=.95&&coins>=Math.ceil(P.repair_costs[i]*s.repair_multiplier))return i;return -1;}
 const dt=.5;
 while(time<12*3600){
  time+=dt;
  const excluded=new Set();
  for(let i=0;i<(state==='shop'?0:s.drone_count);i++){
   const drone=drones[i],t=nearest(drone,s.drone_range,excluded);if(!t)continue;excluded.add(t.i);
   let d=D(drone,t),step=Math.min(1,dt*s.drone_speed/Math.max(.001,d));drone.x+=(t.x-drone.x)*step;drone.z+=(t.z-drone.z)*step;
   if(D(drone,t)<=1.8)droneMass+=clear(t,s.drone_radius,s.drone_power*dt,false);
  }
  if(state==='shop'){}else if(s.remote_full>0)bank(bag);else if(D(position,heater)<s.melt_radius)bank(dt*Math.max(s.melt_rate,s.capacity*s.melt_capacity_rate)*s.melt_multiplier);else if(s.remote_rate>0)bank(dt*s.capacity*s.remote_rate);
  if(state==='travel'){
   travelSeconds+=dt;let d=D(position,destination),step=Math.min(1,dt*s.sprint/(config.detour*Math.max(.001,d)));position.x+=(destination.x-position.x)*step;position.z+=(destination.z-position.z)*step;
   if(d<.3){position={x:destination.x,z:destination.z};state=destination.after;}
  }else if(state==='shop'){
   if(menuLeft<=0)menuLeft=config.menu;
   menuSeconds+=dt;menuLeft-=dt;
   if(menuLeft<=0){
    // Buy available research in a batch, retaining enough for all facility repairs.
    const reserve=repaired.every(Boolean)?0:P.repair_costs.reduce((a,b)=>a+b,0)*s.repair_multiplier*(progress()>.8?1:0);
    let bought=false;
    while(true){let n=nextNode();if(!n||coins<n.cost+reserve)break;coins-=n.cost;owned.add(n.id);s=stats(owned);log.push({id:n.id,minutes:time/60,progress:progress(),cost:n.cost});bought=true;if(firstPurchase===null)firstPurchase=time/60;}
    if(!bought&&chosenNode&&coins>=chosenNode.cost){coins-=chosenNode.cost;owned.add(chosenNode.id);s=stats(owned);log.push({id:chosenNode.id,minutes:time/60,progress:progress(),cost:chosenNode.cost});if(firstPurchase===null)firstPurchase=time/60;}
    state='work';chosenNode=null;manualTarget=null;
   }
  }else if(state==='melt'){
   meltSeconds+=dt;if(bag<.01){state='work';manualTarget=null;}
  }else if(state==='repair'){
   const i=repairIndex;
   if(coins>=Math.ceil(P.repair_costs[i]*s.repair_multiplier)&&zoneProgress(i)>=.95){coins-=Math.ceil(P.repair_costs[i]*s.repair_multiplier);repaired[i]=true;for(const t of tiles)if(t.zone===i){let m=remove(t,t.h*t.density);repairMass+=m;}log.push({id:'repair_'+i,minutes:time/60,progress:progress()});}
   state='work';manualTarget=null;
  }else{
   const n=nextNode(),ri=affordableRepair();
   if(ri>=0){repairIndex=ri;go(repairPos[ri],'repair');}
   else if(n&&coins>=n.cost&&time>(log.at(-1)?.minutes??-100)*60+config.visitCooldown){chosenNode=n;go(npc,'shop');}
   else if(bag>=s.capacity-.01&&s.remote_full<=0&&s.remote_rate*s.capacity<20){go(heater,'melt');}
   else{
    if(!manualTarget||manualTarget.h<=1e-10)manualTarget=nearest(position);
    if(manualTarget){
     const distance=D(position,manualTarget),reach=Math.min(3.2,s.radius*.8);
     if(distance>reach+.05){travelSeconds+=dt;const step=Math.min(distance-reach,dt*s.sprint/config.detour);position.x+=(manualTarget.x-position.x)/distance*step;position.z+=(manualTarget.z-position.z)/distance*step;}
     else if(bag<s.capacity-.01||s.remote_full>0){workSeconds+=dt;manualMass+=clear(manualTarget,s.radius,s.power*dt*config.efficiency,true);}
     else workSeconds+=dt;
    }
   }
  }
  if(time%60===0)history.push({minutes:time/60,progress:progress(),owned:owned.size,coins,manualRate:s.power*s.radius*s.radius});
  for(const p of [.01,.1,.25,.5,.75,.9,.99])if(progress()>=p&&!milestones[p])milestones[p]=time/60;
  if(progress()>=.99999&&repaired.every(Boolean))break;
 }
 return {profile:config.name,minutes:+(time/60).toFixed(2),completed:progress()>=.99999&&repaired.every(Boolean),firstPurchaseMinutes:firstPurchase,upgrades:owned.size,progress:progress(),milestones,manualMass,droneMass,repairMass,totalWork:total,travelMinutes:travelSeconds/60,menuMinutes:menuSeconds/60,workMinutes:workSeconds/60,meltMinutes:meltSeconds/60,coins,finalStats:s,purchases:log,history};
}
const configs=[{name:'숙련',efficiency:.9,detour:1.1,menu:8,visitCooldown:30,policy:'production'},{name:'표준',efficiency:.68,detour:1.35,menu:15,visitCooldown:45,policy:'balanced'},{name:'여유',efficiency:.5,detour:1.6,menu:25,visitCooldown:70,policy:'balanced'}];
configs.push({...configs[1],name:'표준·장비 우선',policy:'production'},{...configs[1],name:'표준·자동화 우선',policy:'automation'});
const selected=process.argv.find(x=>x.startsWith("--profile="))?.slice(10);
const results=configs.filter(x=>!selected||x.name===selected).map(run);
for(const result of results)console.log(JSON.stringify({profile:result.profile,minutes:result.minutes,completed:result.completed,first:result.firstPurchaseMinutes,upgrades:result.upgrades,milestones:result.milestones,travel:result.travelMinutes,work:result.workMinutes}));
const normal=results.find(r=>r.profile==='표준');
if(results.some(r=>!r.completed)||normal.minutes<160||normal.minutes>200)throw new Error('Campaign outside target range or incomplete');
const report={version:P.version,goalTons:P.goal_tons,targetMinutes:P.target_minutes,assumptions:configs,results,statsChecks:layout.statsChecks};
if(process.argv[3])fs.writeFileSync(process.argv[3],JSON.stringify(report,null,2)+'\n');
