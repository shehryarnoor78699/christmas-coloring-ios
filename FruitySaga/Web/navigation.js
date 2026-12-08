(function(root){
'use strict';
function shouldResume(save,level,hasLevel){
 if(!hasLevel||!save.profile)return false;
 // A completed link is a result/history link, never an implicit replay.
 return !(save.completed?.[level]?.stars>=1);
}
function current(save,game,frontier){return game.status==='won'?frontier(save):game.level;}
const api={shouldResume,current};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitNavigation=api;
})(typeof window==='undefined'?globalThis:window);
