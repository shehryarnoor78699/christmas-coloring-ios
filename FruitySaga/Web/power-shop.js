(function(root){
'use strict';
const node=typeof module!=='undefined'&&module.exports,S=node?require('./adventure.js'):root.FruitAdventure;
const definitions={...S.BOOSTERS,shuffle:{name:'Fruit Shuffle',description:'Mix the board into a fresh playable arrangement. No move spent.'},hint:{name:'Fresh Hint',description:'Reveal two fruits you can swap to make a match.'}};
const keys=Object.keys(definitions);
function state(save,now){const a=S.ensure(save,now);a.toolCharges??={};for(const key of ['shuffle','hint'])a.toolCharges[key]=Math.max(0,Math.min(99,Math.floor(Number(a.toolCharges[key])||0)));return {a};}
function inventory(a,key){return key==='hint'||key==='shuffle'?a.toolCharges:a.boosters;}
function stock(save,key,now){if(!keys.includes(key))return 0;return inventory(state(save,now).a,key)[key]||0;}
function preview(save,key,now){if(!keys.includes(key))return null;const quantity=stock(save,key,now);return {key,quantity,price:0,canBuy:quantity<99,included:true};}
function refill(save,key,now){if(!preview(save,key,now)?.canBuy)return false;const bag=inventory(state(save,now).a,key);bag[key]=(bag[key]||0)+1;return true;}
function consume(save,key,now){if(!keys.includes(key))return false;const bag=inventory(state(save,now).a,key);if(!bag[key])return false;bag[key]--;return true;}
const api={definitions,keys,state,stock,preview,buy:refill,refill,consume};if(node)module.exports=api;else root.FruitPowerShop=api;
})(typeof window==='undefined'?globalThis:window);
