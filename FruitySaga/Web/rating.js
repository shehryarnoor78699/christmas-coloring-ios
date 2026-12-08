(function(root){
'use strict';
function stars(game){if(game.status!=='won')return 0;const total=Math.max(1,Number(game.config?.moves)||1),left=Math.max(0,Math.min(total,Number(game.moves)||0)),ratio=left/total;let value=ratio>=.6?5:ratio>=.4?4:ratio>=.2?3:ratio>=.08?2:1;if(game.mistakes>0)value=Math.min(value,4);if(game.mistakes>=2||game.continueCount>0)value=Math.min(value,3);return value;}
const api={stars};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitRating=api;
})(typeof window==='undefined'?globalThis:window);
