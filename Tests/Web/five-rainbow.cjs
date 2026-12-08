const assert=require('node:assert/strict'),E=require('../../FruitySaga/Web/engine.js');
// A real neighboring swap creates a five-line, in either orientation and even
// when every fruit in the match already has a power (the missing-reward bug).
for(const vertical of[false,true])for(const ripe of[false,true]){
 const e=new E(1),f=e.config.fruits;e.board=Array.from({length:64},(_,i)=>({type:f[(Math.floor(i/8)+i%8)%5],special:null,ripeness:0}));
 const at=n=>vertical?n*8:n,from=vertical?17:10,to=at(2);
 for(let n=0;n<5;n++)e.board[at(n)]={type:f[0],special:ripe?'ripe':null,ripeness:0};
 e.board[at(5)].type=f[2];e.board[to]={type:f[1],special:null,ripeness:0};e.board[from]={type:f[0],special:ripe?'ripe':null,ripeness:0};
 assert.equal(e.groups().length,0);const result=e.move(from,to);assert.ok(result.valid);const first=result.events.find(x=>x.kind==='drop');assert.ok(first.board.some(c=>c?.special==='bomb'&&c.type===-1));assert.ok(first.created.some(c=>c.index===to&&c.special==='bomb'));
}
// Test each selected fruit, with the berry on either side of the swap.
for(const flipped of[false,true])for(const target of new E(1).config.fruits){
 const e=new E(1),a=flipped?1:0,b=flipped?0:1;e.board[a]={type:-1,special:'bomb',ripeness:0};e.board[b]={type:target,special:null,ripeness:0};
 const targets=e.board.map((c,i)=>c?.type===target?i:-1).filter(i=>i>=0),others=e.board.map((c,i)=>c&&c.type!==target&&i!==a?i:-1).filter(i=>i>=0),moves=e.moves;
 const result=e.move(a,b),clear=result.events.find(x=>x.kind==='clear');assert.ok(result.valid);assert.equal(e.moves,moves-1);for(const i of targets)assert.ok(clear.cells.includes(i));for(const i of others)assert.ok(!clear.cells.includes(i),'Unselected types stay until any subsequent cascade');assert.ok(clear.cells.includes(a)&&clear.cells.includes(b));
}
console.log('Five/Rainbow passed: horizontal and vertical five-line swaps, all-ripe special matches, saved black power creation, selected-type clear in both swap directions, other types preserved in first blast.');
