(function(root){
'use strict';
const escape=value=>String(value).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const home='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="m3 11 9-8 9 8v10h-6v-7H9v7H3z"/></svg>';
function html(m){
 const stars=Array.from({length:5},(_,i)=>'<span class="result-star '+(i<m.stars?'earned':'empty')+'" style="--order:'+i+'" aria-hidden="true">★</span>').join('');
 const extras=[];if(m.reward?.bonus)extras.push('Bonus mission +'+m.reward.bonus.coins+' coins');const chests=m.reward?.chests||[],medals=m.reward?.mastery||[];
 if(chests.length>2)extras.push(chests.length+' harvest chests · +'+chests.reduce((n,c)=>n+c.coins,0)+' coins + fruit powers');else for(const c of chests)extras.push('Chest '+c.end+' · +'+c.coins+' coins + '+c.charges+' '+c.powerName);
 if(medals.length>1)extras.push(medals.length+' mastery medals · +'+medals.length*50+' coins + Firefly powers');else for(const b of medals)extras.push('Chapter '+b.chapter+' mastery medal · +50 coins + Firefly Flight');
 const reward=extras.length?'<div class="result-extras">'+extras.map(x=>'<span>✦ '+escape(x)+'</span>').join('')+'</div>':'';
 const title=m.won?(m.stars===5?'Divine!':m.stars===4?'Wonderful!':'Sweet victory!'):'One more try?';
 const coinText=m.won?(m.offer?(m.doubled?m.offer.coins*2:m.offer.coins)+' coins earned':'Level reward collected'):'Unlimited retries · play at your pace';
 const ad=m.canContinue?'<section class="result-ad-offer"><div><strong>Keep this board</strong><span>+5 moves · 3 fresh tries</span></div><button class="result-reward-button" id="result-continue">Continue · included</button><p class="ad-availability">One continue per attempt. No purchase needed.</p></section>':'';
 const trail=m.won&&m.trail&&m.trail.count<100?'<div class="result-milestone"><span>🎁 Chest at level '+m.trail.next+'</span><b>'+m.trail.remaining+' more '+(m.trail.remaining===1?'win':'wins')+'</b><i style="--fill:'+((m.trail.count%5)/5*100)+'%"></i></div>':'';
 return '<div class="result-screen '+(m.won?'result-win':'result-loss')+'"><header class="result-hero"><div class="result-level-tag">LEVEL '+m.level+' '+(m.won?'COMPLETE':'FINISHED')+'</div><h2>'+title+'</h2>'+(m.won?'<div class="stars-awarded" aria-label="'+m.stars+' out of 5 stars">'+stars+'</div>':'<div class="result-fail-fruit">'+m.fruit+'</div>')+'</header><div class="result-body"><p class="result-performance">'+escape(m.won?m.used+' moves used · '+m.moves+' moves left':m.failure==='mistakes'?'Three wrong swaps. A fresh pick awaits.':'No moves left. You can try a fresh board.')+'</p><div class="result-totals"><span><small>LEVEL SCORE</small><b>'+escape(m.score)+'</b></span><span class="result-coin-total"><i class="coin-icon" aria-hidden="true"></i><strong>'+coinText+'</strong></span></div>'+reward+trail+'<button class="primary-button journey-next" id="finish-main"><span class="next-fruit">'+m.nextFruit+'</span><strong>'+escape(m.mainLabel)+'</strong><span class="next-arrow" aria-hidden="true">›</span></button><div class="result-destinations"><button id="finish-home" class="secondary-button">'+home+' Home</button><button id="finish-map" class="secondary-button">Level map <span aria-hidden="true">↗</span></button></div>'+ad+'</div></div>';
}
const api={html};if(typeof module!=='undefined'&&module.exports)module.exports=api;else root.FruitResults=api;
})(typeof window==='undefined'?globalThis:window);
