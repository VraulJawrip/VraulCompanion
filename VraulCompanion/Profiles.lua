local _, addon = ...
addon.profiles = { vraul = { name='Vraul Jawrip', title='The Lone Wolf', race='Orc', modelArgs={'player',true,false,false,true,false,2}, gear={[1]=159388,[3]=159589,[5]=159583,[6]=159587,[7]=157071,[8]=160042,[9]=159584,[10]=159586,[16]=157511,[19]=162120}, cameraOrientation={-.25631096959114,.96659433841705,0,-.9665943980217,-.25631099939346,0,0,0,.99999994039536}, cameraPosition={.99961274862289,-3.769718170166,1.0199999809265}, animations={idle=0, idleVariants=3, combatSheathed=25, combatDrawn=26, sleep=99, cry=77, sit=97, stand=98, talk=60, ambient={67,70,82,83,113,69}, levelup={68,82,74}}, dialogue={
 idle={"Vraul miss the green hills of Nagrand.","You got any meat in them bags?","Vraul wonder what Ookthron doin' right now.","Where we goin' next, pal?","Frostwolf never forget his pals.","Vraul likes adventurin' with you."},
 combat={"Ooh! We gonna smash things?!","Get 'em, pal!","Vraul got your back!"},
 levelup={"HAH! Pal gettin' stronger!","Look at you, pal!","Vraul proud of you!"},
 death={"Pal...? Pal, get up...","No... Vraul not leave pal."},
 resurrect={"PAL! You came back!","Vraul missed you, pal!"},
 afk={"Vraul gonna rest his feet too.","Vraul wait right here."},
 returnAFK={"There ya are!","Where we goin' now, pal?"}} } }

local function clone(t) local r={} for k,v in pairs(t) do r[k]=type(v)=='table' and clone(v) or v end return r end
local o=clone(addon.profiles.vraul); addon.profiles.ookthron=o
o.name='Ookthron Goresnarl'; o.title='The Captain'; o.gear[19]=nil
o.animations.ambient={82,74,113}; o.animations.levelup={113}; o.animations.cry=75; o.animations.sleep=97
o.dialogue={idle={"Reminds me of the old warband.","Vraul better not be getting into trouble.","You ought to be doing more damage."},combat={"Show me what you've got.","Let's see if you can keep up."},levelup={"Good. Now put it to use."},death={"For the love of the ancestors..."},resurrect={"Done taking your nap?"},afk={"I'll keep watch."},returnAFK={"Back to work."}}
