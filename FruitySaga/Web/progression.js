(function(root){
'use strict';
const total=2000;
function frontier(save){for(let id=1;id<=total;id++)if(!(Number(save.completed?.[id]?.stars)>=1))return id;return total;}
function canPlay(save,id){return Number.isInteger(id)&&id>=1&&id<=frontier(save);}
function resolve(save,requested){const id=Number(requested);return canPlay(save,id)?id:frontier(save);}
function reconcile(save){if(save.active&&!canPlay(save,save.active.level)){save.parkedRuns??={};save.parkedRuns[save.active.level]=save.active;save.active=null;}save.current=resolve(save,save.current);return save.current;}
const api={total,frontier,canPlay,resolve,reconcile};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitProgression=api;
})(typeof window==='undefined'?globalThis:window);
