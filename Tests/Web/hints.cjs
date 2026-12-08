const assert=require('node:assert/strict'),H=require('../../FruitySaga/Web/hints.js'),{RewardLedger}=require('../../FruitySaga/Web/ads.js'),P=require('../../FruitySaga/Web/player.js');
const save={completed:{}};P.setProfile(save,'Hint tester',1);
assert.equal(H.free(save,1),true);assert.equal(H.claimFree(save,1),true);assert.equal(H.free(save,1),false);assert.equal(H.claimFree(save,1),false,'The same stage cannot reset its free hint');assert.equal(H.free(save,2),true);
const loaded=JSON.parse(JSON.stringify(save));assert.equal(H.free(loaded,1),false,'Reload preserves use');loaded.active={level:2};assert.equal(H.free(loaded,1),false,'Changing/replaying stages does not reset it');assert.equal(H.claimFree(loaded,2),true);assert.equal(H.claimFree(loaded,1000),true);
for(const level of[-1,0,1001,1.5,NaN,'1']){assert.equal(H.free(loaded,level),false);assert.equal(H.claimFree(loaded,level),false);}
const ledger=new RewardLedger(loaded),coins=P.wallet(loaded).coins,a='a'.repeat(20),b='b'.repeat(20);let shown=0;
assert.equal(ledger.begin(a,{kind:'hint'}),true);if(ledger.settle(b,true))shown++;assert.equal(shown,0);if(ledger.settle(a,false))shown++;assert.equal(shown,0,'Skipping cannot unlock a hint');assert.equal(ledger.begin(b,{kind:'hint'}),true);if(ledger.settle(b,true))shown++;if(ledger.settle(b,true))shown++;assert.equal(shown,1,'One earned callback unlocks exactly one hint');assert.equal(P.wallet(loaded).coins,coins,'Hint ads do not pay coin rewards');assert.equal(H.free(loaded,1),false,'A rewarded hint never restores the free allowance');
assert.equal(ledger.begin('c'.repeat(20),{kind:'unknown'}),false);
console.log('Hints passed: one free per stage, reload/replay persistence, separate stages, no skipped/wrong/duplicate grants, one earned hint, no coin grant.');
