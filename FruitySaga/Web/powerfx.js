(function(root){
'use strict';
const T=root.FruitMotion.durations;
const board=()=>document.querySelector('#board');
const art=key=>root.FruitEmbeddedAssets?.['power_'+key]||'assets/power-'+key+'-3d.png';
const reduced=()=>root.matchMedia('(prefers-reduced-motion: reduce)').matches;
function overlay(){const b=board(),layer=document.createElement('div');layer.className='power-fx';layer.setAttribute('aria-hidden','true');b.parentElement.append(layer);return layer;}
function point(index,layer){const cell=board().children[index],r=cell?.getBoundingClientRect(),base=layer.getBoundingClientRect();return r?{x:r.left+r.width/2-base.left,y:r.top+r.height/2-base.top}:{x:base.width/2,y:base.height/2};}
function image(layer,key,size=76){const node=document.createElement('img');node.src=art(key);node.className='fx-tool';node.width=size;node.height=size;layer.append(node);return node;}
async function move(node,frames,duration=460,delay=0,easing='cubic-bezier(.22,.65,.28,1)'){const animation=node.animate(frames,{duration:reduced()?65:duration,delay:reduced()?0:delay,easing,fill:'forwards'});try{await animation.finished;}catch{}finally{try{animation.commitStyles?.();}catch{}animation.cancel?.();}}
function ring(layer,p,scale=2.2,duration=T.ring){const node=document.createElement('i');node.className='fx-impact-ring';node.style.left=p.x+'px';node.style.top=p.y+'px';layer.append(node);return move(node,[{transform:'translate(-50%,-50%) scale(.25)',opacity:1},{transform:'translate(-50%,-50%) scale('+scale+')',opacity:0}],duration);}
function targets(events){return events.find(e=>e.kind==='clear')?.cells||[];}
async function power(kind,a,b,events,gravity){
 const layer=overlay(),size=layer.getBoundingClientRect(),p=point(a??targets(events)[0],layer);layer.dataset.power=kind;
 try{
  if(kind==='seed'){
   const hammer=image(layer,'seed',94);hammer.style.transformOrigin='20% 85%';
   await move(hammer,[{transform:`translate(${p.x-78}px,${p.y-108}px) rotate(-40deg)`,opacity:0},{transform:`translate(${p.x-70}px,${p.y-95}px) rotate(-45deg)`,opacity:1,offset:.36},{transform:`translate(${p.x-60}px,${p.y-29}px) rotate(0deg)`,opacity:1,offset:.72},{transform:`translate(${p.x-58}px,${p.y-48}px) rotate(-12deg)`,opacity:1}],T.hammer);
   await Promise.all([ring(layer,p),move(hammer,[{opacity:1},{opacity:0,transform:`translate(${p.x-48}px,${p.y-100}px) rotate(-22deg)`}],T.hammerLift)]);
  }else if(kind==='glide'){
   const q=point(b,layer),jobs=[];
   for(const [from,to,index] of [[p,q,a],[q,p,b]]){const original=board().children[index]?.querySelector('.fruit-art');if(!original)continue;const clone=original.cloneNode(true);clone.classList.add('fx-fruit');layer.append(clone);const r=original.getBoundingClientRect();clone.style.width=r.width+'px';clone.style.height=r.height+'px';original.style.opacity='.18';jobs.push(move(clone,[{transform:`translate(${from.x-r.width/2}px,${from.y-r.height/2}px) scale(1)`},{transform:`translate(${(from.x+to.x-r.width)/2}px,${(from.y+to.y-r.height)/2-18}px) scale(1.16)`,offset:.5},{transform:`translate(${to.x-r.width/2}px,${to.y-r.height/2}px) scale(1)`}],T.glide).finally(()=>original.style.removeProperty('opacity')));}
   const leaf=image(layer,'glide',42);leaf.style.left=((p.x+q.x)/2-21)+'px';leaf.style.top=((p.y+q.y)/2-21)+'px';jobs.push(move(leaf,[{opacity:0,transform:'rotate(-25deg) scale(.4)'},{opacity:.85,transform:'rotate(50deg) scale(1)',offset:.45},{opacity:0,transform:'rotate(110deg) scale(.5)'}],T.glide));await Promise.all(jobs);
  }else if(kind==='firefly'){
   const cells=targets(events),points=[cells[0],cells[Math.floor(cells.length/2)],cells.at(-1)].filter(Number.isInteger).map(i=>point(i,layer));const fly=image(layer,'firefly',86);
   const frames=[{transform:`translate(${size.width/2-43}px,${size.height-20}px) scale(.45)`,opacity:0},...points.map((q,i)=>({transform:`translate(${q.x-43}px,${q.y-43}px) rotate(${i%2?-12:12}deg) scale(1)`,opacity:1,offset:.2+i*.28})),{opacity:0,transform:`translate(${p.x-43}px,${p.y-60}px) scale(.55)`}];await move(fly,frames,T.firefly);await Promise.all(points.map(q=>ring(layer,q)));
  }else if(kind==='vine'){
   const vertical=gravity===1||gravity===3,wheel=image(layer,'vine',75),jobs=[];
   for(const d of[-1,0,1]){const trail=document.createElement('i');trail.className='fx-vine-trail';if(vertical){trail.style.cssText=`left:${p.x+d*size.width/8}px;top:0;width:3px;height:100%`;}else{trail.style.cssText=`left:0;top:${p.y+d*size.height/8}px;width:100%;height:3px`;}layer.append(trail);jobs.push(move(trail,[{opacity:0},{opacity:.85,offset:.5},{opacity:0}],T.vine));}
   const start=vertical?{x:p.x-37,y:-70}:{x:-70,y:p.y-37},end=vertical?{x:p.x-37,y:size.height+25}:{x:size.width+25,y:p.y-37};jobs.push(move(wheel,[{transform:`translate(${start.x}px,${start.y}px) rotate(0deg)`,opacity:0},{opacity:1,offset:.12},{transform:`translate(${end.x}px,${end.y}px) rotate(650deg)`,opacity:0}],T.vine));await Promise.all(jobs);
  }
 }finally{layer.remove();}
}
function beam(layer,from,to,duration=T.beam,delay=0){const el=document.createElement('i'),dx=to.x-from.x,dy=to.y-from.y;el.className='fx-beam';el.style.cssText=`left:${from.x}px;top:${from.y-4}px;width:${Math.hypot(dx,dy)}px;transform:rotate(${Math.atan2(dy,dx)}rad)`;layer.append(el);return move(el,[{opacity:0,scale:'.02 1'},{opacity:1,scale:'1 1',offset:.3},{opacity:.95,scale:'1 1',offset:.72},{opacity:0,scale:'1 .2'}],duration,delay);}
function shards(layer,p,kind,count=5){return Array.from({length:count},(_,j)=>{const el=document.createElement('i');el.className=kind==='spark'?'fx-spark':'fx-chip '+kind;el.style.left=p.x+'px';el.style.top=p.y+'px';layer.append(el);const angle=(j/count)*Math.PI*2,distance=18+(j%3)*10;return move(el,[{opacity:1,transform:'translate(-50%,-50%) scale(.6)'},{opacity:0,transform:`translate(${Math.cos(angle)*distance}px,${Math.sin(angle)*distance+18}px) rotate(${j*67}deg) scale(.3)`}],kind==='spark'?150:190,j*10);});}
function lineBeam(layer,from,to){const el=document.createElement('i'),dx=to.x-from.x,dy=to.y-from.y;el.className='fx-beam fx-line-sweep';el.style.cssText=`left:${from.x}px;top:${from.y-4}px;width:${Math.hypot(dx,dy)}px;transform:rotate(${Math.atan2(dy,dx)}rad)`;layer.append(el);return move(el,[{opacity:0,scale:'0 1'},{opacity:1,scale:'0 1',offset:.12},{opacity:1,scale:'1 1',offset:.78},{opacity:0,scale:'1 .4'}],T.line,0,'linear');}
function lines(layer,index,kind){const p=point(index,layer),r=layer.getBoundingClientRect(),jobs=[];if(kind==='row'||kind==='cross')jobs.push(lineBeam(layer,{x:0,y:p.y},{x:r.width,y:p.y}));if(kind==='col'||kind==='cross')jobs.push(lineBeam(layer,{x:p.x,y:0},{x:p.x,y:r.height}));return jobs;}

async function special(event){
 const layer=overlay(),cells=(event.targets||[]).filter(i=>board().children[i]);try{const pearl=event.combo?.sa==='bomb'?event.combo.b:event.combo?.sb==='bomb'?event.combo.a:event.board.findIndex(c=>c?.special==='bomb'),jobs=[];
 if(pearl>=0){const p=point(pearl,layer),fruit=board().children[pearl]?.querySelector('.fruit-art');if(fruit)await move(fruit,[{transform:'scale(1)'},{transform:'scale(1.18)',offset:.55},{transform:'scale(1)'}],T.charge);jobs.push(ring(layer,p,3));cells.filter(i=>i!==pearl).slice(0,16).forEach((i,n)=>jobs.push(beam(layer,p,point(i,layer),T.beam,n*22)));}
 else if(/Cross|Three-way/.test(event.label)){const center=event.combo?.b??cells[0];if(/Three/.test(event.label)){for(const d of[-1,0,1]){if(Math.floor(center/8)+d>=0&&Math.floor(center/8)+d<8)jobs.push(...lines(layer,center+d*8,'row',T.beam));if(center%8+d>=0&&center%8+d<8)jobs.push(...lines(layer,center+d,'col',T.beam));}}else jobs.push(...lines(layer,center,'cross',T.beam));}
 else{const center=event.combo?.b??cells[Math.floor(cells.length/2)];if(Number.isInteger(center))jobs.push(ring(layer,point(center,layer)));for(const i of cells.slice(0,8))jobs.push(...shards(layer,point(i,layer),'spark',2));}
 await Promise.all(jobs);
 }finally{layer.remove();}
}
async function clear(event){
 if(reduced())return;const layer=overlay(),jobs=[];
 try{let effects=0;for(const i of event.fired||event.cells){const special=event.board[i]?.special;if(!special||++effects>6)continue;if(special==='row'||special==='col')jobs.push(...lines(layer,i,special,T.beam));else if(special==='burst'||special==='ripe')jobs.push(ring(layer,point(i,layer),3.5));else if(special==='bomb'){const p=point(i,layer);for(const target of event.cells.filter(n=>n!==i).slice(0,12))jobs.push(beam(layer,p,point(target,layer),T.beam));}}
 for(const i of(event.hitCrates||[]).slice(0,4))jobs.push(...shards(layer,point(i,layer),'wood',4));
 for(const i of(event.iceHit||[]).slice(0,5))jobs.push(...shards(layer,point(i,layer),'ice',4));
 if((event.chain||1)<=3)for(const i of event.cells.slice(0,5))jobs.push(...shards(layer,point(i,layer),'spark',2));
 await Promise.all(jobs);
 }finally{layer.remove();}
}
async function created(event){const cells=[...(event.created||[]).map(c=>c.to??c.index),...(event.ripened||[]).map(i=>event.motions?.find(m=>m.from===i)?.to??i)];if(!cells.length||reduced())return;const layer=overlay();try{await Promise.all(cells.slice(0,4).map(i=>ring(layer,point(i,layer),2.2,T.created)));}finally{layer.remove();}}
async function shuffle(){const jobs=[];for(const cell of board().children){if(cell.classList.contains('void'))continue;jobs.push(move(cell,[{opacity:1,transform:'scale(1)'},{opacity:.35,transform:'scale(.7) rotate(-8deg)',offset:.35},{opacity:1,transform:'scale(1) rotate(0deg)'}],T.shuffle).finally(()=>{for(const property of['transform','opacity','scale'])cell.style.removeProperty(property);}));}await Promise.all(jobs);}
root.FruitFX={power,special,clear,created,shuffle};
})(window);
