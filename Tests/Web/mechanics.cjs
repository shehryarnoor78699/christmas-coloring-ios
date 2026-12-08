const assert=require('node:assert/strict'),E=require('../../FruitySaga/Web/engine.js');
for(let direction=0;direction<4;direction++){
 const e=new E(69);e.gravity=direction;const original=e.clone();let holes=0;for(let i=0;i<64;i++)if(e.playable(i)&&i%7===0){e.board[i]=null;holes++;}
 const motions=e.collapse();assert.equal(motions.filter(m=>m.from===null).length,holes);
 for(const m of motions){assert.ok(e.playable(m.to));if(m.from===null)continue;assert.deepEqual(e.board[m.to],original[m.from]);const r=Math.floor(m.to/8),c=m.to%8,sr=Math.floor(m.from/8),sc=m.from%8;if(direction%2===0){assert.equal(c,sc);assert.ok(direction===0?r>=sr:r<=sr);for(let row=Math.min(r,sr);row<=Math.max(r,sr);row++)assert.ok(e.playable(row*8+c));}else{assert.equal(r,sr);assert.ok(direction===1?c<=sc:c>=sc);for(let col=Math.min(c,sc);col<=Math.max(c,sc);col++)assert.ok(e.playable(r*8+col));}}
 e.board.forEach((cell,i)=>assert.equal(!!cell,e.playable(i)));
}
for(const length of[4,5]){const e=new E(1),f=e.config.fruits;e.board=Array.from({length:64},(_,i)=>({type:f[(Math.floor(i/8)+i%8)%5],special:null}));for(let i=0;i<length;i++)e.board[i]={type:f[0],special:null};e.board[length].type=f[2];e.board[2].type=f[1];e.board[10].type=f[0];assert.equal(e.groups().length,0);const result=e.move(10,2);assert.ok(result.valid);assert.equal(result.events.find(x=>x.kind==='drop').board[2].special,length===4?'row':'bomb');}
const e=new E(69),ice=[...e.ice],crates=[...e.crates],p=e.progress();assert.ok(e.shuffle());assert.deepEqual(e.ice,ice);assert.deepEqual(e.crates,crates);assert.deepEqual(e.progress(),p);assert.ok(e.shuffle());assert.ok(e.shuffle());assert.equal(e.shuffle(),false);
console.log('Passed: four-direction segment boundaries; stripe and rainbow creation; shuffle preserves terrain and goals.');

