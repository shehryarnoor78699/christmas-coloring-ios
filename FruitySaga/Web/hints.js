(function(root){
'use strict';
function valid(level){return Number.isInteger(level)&&level>=1&&level<=2000;}
function free(save,level){return valid(level);}
function claimFree(save,level){if(!free(save,level))return false;if(!save.hintHistory||typeof save.hintHistory!=='object'||Array.isArray(save.hintHistory))save.hintHistory={};save.hintHistory[level]=true;return true;}
const api={free,claimFree};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitHints=api;
})(typeof window==='undefined'?globalThis:window);
