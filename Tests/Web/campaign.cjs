const fs=require('fs'),assert=require('assert/strict'),C=require('../../FruitySaga/Web/levels.js'),E=require('../../FruitySaga/Web/engine.js');
assert.equal(C.LEVELS.length,2000);assert.equal(new Set(C.LEVELS.map(l=>l.mask.join(''))).size,2000);assert.equal(C.WORLDS.length,200);assert.equal(C.FRUITS.length,24);
let totalMoves=0,shifts=0,wins=0;const failed=[],results=[];
for(const l of C.LEVELS){let solved=false,best=0,bestSeed=0;for(let attempt=0;attempt<6&&!solved;attempt++){
 let e=new E(l.id,0);assert.equal(e.groups().length,0);assert.ok(e.findMove());assert.equal(new Set(l.fruits).size,l.fruits.length);const start=JSON.stringify(e.snapshot());assert.equal(e.move(7,8).valid,false);assert.equal(JSON.stringify(e.snapshot()),start);
 while(e.status==='playing'){
 const legal=e.legalMoves();assert.ok(legal.length);let choice=null,max=-Infinity;const before=e.ratio();for(const pair of legal){const next=e.fork(),r=next.move(...pair);const created=next.board.filter(x=>x?.special).length;let score=(next.ratio()-before)*30000+(next.score-e.score)*.04+created*16;if(next.status==='won')score+=1e6;if(attempt>0)score+=(Math.sin(pair[0]*73+pair[1]*19+attempt*31+e.turn*41)+1)*(attempt*10);if(score>max){max=score;choice={next,r};}}
 e=choice.next;totalMoves++;shifts+=choice.r.events.filter(x=>x.kind==='gravity').length;
 assert.equal(e.groups().length,0);assert.ok(e.crates.every(n=>n>=0));assert.ok(e.ice.every(n=>n>=0));e.board.forEach((c,i)=>assert.equal(!!c,e.playable(i)));
 }
 if(e.ratio()>best){best=e.ratio();bestSeed=attempt;}
 if(e.status==='won'){solved=true;wins++;results.push({level:l.id,won:true,seed:0,strategy:attempt,movesRemaining:e.moves,score:e.score});}
 }if(!solved){failed.push({id:l.id,mode:l.mode,progress:best,seed:bestSeed});results.push({level:l.id,won:false,progress:best});}
 if(l.id%100===0)console.log('World '+l.world+' tested; solved '+wins+'/'+l.id);
}
const output={levels:2000,uniqueLayouts:2000,uniqueFruitMixes:new Set(C.LEVELS.map(l=>[...l.fruits].sort((a,b)=>a-b).join(','))).size,simulatedMoves:totalMoves,gravityShifts:shifts,solvableWithGreedySearch:wins,failed,results};if(failed.length)console.log(JSON.stringify(failed));assert.equal(wins,2000,'Every default stage must have a demonstrated winning path');if(process.env.FRUIT_VALIDATION_PATH)fs.writeFileSync(process.env.FRUIT_VALIDATION_PATH,JSON.stringify(output,null,2)+'\n');console.log(JSON.stringify({...output,results:undefined}));




