(function(root){
'use strict';
const embedded=root.FruitEmbeddedAssets||{};
// Short local blob URLs avoid duplicating megabyte data URLs in every board cell
// and stay below browser limits for CSS custom-property values.
function asset(key,path){if(!embedded[key])return path;const raw=atob(embedded[key].split(',')[1]),bytes=new Uint8Array(raw.length);for(let i=0;i<raw.length;i++)bytes[i]=raw.charCodeAt(i);return URL.createObjectURL(new Blob([bytes],{type:embedded[key].slice(5,embedded[key].indexOf(';'))||'image/png'}));}
const FRUIT_ATLAS=asset('fruit','assets/fruit-atlas-3d.png');
document.documentElement.style.setProperty('--fruit-atlas','url("'+FRUIT_ATLAS+'")');
const PEACH=asset('peach','assets/peach-fruit-v2.png');
document.documentElement.style.setProperty('--peach-art','url("'+PEACH+'")');
const PRISM=asset('prism','assets/prism-pearl.png');
document.documentElement.style.setProperty('--prism-art','url("'+PRISM+'")');
const WORLD_ATLAS=asset('world','assets/world-atlas-3d.png');
const ADVENTURE_ATLAS=asset('adventure','assets/adventure-atlas-3d.png');
const BUILD_ATLAS=asset('builds','assets/garden-builds-v4.png');
document.documentElement.style.setProperty('--play-valley','url("'+asset('play','assets/play-valley-v4.png')+'")');
const TREES_ATLAS=asset('trees','assets/orchard-trees-v4.png');
document.documentElement.style.setProperty('--orchard-world','url("'+asset('orchard','assets/orchard-world-v4.png')+'")');
const WEATHER_ATLAS=asset('weather','assets/weather-atlas-3d.png');
document.documentElement.style.setProperty('--menu-art','url("'+asset('menu','assets/orchard-menu-3d.png')+'")');
document.documentElement.style.setProperty('--adventure-atlas','url("'+ADVENTURE_ATLAS+'")');
function sprite(){return '';}
function svg(id,cls=''){
 if(id<0)return `<span class="fruit-art fruit-art-3d prism-art ${cls}" aria-hidden="true"></span>`;
 const index=Math.max(0,Math.min(23,id)),col=index%5,row=Math.floor(index/5);
 if(index===10)return `<span class="fruit-art fruit-art-3d peach-art ${cls}" aria-hidden="true"></span>`;
 return `<span class="fruit-art fruit-art-3d fruit-sprite ${cls}" style="background-position:${col*25}% ${row*25}%" aria-hidden="true"></span>`;
}
function scene(world){
 const index=((Math.floor(world)%10)+10)%10,col=index%2,row=Math.floor(index/2),cellW=1983/2,cellH=793/5,inset=2;
 return `<svg class="scene-art-3d" viewBox="${col*cellW+inset} ${row*cellH+inset} ${cellW-inset*2} ${cellH-inset*2}" preserveAspectRatio="xMidYMid slice" aria-hidden="true" focusable="false"><image href="${WORLD_ATLAS}" width="1983" height="793"/></svg>`;
}
function object(index,cls=''){const i=Math.max(0,Math.min(19,index)),col=i%5,row=Math.floor(i/5),trim=i>=13&&i<=15?2:0;return `<svg viewBox="${col*64} ${row*64+trim} 64 ${64-trim}" class="object-art ${cls}" aria-hidden="true" focusable="false"><image href="${ADVENTURE_ATLAS}" width="320" height="256" preserveAspectRatio="none"/></svg>`;}
function effect(index,cls=''){const i=Math.max(0,Math.min(7,index)),col=i%4,row=Math.floor(i/4);return `<svg viewBox="${col*64} ${row*64} 64 64" class="object-art effect-art ${cls}" aria-hidden="true" focusable="false"><image href="${WEATHER_ATLAS}" width="256" height="128" preserveAspectRatio="none"/></svg>`;}
function tree(species,rank){const row=Math.max(0,Math.min(2,species)),col=Math.max(0,Math.min(3,rank)),starts=[0,411,718],heights=[410,306,368],id='tree-clip-'+row+'-'+col,x=col*362,y=starts[row];return '<svg class="tree-art" viewBox="'+x+' '+y+' 362 '+heights[row]+'" preserveAspectRatio="xMidYMax meet" aria-hidden="true" focusable="false"><defs><clipPath id="'+id+'"><rect x="'+x+'" y="'+y+'" width="362" height="'+heights[row]+'"/></clipPath></defs><image clip-path="url(#'+id+')" href="'+TREES_ATLAS+'" width="1448" height="1086"/></svg>';}
function building(index){return '<svg class="building-art" viewBox="'+(index*543)+' 0 543 724" preserveAspectRatio="xMidYMax meet" aria-hidden="true"><defs><clipPath id="build-clip-'+index+'"><rect x="'+(index*543)+'" y="0" width="543" height="724"/></clipPath></defs><image clip-path="url(#build-clip-'+index+')" href="'+BUILD_ATLAS+'" width="2172" height="724"/></svg>';}
const HOME_FOREGROUND=asset('homeforeground','assets/home-fruit-cluster.png');
document.documentElement.style.setProperty('--home-backdrop','url("'+asset('homebackdrop','assets/home-orchard-3d.jpg')+'")');
document.documentElement.style.setProperty('--trail-art','url("'+asset('road','assets/orchard-trail-3d.jpg')+'")');
const CRATE=asset('crate','assets/wood-crate-3d.png');
function crate(){return '<img class="crate-art-3d" src="'+CRATE+'" alt="" draggable="false">';}
function wordmark(){return asset('wordmark','assets/fruity-saga-wordmark-v3.png');}
function homeHero(){return '<img src="'+HOME_FOREGROUND+'" alt="" decoding="sync" fetchpriority="high">';}
const APP_ICON=asset('icon','assets/fruity-saga-icon-v2.png');
function icon(){return '<img class="fruity-app-icon" src="'+APP_ICON+'" alt="" decoding="sync" fetchpriority="high">';}
root.FruitArt={sprite,svg,scene,object,effect,tree,building,icon,homeHero,crate,wordmark};
})(window);
