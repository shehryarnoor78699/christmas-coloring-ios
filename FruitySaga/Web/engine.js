(function(root){
'use strict';
const C=typeof module!=='undefined'&&module.exports?require('./levels.js'):root.FruitCampaign;
const empty=()=>Array(64).fill(0),copy=a=>a.map(x=>x?{...x}:null);
class SugarEngine {
 constructor(level=1,seedOffset=0){this.load(level,seedOffset);}
 load(level=1,seedOffset=0){
  this.level=Math.max(1,Math.min(C.LEVELS.length,Number(level)||1));this.config=C.LEVELS[this.level-1];this.rngState=(this.config.seed+seedOffset*9973)>>>0;
  this.journeyStats=null;this.score=0;this.moves=this.config.moves;this.turn=0;this.gravity=this.config.gravity;this.shuffles=3;this.status='playing';this.mistakes=0;this.failureReason=null;this.continueCount=0;this.collected={};this.clearedIce=0;this.brokenCrates=0;this.weedCleared=0;this.weedBudget=0;this.wetCleared=0;this.ripeCreated=0;
  this.crates=[...this.config.crates];this.ice=[...this.config.ice];this.moss=empty();this.pods=empty();this.water=empty();
  const stage=(this.level-1)%10;this.weather=this.level===1?'clear':stage===1?'sun':stage===2?'rain':stage===3?'breeze':['clear','rain','sun','breeze'][(this.config.world+stage)%4];this.shiftEvery=this.weather==='breeze'?3:this.config.shiftEvery;
  const candidates=this.config.mask.map((v,i)=>v&&!this.crates[i]&&!this.ice[i]&&i>=8&&i<56&&i%8>0&&i%8<7?i:-1).filter(i=>i>=0).sort((a,b)=>((a*37+this.level*13)%67)-((b*37+this.level*13)%67));
  const mossCount=this.level>=14&&[3,8].includes(stage)?(this.level>=50?3:2):this.level>=27&&[6,9].includes(stage)?1:0,podCount=this.level>=27&&[6,9].includes(stage)?1:0;
  for(const i of candidates){if(this.pods.filter(Boolean).length>=podCount)break;this.pods[i]=2;this.weedBudget+=2;}
  for(const i of candidates){if(this.moss.filter(Boolean).length>=mossCount)break;if(this.pods[i]||this.neighbors(i).some(j=>this.moss[j]||this.pods[j]))continue;this.moss[i]=1;this.weedBudget++;}
  this.generate();return this;
 }
 rand(n){this.rngState=(Math.imul(this.rngState,1664525)+1013904223)>>>0;return Math.floor(this.rngState/4294967296*n);}
 candy(){return{type:this.config.fruits[this.rand(this.config.fruits.length)],special:null,ripeness:0};}
 adjacent(a,b){return a>=0&&b>=0&&a<64&&b<64&&Math.abs(a%8-b%8)+Math.abs(Math.floor(a/8)-Math.floor(b/8))===1;}
 neighbors(i){return[i-1,i+1,i-8,i+8].filter(j=>this.adjacent(i,j));}
 playable(i){return i>=0&&i<64&&!!this.config.mask[i]&&!this.crates[i]&&!this.moss[i]&&!this.pods[i];}
 clone(){return copy(this.board);}
 fork(){const e=Object.assign(Object.create(SugarEngine.prototype),this);e.board=this.clone();for(const k of['ice','crates','moss','pods','water'])e[k]=[...this[k]];e.collected={...this.collected};return e;}
 progress(){const p=this.config.goals.map(g=>({...g,value:g.kind==='fruit'?(this.collected[g.fruit]||0):g.kind==='ice'?this.clearedIce:g.kind==='crate'?this.brokenCrates:this.score}));if(this.weedBudget)p.push({kind:'weed',label:'Garden weeds',target:this.weedBudget,value:this.weedCleared});return p;}
 ratio(){const p=this.progress();return p.reduce((n,g)=>n+Math.min(1,g.value/g.target),0)/p.length;}
 snapshot(){return{board:this.clone(),ice:[...this.ice],crates:[...this.crates],moss:[...this.moss],pods:[...this.pods],water:[...this.water],score:this.score,moves:this.moves,mistakes:this.mistakes,failureReason:this.failureReason,continueCount:this.continueCount,gravity:this.gravity,turn:this.turn,weather:this.weather,shiftEvery:this.shiftEvery,ripeCreated:this.ripeCreated,goals:this.progress()};}
 exportState(){const s={journeyStats:this.journeyStats?{...this.journeyStats}:null,...this.snapshot(),level:this.level,status:this.status,collected:{...this.collected},shuffles:this.shuffles,rngState:this.rngState,clearedIce:this.clearedIce,brokenCrates:this.brokenCrates,weedCleared:this.weedCleared,weedBudget:this.weedBudget,wetCleared:this.wetCleared};delete s.goals;return s;}
 importState(s){
  if(!s||s.level!==this.level||!Array.isArray(s.board)||s.board.length!==64)return false;
  const arrays={};for(const k of['ice','crates','moss','pods','water']){arrays[k]=Array.isArray(s[k])&&s[k].length===64?[...s[k]]:k==='ice'?[...this.config.ice]:k==='crates'?[...this.config.crates]:empty();if(arrays[k].some(n=>!Number.isInteger(n)||n<0||n>4))return false;}
  const valid=s.board.every((c,i)=>!this.config.mask[i]?c===null:(arrays.crates[i]||arrays.moss[i]||arrays.pods[i])?c===null:!!c&&(this.config.fruits.includes(c.type)||(c.type===-1&&c.special==='bomb'))&&[null,undefined,'row','col','burst','bomb','ripe'].includes(c.special));if(!valid||!Number.isFinite(s.moves)||s.moves<0||s.moves>100)return false;
  for(const k of['score','moves','turn','gravity','shuffles','rngState','clearedIce','brokenCrates','weedCleared','weedBudget','wetCleared','ripeCreated'])if(Number.isFinite(s[k])&&s[k]>=0)this[k]=s[k];
  this.gravity%=4;this.weedBudget=Number.isFinite(s.weedBudget)?s.weedBudget:0;this.weedCleared=Number.isFinite(s.weedCleared)?s.weedCleared:0;this.board=copy(s.board);Object.assign(this,arrays);this.collected={...s.collected};if(['clear','rain','sun','breeze'].includes(s.weather))this.weather=s.weather;this.shiftEvery=this.weather==='breeze'?3:this.config.shiftEvery;this.status=['playing','won','lost'].includes(s.status)?s.status:'playing';
  this.mistakes=Math.max(0,Math.min(3,Math.floor(s.mistakes||0)));this.continueCount=s.continueCount===1?1:0;this.failureReason=['mistakes','moves'].includes(s.failureReason)?s.failureReason:null;if(this.status==='playing'&&this.mistakes>=3){this.status='lost';this.failureReason='mistakes';}
  if(this.groups().length)return false;this.journeyStats=s.journeyStats?.version===1?{version:1,...Object.fromEntries(['chain','specials','clear'].map(k=>[k,Math.max(0,Math.min(10000,Number(s.journeyStats[k])||0))]))}:null;return true;
 }
 generate(){for(let attempt=0;attempt<600;attempt++){this.board=Array(64).fill(null);for(let i=0;i<64;i++){if(!this.playable(i))continue;let cell,tries=0;do{cell=this.candy();tries++;}while(tries<100&&((i%8>=2&&this.board[i-1]?.type===cell.type&&this.board[i-2]?.type===cell.type)||(i>=16&&this.board[i-8]?.type===cell.type&&this.board[i-16]?.type===cell.type)));this.board[i]=cell;}if(this.findMove())return;}throw Error('Unable to create a playable level '+this.level);}
 groups(){const out=[];for(let axis=0;axis<2;axis++)for(let line=0;line<8;line++){let run=[],prev=-9;const flush=()=>{if(run.length>=3)out.push({cells:[...run],axis});};for(let j=0;j<8;j++){const i=axis===0?line*8+j:j*8+line,t=this.board[i]?.type??-9;if(t===prev&&t>=0)run.push(i);else{flush();run=t>=0?[i]:[];prev=t;}}flush();}return out;}
 legalMoves(firstOnly=false){const out=[];for(let a=0;a<64;a++){if(!this.playable(a))continue;for(const b of[a+1,a+8]){if(!this.adjacent(a,b)||!this.playable(b))continue;const sa=this.board[a]?.special,sb=this.board[b]?.special;let valid=sa==='bomb'||sb==='bomb'||(sa&&sb);if(!valid){[this.board[a],this.board[b]]=[this.board[b],this.board[a]];valid=this.groups().length>0;[this.board[a],this.board[b]]=[this.board[b],this.board[a]];}if(valid){if(firstOnly)return[a,b];out.push([a,b]);}}}return firstOnly?null:out;}
 findMove(){return this.legalMoves(true);}
 collapse(){const motions=[];for(let line=0;line<8;line++){let segment=[];const flush=()=>{const filled=segment.filter(i=>this.board[i]).map(i=>({cell:this.board[i],from:i}));segment.forEach((to,j)=>{this.board[to]=j<filled.length?filled[j].cell:this.candy();motions.push({to,from:j<filled.length?filled[j].from:null});});segment=[];};for(let j=0;j<8;j++){const i=this.gravity===0?(7-j)*8+line:this.gravity===1?line*8+j:this.gravity===2?j*8+line:line*8+7-j;if(this.playable(i))segment.push(i);else flush();}flush();}return motions;}
 reshuffle(){
  const indices=this.board.map((c,i)=>this.playable(i)&&c?i:-1).filter(i=>i>=0),original=indices.map(i=>this.board[i]);
  // Keep earned special fruit and ripeness. Terrain and mission counters never move.
  for(let tries=0;tries<240;tries++){const mixed=[...original];for(let j=mixed.length-1;j>0;j--){const k=this.rand(j+1);[mixed[j],mixed[k]]=[mixed[k],mixed[j]];}indices.forEach((i,j)=>this.board[i]=mixed[j]);if(!this.groups().length&&this.findMove())return true;}
  this.generate();const specials=original.filter(c=>c.special);for(const cell of specials){const index=indices.find(i=>!this.board[i].special&&(cell.special==='bomb'||this.board[i].type===cell.type));if(index!==undefined)this.board[index]={...cell};}
  return true;
 }
 ensurePlayable(){if(this.status!=='playing'||this.findMove())return false;this.reshuffle();return true;}
 shuffle(){if(this.status!=='playing'||this.shuffles<=0)return false;this.reshuffle();this.shuffles--;return true;}
 move(a,b,options={}){
  if(this.status!=='playing'||!this.adjacent(a,b)||!this.playable(a)||!this.playable(b))return{valid:false,events:[]};
  const sa=this.board[a].special,sb=this.board[b].special,bomb=sa==='bomb'?a:sb==='bomb'?b:null;[this.board[a],this.board[b]]=[this.board[b],this.board[a]];let groups=this.groups(),initial=null,label='';const spentBombs=new Set();
  if(bomb!==null){
   const other=this.board[bomb],bombPosition=bomb===a?b:a;spentBombs.add(bombPosition);initial=new Set([a,b]);
   if(other.special==='bomb'){spentBombs.add(bomb);for(let i=0;i<64;i++)if(this.config.mask[i])initial.add(i);label='Rainbow Berry pair · whole garden';}
   else{const target=other.type,kind=other.special;for(let i=0;i<64;i++)if(this.board[i]?.type===target){if(kind==='row'||kind==='col')this.board[i].special=i%2?'row':'col';else if(kind==='burst'||kind==='ripe')this.board[i].special='burst';initial.add(i);}label=kind==='row'||kind==='col'?'Rainbow Berry + line · color blasts':kind==='burst'||kind==='ripe'?'Rainbow Berry + burst · color bursts':'Rainbow Berry harvest · '+C.FRUITS[target].name;}
  }else if(sa&&sb){
   initial=new Set([a,b]);const line=s=>s==='row'||s==='col',burst=s=>s==='burst'||s==='ripe',row=Math.floor(b/8),col=b%8;
   if(line(sa)&&line(sb)){this.board[a].special=this.board[b].special=null;for(let j=0;j<8;j++){initial.add(row*8+j);initial.add(j*8+col);}label='Cross harvest';}
   else if((line(sa)&&burst(sb))||(burst(sa)&&line(sb))){this.board[a].special=this.board[b].special=null;for(let d=-1;d<=1;d++)for(let j=0;j<8;j++){if(row+d>=0&&row+d<8)initial.add((row+d)*8+j);if(col+d>=0&&col+d<8)initial.add(j*8+col+d);}label='Three-way harvest';}
   else if(burst(sa)&&burst(sb)){this.board[a].special=this.board[b].special=null;for(let r=Math.max(0,row-2);r<=Math.min(7,row+2);r++)for(let c=Math.max(0,col-2);c<=Math.min(7,col+2);c++)initial.add(r*8+c);label='Grand fruit burst';}
  }
  if(!initial&&!groups.length&&!options.force){[this.board[a],this.board[b]]=[this.board[b],this.board[a]];if(!options.free&&++this.mistakes>=3){this.status='lost';this.failureReason='mistakes';}return{valid:false,mistake:true,events:[]};}
  if(!options.free){this.moves--;this.turn++;}const events=[];if(label)events.push({kind:'special',label,combo:{a,b,sa,sb},targets:[...initial],...this.snapshot()});if(options.force&&!groups.length&&!initial)events.push({kind:'swap',...this.snapshot()});return this.resolve(initial,groups,a,b,!options.free,events,spentBombs);
 }
 continueAttempt(){if(this.status!=='lost'||this.continueCount>=1)return false;this.continueCount++;this.mistakes=0;this.failureReason=null;this.moves=Math.min(100,Math.max(0,this.moves)+5);this.status='playing';this.ensurePlayable();return true;}
 useBooster(kind,a,b){
  if(this.status!=='playing')return{valid:false,events:[]};if(kind==='glide')return this.move(a,b,{free:true,force:true});
  const cells=new Set();if(kind==='seed'){if(!Number.isInteger(a)||!this.config.mask[a])return{valid:false,events:[]};cells.add(a);}
  else if(kind==='vine'){if(!Number.isInteger(a)||!this.config.mask[a])return{valid:false,events:[]};const vertical=this.gravity===1||this.gravity===3;for(let d=-1;d<=1;d++)for(let j=0;j<8;j++){const r=vertical?j:Math.floor(a/8)+d,c=vertical?a%8+d:j;if(r>=0&&r<8&&c>=0&&c<8&&this.config.mask[r*8+c])cells.add(r*8+c);}}
  else if(kind==='firefly'){const remaining=new Set(this.progress().filter(g=>g.kind==='fruit'&&g.value<g.target).map(g=>g.fruit));const ranked=this.config.mask.map((v,i)=>v?{i,n:this.pods[i]*25+this.moss[i]*18+this.crates[i]*12+this.ice[i]*9+(remaining.has(this.board[i]?.type)?4:0)}:null).filter(Boolean).sort((x,y)=>y.n-x.n||x.i-y.i),chosen=[];for(const {i}of ranked){if(chosen.length===3)break;if(chosen.some(j=>Math.abs(j%8-i%8)+Math.abs(Math.floor(j/8)-Math.floor(i/8))<3))continue;chosen.push(i);for(let r=Math.max(0,Math.floor(i/8)-1);r<=Math.min(7,Math.floor(i/8)+1);r++)for(let c=Math.max(0,i%8-1);c<=Math.min(7,i%8+1);c++)if(this.config.mask[r*8+c])cells.add(r*8+c);}}
  else return{valid:false,events:[]};return this.resolve(cells,[],a,b,false,[]);
 }
 resolve(initial,groups,a,b,useTurn,events,spentBombs=new Set()){
  let chain=0,clearedWeeds=0;
  while(initial||groups.length){
   if(++chain>60){this.generate();events.push({kind:'shuffle',...this.snapshot()});break;}
   const clear=new Set(),hitCrates=new Set(),hitMoss=new Set(),hitPods=new Set(),creations=new Map();
   const mark=i=>{if(i<0||i>=64||!this.config.mask[i])return;if(this.crates[i])hitCrates.add(i);else if(this.moss[i])hitMoss.add(i);else if(this.pods[i])hitPods.add(i);else if(this.board[i])clear.add(i);};
   if(initial)for(const i of initial)mark(i);else for(const g of groups)for(const i of g.cells)mark(i);
   if(!initial){for(const g of [...groups].sort((x,y)=>y.cells.length-x.cells.length)){if(g.cells.length<4)continue;const pos=[b,a,...g.cells].find(i=>g.cells.includes(i)&&!creations.has(i)&&(g.cells.length>=5||!this.board[i].special));if(pos!==undefined)creations.set(pos,{type:g.cells.length>=5?-1:this.board[pos].type,special:g.cells.length>=5?'bomb':g.axis===0?'row':'col',ripeness:0});}const intersections=new Map();for(const g of groups)for(const i of g.cells)intersections.set(i,(intersections.get(i)||0)+1);for(const[i,count]of intersections)if(count>1&&!this.board[i].special&&!creations.has(i))creations.set(i,{type:this.board[i].type,special:'burst',ripeness:0});}
   const queue=[...clear],fired=new Set();const add=i=>{const had=clear.has(i);mark(i);if(!had&&clear.has(i))queue.push(i);};
   while(queue.length){const i=queue.shift(),special=this.board[i]?.special;if(!special||fired.has(i))continue;fired.add(i);if(special==='row')for(let j=0;j<8;j++)add(Math.floor(i/8)*8+j);if(special==='col')for(let j=0;j<8;j++)add(j*8+i%8);if(special==='burst'||special==='ripe')for(let r=Math.max(0,Math.floor(i/8)-1);r<=Math.min(7,Math.floor(i/8)+1);r++)for(let c=Math.max(0,i%8-1);c<=Math.min(7,i%8+1);c++)add(r*8+c);if(special==='bomb'&&!spentBombs.has(i)){const counts=new Map();for(const cell of this.board)if(cell&&cell.type>=0)counts.set(cell.type,(counts.get(cell.type)||0)+1);const target=[...counts].sort((x,y)=>y[1]-x[1]||x[0]-y[0])[0]?.[0];for(let j=0;j<64;j++)if(this.board[j]?.type===target)add(j);}}
   for(const i of creations.keys())clear.delete(i);for(const i of clear)for(const j of this.neighbors(i)){if(this.crates[j])hitCrates.add(j);if(this.moss[j])hitMoss.add(j);if(this.pods[j])hitPods.add(j);}
   const before=this.snapshot(),iceHit=[],ripened=[],ripeNeighbors=new Set();let ripePoints=0;
   for(const i of clear){const cell=this.board[i],ripe=cell?.special==='ripe';if(cell?.type>=0)this.collected[cell.type]=(this.collected[cell.type]||0)+(ripe?2:1);if(ripe)ripePoints+=120;if(this.ice[i]){this.ice[i]--;this.clearedIce++;iceHit.push(i);}if(this.water[i]){this.water[i]=0;this.wetCleared++;ripePoints+=40;}for(const j of this.neighbors(i))if(!clear.has(j))ripeNeighbors.add(j);this.board[i]=null;}
   for(const i of hitCrates){this.crates[i]--;this.brokenCrates++;}for(const i of hitMoss){this.moss[i]=0;this.weedCleared++;clearedWeeds++;}for(const i of hitPods){this.pods[i]--;this.weedCleared++;clearedWeeds++;}
   for(const[i,cell]of creations)this.board[i]=cell;
   for(const i of ripeNeighbors){const cell=this.board[i];if(cell&&!cell.special&&!creations.has(i)){cell.ripeness=(cell.ripeness||0)+1;if(cell.ripeness>=3){cell.special='ripe';ripened.push(i);this.ripeCreated++;}}}
   const points=clear.size*60*Math.min(chain,6)+hitCrates.size*100+iceHit.length*40+ripePoints+(hitMoss.size+hitPods.size)*100;this.score+=points;
   events.push({kind:'clear',...before,cells:[...clear],fired:[...fired],hitCrates:[...hitCrates],hitMoss:[...hitMoss],hitPods:[...hitPods],iceHit,points,chain,afterGoals:this.progress()});const motions=this.collapse();events.push({kind:'drop',...this.snapshot(),motions,ripened,created:[...creations].map(([index,cell])=>({index,to:motions.find(m=>m.from===index)?.to??index,special:cell.special}))});initial=null;spentBombs.clear();groups=this.groups();
  }
  if(useTurn){this.applyWeather(events);this.growWeeds(events,clearedWeeds);if(this.turn%this.shiftEvery===0){this.gravity=(this.gravity+1)%4;events.push({kind:'gravity',...this.snapshot()});}}
  if(this.progress().every(g=>g.value>=g.target))this.status='won';else if(this.moves<=0){this.status='lost';this.failureReason='moves';}else if(this.ensurePlayable())events.push({kind:'shuffle',automatic:true,...this.snapshot()});
  return{valid:true,events,chain};
 }
 applyWeather(events){
  if(this.turn%3!==0)return;
  if(this.weather==='sun'){const cells=this.ice.map((n,i)=>n?i:-1).filter(i=>i>=0).slice(0,2);if(cells.length){for(const i of cells){this.ice[i]--;this.clearedIce++;this.score+=40;}events.push({kind:'weather',label:'Sunlight melts the frost',cells,...this.snapshot()});}}
  if(this.weather==='rain'){const dry=this.board.map((cell,i)=>cell&&!this.water[i]&&!this.ice[i]?i:-1).filter(i=>i>=0);const cells=[];for(let n=0;n<2&&dry.length;n++){const at=this.rand(dry.length),i=dry.splice(at,1)[0];this.water[i]=1;cells.push(i);}if(cells.length)events.push({kind:'weather',label:'Rain leaves fresh puddles',cells,...this.snapshot()});}
 }
 growWeeds(events,clearedWeeds){
  const mossCount=this.moss.filter(Boolean).length;if(mossCount>=6)return;const pods=this.pods.map((n,i)=>n?i:-1).filter(i=>i>=0);let sources=[];
  if(pods.length&&this.turn%4===0)sources=pods;else if(mossCount&&!clearedWeeds&&this.turn%3===0)sources=this.moss.map((n,i)=>n?i:-1).filter(i=>i>=0);
  const candidates=[...new Set(sources.flatMap(i=>this.neighbors(i)))].filter(i=>this.playable(i)&&this.board[i]&&!this.board[i].special&&!this.ice[i]);if(!candidates.length)return;
  const i=candidates[this.rand(candidates.length)];this.moss[i]=1;this.water[i]=0;this.board[i]=null;this.weedBudget++;events.push({kind:'growth',label:pods.length?'A Thorn Pod scatters moss':'Spore Moss spreads',cells:[i],...this.snapshot()});
 }
}
if(typeof module!=='undefined'&&module.exports)module.exports=SugarEngine;else root.SugarEngine=SugarEngine;
})(typeof window==='undefined'?globalThis:window);

