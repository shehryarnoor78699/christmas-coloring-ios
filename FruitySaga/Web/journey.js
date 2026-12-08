(function(root){
'use strict';
const node=typeof module!=='undefined'&&module.exports;
const P=node?require('./player.js'):root.FruitPlayer,S=node?require('./adventure.js'):root.FruitAdventure;
const titles=['First harvest','Cascade creek','Prism picnic','Frost garden','Woodland rescue','Golden ripening','Berry festival','Crystal crossing','Firefly hollow','Grand harvest'];
function mission(level){
 if(!Number.isInteger(level)||level<1||level>100)return null;
 const chapter=Math.floor((level-1)/10),stage=(level-1)%10,variant=(stage+chapter)%5;
 const tasks=[{kind:'chain',target:2,label:'Make a 2-wave cascade'},{kind:'specials',target:1,label:'Create a special fruit'},{kind:'clear',target:8,label:'Clear 8 fruit in one move'},{kind:'spare',target:6,label:'Finish with 6 moves left'},{kind:'ripe',target:1,label:'Ripen a golden fruit'}];
 const task={...tasks[variant]};if(level===1)Object.assign(task,tasks[3]);
 return{...task,level,title:titles[chapter],coins:10+chapter,starter:level%5===0?(level%15===0?'bomb':level%10===0?'burst':chapter%2?'col':'row'):null};
}
function metrics(game){const s=game.journeyStats;return s&&s.version===1?s:{version:1,chain:0,specials:0,clear:0};}
function record(game,result){if(!result?.valid||game.level>100)return;const s={...metrics(game)};let cleared=0;for(const e of result.events||[]){if(e.kind==='clear'){s.chain=Math.max(s.chain,e.chain||1);cleared+=e.cells.length;}if(e.kind==='drop')s.specials+=(e.created||[]).length;}s.clear=Math.max(s.clear,cleared);game.journeyStats=s;}
function value(game,task=mission(game.level)){if(!task)return 0;return task.kind==='spare'?game.moves:task.kind==='ripe'?game.ripeCreated||0:metrics(game)[task.kind]||0;}
function stamp(game){if(game.level>100||game.turn!==0||game.journeyStats)return false;game.journeyStats={version:1,chain:0,specials:0,clear:0};const m=mission(game.level);if(!m.starter)return false;const index=game.board.map((c,i)=>c&&!c.special?i:-1).filter(i=>i>=0).sort((a,b)=>Math.abs(a-35)-Math.abs(b-35))[0];if(index===undefined)return false;game.board[index]={...game.board[index],type:m.starter==='bomb'?-1:game.board[index].type,special:m.starter};return true;}
function progress(save){let count=0;while(count<100&&save.completed?.[count+1]?.stars>=1)count++;const next=Math.min(100,(Math.floor(count/5)+1)*5);return{count,next,remaining:next-count};}
function mastery(save,level){const chapter=Math.max(0,Math.min(9,Math.floor((level-1)/10))),first=chapter*10+1;let stars=0,wins=0;for(let i=first;i<first+10;i++){const record=save.completed?.[i];stars+=Math.max(0,Math.min(5,Number(record?.stars)||0));if(record?.stars>=1)wins++;}return{chapter:chapter+1,first,last:first+9,stars,wins,target:35,claimed:!!save.adventure?.trailRewards?.mastery?.[chapter+1]};}
function award(save,game){
 if(game.status!=='won'||game.level>100)return{coins:0,bonus:null,chests:[]};
 const a=S.ensure(save);a.trailRewards??={bonus:{},chests:{}};a.trailRewards.bonus??={};a.trailRewards.chests??={};a.trailRewards.mastery??={};const m=mission(game.level),out={coins:0,bonus:null,chests:[],mastery:[]};
 if(value(game,m)>=m.target&&!a.trailRewards.bonus[game.level]){a.trailRewards.bonus[game.level]=true;out.bonus=m;out.coins+=m.coins;}
 const count=progress(save).count;
 for(let end=5;end<=count;end+=5){if(a.trailRewards.chests[end])continue;const coins=20+Math.floor(end/10)*5,kind=['seed','glide','firefly','vine'][(end/5-1)%4],charges=end%20===0?2:1;a.trailRewards.chests[end]=true;const granted=Math.min(charges,99-a.boosters[kind]);a.boosters[kind]+=granted;out.coins+=coins;out.chests.push({end,coins,kind,charges:granted});}
 for(let chapter=1;chapter<=10;chapter++){const badge=mastery(save,chapter*10);if(badge.wins<10||badge.stars<badge.target||badge.claimed)continue;a.trailRewards.mastery[chapter]=true;const charges=Math.min(1,99-a.boosters.firefly);a.boosters.firefly+=charges;out.coins+=50;out.mastery.push({chapter,coins:50,kind:'firefly',charges});}
 P.wallet(save).coins+=out.coins;return out;
}
const api={mission,metrics,record,value,stamp,progress,mastery,award};if(node)module.exports=api;else root.FruitJourney=api;
})(typeof window==='undefined'?globalThis:window);
