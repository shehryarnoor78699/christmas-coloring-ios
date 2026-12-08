(function(root){
'use strict';
const durations=Object.freeze({charge:220,beam:650,line:1000,lineLead:120,lineTravel:660,ring:420,shards:300,created:380,hammer:650,hammerLift:220,glide:650,firefly:1050,vine:900,shuffle:500});
// Ordinary swaps settle promptly. Power sweeps keep their separate 1s timeline.
function wave(chain=1){return{clear:chain>2?230:190,fall:chain>2?250:210,settle:0};}
function clearDelay(event,index,order){const lineHits=(event.fired||[]).filter(i=>event.board?.[i]?.special==='row'&&Math.floor(i/8)===Math.floor(index/8)||event.board?.[i]?.special==='col'&&i%8===index%8);if(lineHits.length)return Math.round(durations.lineLead+Math.min(...lineHits.map(i=>(event.board[i].special==='row'?index%8:Math.floor(index/8))/7))*durations.lineTravel);const source=(event.fired||[])[0];if(Number.isInteger(source)){const distance=Math.hypot(index%8-source%8,Math.floor(index/8)-Math.floor(source/8));return Math.round(Math.min(160,distance*20));}return Math.min(60,order*12);}
const api={durations,wave,clearDelay,visibleWaves:12};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitMotion=api;
})(typeof window==='undefined'?globalThis:window);
