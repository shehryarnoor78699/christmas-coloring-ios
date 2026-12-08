(function(root){
'use strict';
const words={nice:'Nice move!',amazing:'Amazing!',wonderful:'Wonderful!',divine:'Divine!',win:'Amazing!',five:'Divine!',four:'Wonderful!'};let last=-10000;
function enabled(){const a=root.GardenSound;return a?.started&&a.prefs.master&&a.prefs.effects&&a.prefs.volume>0&&!a.hidden&&!a.adPaused;}
function stop(){root.GardenSound?.stopVoice();}
function say(key,force=false){if(!words[key]||!enabled())return false;const now=Date.now();if(!force&&now-last<2400)return false;last=now;const clip=key==='five'?'divine':key==='four'?'wonderful':key==='win'?'amazing':key;root.GardenSound.voice(clip).catch(()=>{});return true;}
function combo(chain,cleared){if(chain>=5)return say('divine');if(chain>=3)return say('wonderful');if(chain>=2)return say('amazing');if(cleared>=5)return say('nice');return false;}
function win(stars){if(!enabled())return;root.GardenSound.play('applause');say(stars>=5?'five':stars===4?'four':'win',true);}
root.FruitCheers={say,combo,win,stop};
})(window);
