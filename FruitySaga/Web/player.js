(function(root){
'use strict';
function name(value){return Array.from(String(value||'').replace(/[\u0000-\u001f\u007f]/g,'').trim().replace(/\s+/g,' ')).slice(0,20).join('');}
function stageReward(stars){return 20+Math.max(1,Math.min(5,Number(stars)||1))*10;}
function wallet(save){if(!save.wallet||!Number.isFinite(save.wallet.coins)||save.wallet.coins<0){const claimed={};let coins=0;for(const[id,result]of Object.entries(save.completed||{})){claimed[id]=stageReward(result.stars);coins+=claimed[id];}save.wallet={coins,claimed,welcomeClaimed:false};}save.wallet.claimed??={};return save.wallet;}
function setProfile(save,value,avatar=1){const clean=name(value);if(!clean)return{ok:false,reward:0};const w=wallet(save),reward=w.welcomeClaimed?0:25;save.profile={...save.profile,name:clean,avatar:Number.isInteger(avatar)&&avatar>=0&&avatar<24?avatar:1};w.coins+=reward;w.welcomeClaimed=true;return{ok:true,reward};}
function award(save,id,stars){const w=wallet(save),reward=Math.max(0,stageReward(stars)-(Number(w.claimed[id])||0));w.coins+=reward;w.claimed[id]=Math.max(Number(w.claimed[id])||0,stageReward(stars));return reward;}
function spend(save,amount){const w=wallet(save);if(!Number.isInteger(amount)||amount<=0||w.coins<amount)return false;w.coins-=amount;return true;}
function totalScore(save){return Object.values(save.completed||{}).reduce((sum,r)=>sum+(Number.isFinite(r.score)&&r.score>0?r.score:0),0);}
const api={name,wallet,setProfile,award,spend,totalScore,stageReward};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitPlayer=api;
})(typeof window==='undefined'?globalThis:window);
