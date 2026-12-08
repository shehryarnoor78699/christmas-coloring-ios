const assert=require('node:assert/strict'),S=require('../../FruitySaga/Web/adventure.js'),P=require('../../FruitySaga/Web/player.js'),Shop=require('../../FruitySaga/Web/power-shop.js'),Hints=require('../../FruitySaga/Web/hints.js'),Engine=require('../../FruitySaga/Web/engine.js');
const save={completed:{}};S.ensure(save);const coins=P.wallet(save).coins;
for(let i=0;i<2000;i++)S.loseLife(save,'attempt-'+i);assert.equal(S.ensure(save).hearts.value,10);
for(const key of Shop.keys){for(let i=0;i<200;i++){if(!Shop.stock(save,key))assert.ok(Shop.refill(save,key));assert.ok(Shop.consume(save,key));}assert.ok(Shop.preview(save,key).included);}
assert.equal(P.wallet(save).coins,coins);for(let i=0;i<50;i++)assert.ok(Hints.claimFree(save,1));assert.equal(Hints.free(save,2001),false);
const e=new Engine(1);e.status='lost';e.moves=0;assert.ok(e.continueAttempt());assert.equal(e.status,'playing');assert.equal(e.moves,5);e.status='lost';assert.equal(e.continueAttempt(),false);
const fs=require('node:fs'),path=require('node:path'),web=path.resolve(__dirname,'../../FruitySaga/Web'),html=fs.readFileSync(path.join(web,'index.html'),'utf8');
assert.ok(!html.includes('src="ads.js"'));assert.ok(!html.includes('src="polish.js"'));for(const f of fs.readdirSync(web).filter(f=>f.endsWith('.js')))assert.ok(!fs.readFileSync(path.join(web,f),'utf8').includes('ca-app-pub-'),f);
console.log('PASS: unlimited retries and hints; free bounded refills; no coin spend; one included continue; no AdMob bundle.');

assert.ok(!html.includes('memory-grove'));assert.ok(!fs.readFileSync(path.join(web,'app.js'),'utf8').includes('or watch an ad'));
