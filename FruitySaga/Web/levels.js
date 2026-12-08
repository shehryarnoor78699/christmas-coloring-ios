/* Sugar Rush: Fruit Odyssey. Campaign data is expanded to 2,000 fixed stages. */
(function(root){
'use strict';
const FRUITS=[
 ['apple','Apple','#ec5163'],['strawberry','Strawberry','#ee527d'],['orange','Orange','#ff9c32'],['grape','Grape','#9c70d9'],['lemon','Lemon','#f2cc45'],['pear','Pear','#9ac963'],
 ['banana','Banana','#f8d34c'],['pineapple','Pineapple','#e7ae34'],['watermelon','Watermelon','#ec687c'],['kiwi','Kiwi','#92bf59'],['peach','Peach','#f5aa89'],['cherry','Cherry','#d95170'],
 ['blueberry','Blueberry','#7286d0'],['raspberry','Raspberry','#d95c83'],['plum','Plum','#8967b0'],['mango','Mango','#f4af48'],['coconut','Coconut','#a87851'],['lime','Lime','#86bc50'],
 ['dragonfruit','Dragonfruit','#ed77a4'],['avocado','Avocado','#9ab95c'],['fig','Fig','#b481bc'],['starfruit','Starfruit','#e9c849'],['persimmon','Persimmon','#ee8d45'],['lychee','Lychee','#e99cac']
].map(([id,name,color])=>({id,name,color}));
const WORLDS=[
 {name:'Strawberry Fields',subtitle:'A fresh-picked beginning',color:'#c8527e',light:'#fff1f4',sky:'#ffe5e8',ground:'#e3edc3',fruits:[0,1,2,4,5,11,10,3],icon:'strawberry',land:'meadow'},
 {name:'Citrus Coast',subtitle:'Sunshine in every slice',color:'#d99025',light:'#fff6e7',sky:'#ffedca',ground:'#bce6dd',fruits:[2,4,17,15,6,0,5,7],icon:'orange',land:'coast'},
 {name:'Berrywood',subtitle:'Follow the forest glow',color:'#8561ad',light:'#f6efff',sky:'#eadffc',ground:'#cbdfcc',fruits:[3,12,13,14,1,11,20,0],icon:'grape',land:'forest'},
 {name:'Tropical Tides',subtitle:'Find your island rhythm',color:'#3b9d94',light:'#e9fbf7',sky:'#d0f4ef',ground:'#f4e6b5',fruits:[7,6,16,15,8,9,17,18],icon:'pineapple',land:'island'},
 {name:'Peach Blossom',subtitle:'A softer kind of adventure',color:'#d17e72',light:'#fff1eb',sky:'#ffe2da',ground:'#e6e9c6',fruits:[10,11,5,23,20,0,22,1],icon:'peach',land:'blossom'},
 {name:'Melon Mirage',subtitle:'An oasis of possibilities',color:'#729b4e',light:'#f3f9e8',sky:'#e5efcc',ground:'#f2dbb4',fruits:[8,9,17,19,5,4,7,2],icon:'watermelon',land:'desert'},
 {name:'Dragonfruit Dusk',subtitle:'Where the unexpected grows',color:'#bc5b9a',light:'#fff0fb',sky:'#f3d7ef',ground:'#d1c9ed',fruits:[18,23,20,21,14,13,15,3],icon:'dragonfruit',land:'dusk'},
 {name:'Golden Orchard',subtitle:'Bring home a golden harvest',color:'#b98933',light:'#fff7e6',sky:'#fae9ba',ground:'#d7e4b5',fruits:[22,15,5,0,21,6,2,10],icon:'persimmon',land:'orchard'},
 {name:'Moonlit Grove',subtitle:'A little midnight magic',color:'#7775b7',light:'#f0f0fc',sky:'#dcdff3',ground:'#c1d8dd',fruits:[12,14,16,20,23,3,19,9],icon:'blueberry',land:'moon'},
 {name:'Rainbow Summit',subtitle:'One delicious grand finale',color:'#a06fc2',light:'#fcf1ff',sky:'#ebdffa',ground:'#dbeed7',fruits:[21,18,11,8,7,17,13,22],icon:'starfruit',land:'summit'}
];
const expeditions=['','Dewlight Trail','Wildflower Vale','Sunset Harvest','Crystal Gardens','Emerald Canopy','Golden Season','Starlight Paths','Secret Sanctuaries','Crown of the Orchard','Amber Rivers','Firefly Meadows','Coral Harvest','Velvet Rainforest','Silver Dew','Sunstone Valleys','Moonflower Trails','Jade Terraces','Aurora Orchards','Evergreen Finale'];
for(let journey=1;journey<20;journey++)for(let theme=0;theme<10;theme++){const base=WORLDS[theme];WORLDS.push({...base,name:base.name+' · '+expeditions[journey],subtitle:expeditions[journey]+' · a new path through the orchard',themeIndex:theme,journey});}
function rng(seed){return()=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)/4294967296);}
const shapes=[
 ['11111111','11111111','11111111','11111111','11111111','11111111','11111111','11111111'],
 ['00111100','01111110','11111111','11111111','11111111','11111111','01111110','00111100'],
 ['11100111','11111111','11111111','01111110','01111110','11111111','11111111','11100111'],
 ['11111111','11111111','11111111','00011000','00011000','11111111','11111111','11111111'],
 ['00111100','00111100','11111111','11111111','11111111','11111111','00111100','00111100'],
 ['11111111','11111111','11000011','11111111','11111111','11000011','11111111','11111111'],
 ['11111100','11111100','11111111','11111111','11111111','11111111','00111111','00111111'],
 ['01100110','11111111','11111111','11111111','11111111','11111111','11111111','01100110'],
 ['11111111','11111111','00111100','00111100','00111100','00111100','11111111','11111111'],
 ['01111110','11111111','11111111','11100111','11100111','11111111','11111111','01111110']
];
const modes=['Harvest','Frost melt','Juice rush','Crate escape','Fruit basket','Frozen harvest','Orchard rescue','Golden harvest','Garden cleanup','World finale'];
const stageNames=['First Pick','Petal Path','Juicy Junction','Woodland Crates','Basket Party','Frosty Fork','Hidden Harvest','Golden Turn','Garden Maze','Grand Picnic'];
const LEVELS=[],seen=new Set(),seenMixes=new Set();
for(let w=0;w<200;w++)for(let s=0;s<10;s++){
 const id=w*10+s+1,random=rng(424242+id*7919),base=shapes[s].join('').split('').map(Number);
 // Extra holes are fixed campaign geometry, not regenerated on replay.
 if(id>1){const boundary=base.map((a,i)=>a&&(i<8||i>=56||i%8===0||i%8===7)?i:-1).filter(i=>i>=0);let attempts=0;do{const n=boundary[Math.floor(random()*boundary.length)];base[n]=0;attempts++;}while((seen.has(base.join(''))||attempts<1+w%3)&&attempts<30);}
 while(seen.has(base.join(''))){const i=Math.floor(random()*64);if(base[i]&&base.reduce((a,b)=>a+b,0)>36)base[i]=0;}
 seen.add(base.join(''));
 const active=base.map((x,i)=>x?i:-1).filter(i=>i>=0),order=[...active].sort((a,b)=>((a*37+id*17)%67)-((b*37+id*17)%67));
 const fruitCount=id<5?5:6,fruits=Array.from({length:fruitCount},(_,j)=>WORLDS[w].fruits[(j+s)%8]);
 if(s>=8){let guest=(w*7+s*3)%FRUITS.length;while(WORLDS[w].fruits.includes(guest)||fruits.includes(guest))guest=(guest+1)%FRUITS.length;fruits[fruitCount-1]=guest;}
 if(id>100){let tries=0;do{const pool=[...WORLDS[w].fruits,...Array.from({length:24},(_,i)=>i)];const chosen=[];while(chosen.length<fruitCount){const fruit=pool[Math.floor(random()*pool.length)];if(!chosen.includes(fruit))chosen.push(fruit);}fruits.splice(0,fruits.length,...chosen);if(++tries>10000)throw Error('Fruit mix exhausted');}while(seenMixes.has([...fruits].sort((a,b)=>a-b).join(',')));}
 seenMixes.add([...fruits].sort((a,b)=>a-b).join(','));
 const pressure=id<=100?w:Math.min(9,4+Math.floor(w/10)*.6+(w%10)*.25);
 const crateMode=[3,6,8,9].includes(s),iceMode=[1,5,8,9].includes(s),crateCount=crateMode?Math.min(4+Math.floor(pressure/2)+(s===9?2:0),9):0;
 const crates=Array(64).fill(0),ice=Array(64).fill(0);
 for(const i of order){if(crates.filter(Boolean).length>=crateCount)break;if(![i-1,i+1,i-8,i+8].some(j=>crates[j]))crates[i]=id>60&&i%3===0?2:1;}
 const iceCells=order.filter(i=>!crates[i]&&i>=8&&i<56&&i%8>0&&i%8<7).slice(0,iceMode?Math.min(10+Math.floor(pressure)+(s===9?4:0),24):0);iceCells.forEach((i,k)=>ice[i]=pressure>=4&&k%4===0?2:1);
 const goals=[];const quantity=7+Math.floor(pressure/2);
 if([0,4,5,6,7,9].includes(s)){const slots=s===4?[0,2,4]:s===9?[1,3]:s===7?[2]:[s%fruitCount,(s+2)%fruitCount];for(const slot of slots)goals.push({kind:'fruit',fruit:fruits[slot],target:quantity+(s===7?5:0),label:FRUITS[fruits[slot]].name});}
 if(iceCells.length)goals.push({kind:'ice',target:ice.reduce((a,b)=>a+b,0),label:'Frost layers'});
 if(crateCount)goals.push({kind:'crate',target:crates.reduce((a,b)=>a+b,0),label:'Crate layers'});
 if(s===2||s===7)goals.push({kind:'score',target:1200+Math.floor(pressure)*160+(s===7?300:0),label:'Juice points'});
 LEVELS.push({id,world:w,name:id<=100?stageNames[s]:stageNames[s]+' · '+(Math.floor(w/10)+1),mode:modes[s],seed:90521+id*104729,mask:base,crates,ice,fruits,goals,moves:24+(id>100?8:0)+(s===9?8:0)+(iceMode?4:0)+(crateMode?4:0)+(w>=5?3:0),gravity:(w+s)%4,shiftEvery:5+(s%3),difficulty:s===9?'Finale':s===8||s===6?'Tricky':s===0||s===2?'Chill':'Fresh',intro:s===0?'Collect the fruit shown in your basket. Every match brings you closer.':s===1?'Match fruit on frosted tiles to melt the ice beneath them.':s===2?'Chase cascades and collect enough juice points.':s===3?'Match next to wooden crates to break them open.':s===4?'Three fruits. One basket. Plan your picks.':s===5?'Gather your harvest while melting the frozen garden.':s===6?'Crack the crates and collect the fruit hiding in the orchard.':s===7?'A golden score and a special fruit order await.':s===8?'Clear every frost layer and crate in this garden maze.':'A final mixed challenge before your next world opens.'});
}
// Six narrow frost puzzles receive room for the extra setup they require.
for(const id of [29,56,59,66,76,86,89])LEVELS[id-1].moves+=8;
// Tested opening seeds keep each default puzzle within its intended move budget.
for(const [id,offset] of [[6,1],[29,1],[34,1],[36,2],[74,1],[76,1],[82,1],[84,1],[90,1],[99,1]])LEVELS[id-1].seed+=offset*9973;
const data={FRUITS,WORLDS,LEVELS,rng,TOTAL_LEVELS:LEVELS.length};if(typeof module!=='undefined'&&module.exports)module.exports=data;else root.FruitCampaign=data;
})(typeof window==='undefined'?globalThis:window);


