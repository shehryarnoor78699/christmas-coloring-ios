const assert=require('node:assert/strict'),P=require('../../FruitySaga/Web/player.js');
const save={completed:{}};assert.equal(P.wallet(save).coins,0);assert.deepEqual(P.setProfile(save,'   '),{ok:false,reward:0});assert.equal(P.wallet(save).coins,0);
assert.deepEqual(P.setProfile(save,'  Test   Player  ',7),{ok:true,reward:25});assert.equal(save.profile.name,'Test Player');assert.equal(save.profile.avatar,7);assert.equal(P.setProfile(save,'Renamed',18).reward,0);assert.equal(save.wallet.coins,25);
assert.equal(P.award(save,1,2),40);assert.equal(P.award(save,1,2),0);assert.equal(P.award(save,1,1),0);assert.equal(P.award(save,1,3),10);assert.equal(save.wallet.coins,75);
assert.ok(P.spend(save,15));assert.equal(save.wallet.coins,60);assert.equal(P.spend(save,61),false);assert.equal(P.spend(save,-5),false);assert.equal(save.wallet.coins,60);
const restored=JSON.parse(JSON.stringify(save));assert.equal(P.award(restored,1,3),0);assert.equal(P.wallet(restored).coins,60);assert.equal(restored.profile.name,'Renamed');
const legacy={completed:{1:{stars:3,score:1000},2:{stars:2,score:2500}}};assert.equal(P.wallet(legacy).coins,90);assert.equal(P.wallet(legacy).coins,90);assert.equal(P.award(legacy,1,3),0);assert.equal(P.totalScore(legacy),3500);assert.equal(P.name('x'.repeat(30)).length,20);assert.equal(P.name(' \u0000 A\n B '),'A B');
console.log('Player tests passed: name validation, one-time welcome coins, reward migration, no duplicate coin rewards, spending and save/reload.');
