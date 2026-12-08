const assert=require('node:assert/strict'),Shop=require('../../FruitySaga/Web/power-shop.js'),S=require('../../FruitySaga/Web/adventure.js'),P=require('../../FruitySaga/Web/player.js'),{RewardLedger}=require('../../FruitySaga/Web/ads.js');
const now=Date.parse('2026-10-27T18:59:00Z'),tomorrow=Date.parse('2026-10-27T19:00:00Z');
function fresh(coins=10000){const save={completed:{},wallet:{coins,claimed:{},welcomeClaimed:true}};S.ensure(save,now);return save;}
for(const key of Shop.keys){let save=fresh(),wallet=save.wallet.coins,start=Shop.stock(save,key,now);
 for(const price of[100,200,400]){assert.equal(Shop.preview(save,key,now).price,price);assert.ok(Shop.buy(save,key,now));wallet-=price;assert.equal(save.wallet.coins,wallet);save=JSON.parse(JSON.stringify(save));}
 assert.equal(Shop.stock(save,key,now),start+3);assert.equal(Shop.preview(save,key,now).price,null);assert.equal(Shop.buy(save,key,now),false);assert.equal(save.wallet.coins,wallet);
 assert.ok(Shop.grantAd(save,key,now));assert.ok(Shop.grantAd(save,key,now));assert.equal(Shop.grantAd(save,key,now),false);assert.equal(save.wallet.coins,wallet);assert.equal(Shop.stock(save,key,now),start+5);
 assert.equal(Shop.preview(save,key,now).coinsUsed,3);assert.equal(Shop.preview(save,key,now).adsUsed,2);
 assert.equal(Shop.preview(save,key,tomorrow).price,100);assert.equal(Shop.preview(save,key,tomorrow).adsUsed,0);assert.ok(Shop.buy(save,key,tomorrow));assert.equal(Shop.preview(save,key,tomorrow).price,200);
}
const save=fresh();assert.ok(S.buyBooster(save,'seed',now));assert.equal(Shop.preview(save,'seed',now).price,200);assert.equal(Shop.preview(save,'vine',now).price,100,'Each power has independent counters');
assert.equal(Shop.buy(fresh(99),'seed',now),false);assert.equal(Shop.preview(fresh(99),'seed',now).coinsUsed,0,'No failed-payment debit');
const full=fresh();full.adventure.boosters.seed=99;assert.equal(Shop.buy(full,'seed',now),false);assert.equal(Shop.grantAd(full,'seed',now),false);assert.equal(Shop.preview(full,'seed',now).adsUsed,0);
const earned=fresh(),ledger=new RewardLedger(earned,()=>now),id=n=>String(n).padStart(20,'0');
assert.ok(ledger.begin(id(1),{kind:'catalog',rewardId:'hammer'}));assert.equal(ledger.settle(id(1),false),false);assert.equal(Shop.preview(earned,'seed',now).adsUsed,0,'Skipped ad does not spend a daily claim');
assert.ok(ledger.begin(id(2),{kind:'catalog',rewardId:'hammer'}));assert.ok(ledger.settle(id(2),true));assert.equal(ledger.settle(id(2),true),false);assert.ok(ledger.begin(id(3),{kind:'power',powerKey:'seed'}));assert.ok(ledger.settle(id(3),true));assert.equal(ledger.begin(id(4),{kind:'catalog',rewardId:'hammer'}),false,'Home Hammer cannot bypass the selected-power cap');assert.equal(ledger.begin(id(5),{kind:'power',powerKey:'seed'}),false);assert.equal(Shop.preview(earned,'seed',now).adsUsed,2);
for(const key of['shuffle','hint']){assert.ok(ledger.begin(id(key==='shuffle'?6:7),{kind:'power',powerKey:key}));assert.ok(ledger.settle(id(key==='shuffle'?6:7),true));assert.equal(Shop.stock(earned,key,now),1);assert.ok(Shop.consume(earned,key,now));assert.equal(Shop.stock(earned,key,now),0);}
let clock=now;const midnight=fresh(),late=new RewardLedger(midnight,()=>clock);assert.ok(late.begin(id(10),{kind:'power',powerKey:'vine'}));clock=tomorrow;assert.ok(late.settle(id(10),true));assert.equal(Shop.preview(midnight,'vine',tomorrow).adsUsed,1,'Midnight-crossing reward counts on the day it is earned');
const beforeDay=Shop.preview(save,'seed',tomorrow).day;assert.equal(Shop.preview(save,'seed',now).day,beforeDay,'Rolling the clock backwards does not reset quotas');
console.log('Power shop passed: six tools, 100/200/400 prices, 3 coin+2 ad caps per power/day, persisted quotas, Pakistan-midnight reset, no cap bypass from Home/Backpack, duplicate/skip/full-stock safety, saved hint/shuffle charges.');
