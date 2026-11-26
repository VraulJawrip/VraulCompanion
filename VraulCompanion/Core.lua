local defaults={x=330,y=100,w=500,h=650,scale=1.25,yaw=4.9741883277893,fov=75,alpha=1,sheathed=true,locked=true,visible=true,behavior=true,natural=true,ambient=false,frequency='normal',combat=true,levelup=true,death=true,afk=true,dialogue=true,spontaneous=true,eventDialogue=true,talkAnimation=true,dialogueFrequency='low',bubbleDuration=5}
local _, addon = ...
local profiles=addon.profiles
local profile=profiles.vraul
local function copyTable(t)
 local r={} for k,v in pairs(t) do r[k]=type(v)=='table' and copyTable(v) or v end return r
end
local function profileKeys()
 local keys={'vraul','ookthron'}; local custom={}
 for k in pairs(profiles) do if k~='vraul' and k~='ookthron' then custom[#custom+1]=k end end
 table.sort(custom); for _,k in ipairs(custom) do keys[#keys+1]=k end; return keys
end
local db,frame,scene,actor,panel,handle,grip,border,ready
local sliders={}
local syncing=false
local restartBehavior, refreshBehavior, events, refreshPersonality
local bubble,bubbleText
local bubbleToken=0
local function clearSpeech() bubbleToken=bubbleToken+1; if bubble then bubble:Hide() end end
local generation=0
local function msg(s) print('|cffd9a44cVraulCompanion:|r '..tostring(s)) end
local function sync() syncing=true; for k,s in pairs(sliders) do s:SetValue(db[k]); if s.refresh then s.refresh() end end; syncing=false end
local function savepos() db.x=frame:GetLeft() or db.x; db.y=frame:GetBottom() or db.y; db.w=frame:GetWidth(); db.h=frame:GetHeight(); sync() end
local function clamp()
 local w,h=UIParent:GetWidth(),UIParent:GetHeight()
 db.w=math.min(db.w,w); db.h=math.min(db.h,h)
 db.x=math.max(0,math.min(db.x,w-db.w)); db.y=math.max(0,math.min(db.y,h-db.h))
 frame:ClearAllPoints(); frame:SetSize(db.w,db.h); frame:SetPoint('BOTTOMLEFT',UIParent,'BOTTOMLEFT',db.x,db.y)
end
local function apply()
 if not ready then return end
 actor:SetScale(db.scale); actor:SetYaw(db.yaw); actor:SetAlpha(db.alpha); actor:SetSheathed(db.sheathed); scene:SetCameraFieldOfView(math.rad(db.fov))
end
local function lock(v)
 db.locked=v; scene:EnableMouse(not v); scene:EnableMouseWheel(not v); handle:SetShown(not v); grip:SetShown(not v); border:SetShown(not v)
 frame:EnableKeyboard(not v); if not v then frame:SetPropagateKeyboardInput(true) end
end
local function visibility() frame:SetShown(db.visible); if restartBehavior then restartBehavior() end end
local function create()
 frame=CreateFrame('Frame','VraulCompanionFrame',UIParent); frame:SetMovable(true); frame:SetResizable(true); frame:SetClampedToScreen(true); frame:SetFrameStrata('MEDIUM')
 if frame.SetResizeBounds then frame:SetResizeBounds(150,200,UIParent:GetWidth(),UIParent:GetHeight()) else frame:SetMinResize(150,200) end
 clamp()
 scene=CreateFrame('ModelScene','VraulCompanionScene',frame); scene:SetAllPoints(); actor=scene:CreateActor()
 border=CreateFrame('Frame',nil,frame,'BackdropTemplate'); border:SetAllPoints(); border:SetBackdrop({edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1}); border:SetBackdropBorderColor(.8,.7,.4,.8); border:EnableMouse(false)
 handle=CreateFrame('Button',nil,frame); handle:SetPoint('TOPLEFT'); handle:SetPoint('TOPRIGHT'); handle:SetHeight(24); handle:SetFrameLevel(scene:GetFrameLevel()+5); handle:SetNormalFontObject('GameFontNormal'); handle:SetText('Drag to move'); handle:RegisterForDrag('LeftButton'); handle:SetScript('OnDragStart',function() frame:StartMoving() end); handle:SetScript('OnDragStop',function() frame:StopMovingOrSizing(); savepos(); clamp() end)
 grip=CreateFrame('Button',nil,frame); grip:SetSize(24,24); grip:SetPoint('BOTTOMRIGHT'); grip:SetFrameLevel(scene:GetFrameLevel()+5); grip:SetNormalTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up'); grip:SetHighlightTexture('Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight'); grip:SetScript('OnMouseDown',function(_,b) if b=='LeftButton' then frame:StartSizing('BOTTOMRIGHT') end end); grip:SetScript('OnMouseUp',function() frame:StopMovingOrSizing(); savepos(); clamp() end)
 scene:SetScript('OnMouseDown',function(self,b) if b=='LeftButton' and not db.locked then local x=GetCursorPosition(); self:SetScript('OnUpdate',function() local nx=GetCursorPosition(); db.yaw=(db.yaw+(nx-x)*.012)%(2*math.pi); x=nx; if ready then actor:SetYaw(db.yaw) end end) elseif b=='RightButton' and panel then panel:Show() end end)
 scene:SetScript('OnMouseUp',function(self) self:SetScript('OnUpdate',nil); sync() end)
 scene:SetScript('OnMouseWheel',function(_,d) db.scale=math.max(.25,math.min(2,db.scale+d*.05)); apply(); sync() end)
 frame:SetScript('OnKeyDown',function(self,k) if k=='ESCAPE' and not db.locked and not InCombatLockdown() then self:SetPropagateKeyboardInput(false); scene:SetScript('OnUpdate',nil); lock(true); sync() else if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end end end)
 bubble=CreateFrame('Frame',nil,frame,'BackdropTemplate'); bubble:SetPoint('BOTTOM',frame,'BOTTOM',0,30); bubble:SetSize(220,65); bubble:SetFrameLevel(scene:GetFrameLevel()+8); bubble:EnableMouse(false)
 bubble:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1}); bubble:SetBackdropColor(.10,.08,.05,.94); bubble:SetBackdropBorderColor(.8,.65,.35,1)
 bubbleText=bubble:CreateFontString(nil,'OVERLAY','GameFontHighlight'); bubbleText:SetPoint('TOPLEFT',10,-9); bubbleText:SetPoint('BOTTOMRIGHT',-10,9); bubbleText:SetJustifyH('CENTER'); bubbleText:SetJustifyV('MIDDLE'); bubble:Hide()
 lock(db.locked); visibility()
end
local modelGeneration=0
local startupPending=true
local function init(retry)
 modelGeneration=modelGeneration+1
 local modelToken=modelGeneration
 retry=retry or 0
 ready=false
 if restartBehavior then restartBehavior() end
 local loaded,loadError=pcall(function() actor:ClearModel(); actor:SetModelByUnit(unpack(profile.modelArgs)) end)
 if not loaded then msg('Model request failed: '..tostring(loadError)..'. Use Workshop > Model > Reset model.'); return end
 local attempts=0
 local function finish()
  if modelToken~=modelGeneration then return end
  attempts=attempts+1
  if (actor.IsLoaded and not actor:IsLoaded()) or (actor.IsGeoReady and not actor:IsGeoReady()) then if attempts<40 then C_Timer.After(.25,finish) elseif retry<2 then C_Timer.After(2,function() if modelToken==modelGeneration then init(retry+1) end end) else msg('Model readiness timed out; try /vc retry') end; return end
  local ok,err=pcall(function()
   actor:Undress()
   local gear={} for slot,id in pairs(profile.gear) do gear[slot]=id end; for slot,id in pairs(db.gearOverrides[db.activeProfile] or {}) do gear[slot]=id end
   for slot,id in pairs(gear) do if id>0 then actor:SetItemTransmogInfo({appearanceID=id,secondaryAppearanceID=slot==16 and -1 or 0,illusionID=0},slot) end end
   scene:SetCameraOrientationByAxisVectors(unpack(profile.cameraOrientation))
   scene:SetCameraPosition(unpack(profile.cameraPosition))
   actor:SetPosition(0,0,0); actor:SetAnimation(profile.animations.idle); actor:Show(); ready=true; apply()
  end)
  if not ok then ready=false; msg(err) else msg('Ready. /vc options for settings.'); if restartBehavior then restartBehavior() end end
 end
 C_Timer.After(.25,finish)
end
local idleVariant=0
local state='idle'
local reactionToken=0
local pendingLevel=false
local function play(id,variant) if ready then actor:SetAnimation(id,variant or 0) end end
local function active() return ready and db.visible and db.behavior end
local function restingState()
 if db.death and UnitIsDeadOrGhost('player') then return 'dead',profile.animations.sleep end
 if db.combat and InCombatLockdown() then return 'combat',db.sheathed and profile.animations.combatSheathed or profile.animations.combatDrawn end
 if db.afk and UnitIsAFK('player') then return 'afk',profile.animations.sit end
 return 'idle',profile.animations.idle
end
local function settle(force)
 if not active() then return end
 local nextState,id=restingState()
 if nextState=='dead' and (state=='mourning' or state=='dead') then return end
 if force or state~=nextState then
  reactionToken=reactionToken+1; state=nextState
  play(id,nextState=='idle' and idleVariant or 0)
 end
end
local function reaction(kind,id,duration)
 if not active() then return end
 local base=restingState()
 if base~='idle' then return end
 if state=='levelup' and kind~='levelup' then return end
 reactionToken=reactionToken+1; local token=reactionToken
 state=kind; play(id)
 C_Timer.After(duration,function() if active() and token==reactionToken then settle(true) end end)
end
local lastLine={}
local lastCombatSpeech=-1000
local function speak(kind,preview)
 if not active() or not db.dialogue then return end
 if not preview and ((kind=='idle' and not db.spontaneous) or (kind~='idle' and not db.eventDialogue)) then return end
 if kind=='idle' and (state~='idle' or restingState()~='idle' or bubble:IsShown()) then return end
 if kind=='combat' then if GetTime()-lastCombatSpeech<90 then return end; lastCombatSpeech=GetTime() end
 local pool=profile.dialogue[kind]; if not pool then return end
 local i=math.random(#pool); if #pool>1 and i==lastLine[kind] then i=i%#pool+1 end; lastLine[kind]=i
 bubbleToken=bubbleToken+1; local token=bubbleToken
 bubbleText:SetText(pool[i]); bubble:SetWidth(math.max(100,math.min(260,frame:GetWidth()-12))); bubble:Show()
 if kind=='idle' and db.talkAnimation then reaction('talk',profile.animations.talk,math.min(db.bubbleDuration,4)) end
 C_Timer.After(db.bubbleDuration,function() if token==bubbleToken then clearSpeech() end end)
end
local function checkAFK()
 if not active() then return end
 local base=restingState()
 if base=='afk' and state~='afk' then settle(true); speak('afk')
 elseif state=='afk' and base=='idle' then reaction('standup',profile.animations.stand,2); speak('returnAFK')
 elseif base=='dead' or base=='combat' then settle(false) end
end
restartBehavior=function()
 clearSpeech(); generation=generation+1; reactionToken=reactionToken+1
 local token=generation
 pendingLevel=false; state='idle'; idleVariant=0
 if not ready then return end
 play(profile.animations.idle,0)
 if not active() then return end
 settle(true)
 local function valid() return token==generation and active() end
 local function idleTick()
  if not valid() then return end
  if state=='idle' and not InCombatLockdown() then idleVariant=(idleVariant+math.random(1,2))%profile.animations.idleVariants; play(profile.animations.idle,idleVariant) end
  C_Timer.After(math.random(15,40),idleTick)
 end
 local function delay() if db.frequency=='low' then return math.random(120,300) elseif db.frequency=='high' then return math.random(15,45) else return math.random(45,120) end end
 local function ambientTick()
  if not valid() then return end
  if state=='idle' and not InCombatLockdown() then local pool=profile.animations.ambient; reaction('ambient',pool[math.random(#pool)],4) end
  C_Timer.After(delay(),ambientTick)
 end
 local function afkTick()
  if not valid() then return end
  checkAFK()
  C_Timer.After(2,afkTick)
 end
 local function speechDelay() if db.dialogueFrequency=='high' then return math.random(30,60) elseif db.dialogueFrequency=='normal' then return math.random(90,180) else return math.random(180,360) end end
 local function speechTick() if not valid() then return end; speak('idle'); C_Timer.After(speechDelay(),speechTick) end
 if db.dialogue and db.spontaneous then C_Timer.After(speechDelay(),speechTick) end
 if db.afk then C_Timer.After(2,afkTick) end
 if db.natural then C_Timer.After(math.random(15,40),idleTick) end
 if db.ambient then C_Timer.After(delay(),ambientTick) end
end
local function awareness(event,unit)
 if not active() then return end
 if event=='PLAYER_REGEN_DISABLED' then
  if db.combat then settle(true); clearSpeech(); speak('combat') end
 elseif event=='PLAYER_REGEN_ENABLED' then
  if state=='combat' then settle(true) end
  if pendingLevel and db.levelup then local pool=profile.animations.levelup; reaction('levelup',pool[math.random(#pool)],5); speak('levelup')

  end
  pendingLevel=false
 elseif event=='PLAYER_DEAD' then
  pendingLevel=false
  if db.death then
   reactionToken=reactionToken+1; local token=reactionToken
   state='mourning'; play(profile.animations.cry); clearSpeech(); speak('death')
   C_Timer.After(4,function()
    if active() and token==reactionToken and db.death and UnitIsDeadOrGhost('player') then state='dead'; play(profile.animations.sleep) end
   end)
  else settle(true) end
 elseif event=='PLAYER_ALIVE' or event=='PLAYER_UNGHOST' or event=='PLAYER_ENTERING_WORLD' then local wasDead=state=='dead' or state=='mourning'; settle(true); if wasDead and state~='dead' and state~='mourning' then clearSpeech(); speak('resurrect') end
 elseif event=='PLAYER_LEVEL_UP' and db.levelup then
  if InCombatLockdown() then pendingLevel=true else local pool=profile.animations.levelup; reaction('levelup',pool[math.random(#pool)],5); speak('levelup') end
 elseif (event=='UNIT_FLAGS' or event=='PLAYER_FLAGS_CHANGED') and (unit=='player' or unit==nil) then
  checkAFK()
 end
end
local function switchProfile(key)
 if not profiles[key] or InCombatLockdown() then msg('Switch companions out of combat.'); return end
 if db.activeProfile==key then return end
 clearSpeech(); db.activeProfile=key; profile=profiles[key]; lastLine={}; lastCombatSpeech=-1000; init()
end
local function options()
 panel=CreateFrame('Frame','VraulCompanionOptions',UIParent,'BackdropTemplate'); panel:SetSize(340,510); panel:SetPoint('CENTER'); panel:SetFrameStrata('DIALOG'); panel:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\DialogFrame\\UI-DialogBox-Border',edgeSize=24,insets={left=6,right=6,top=6,bottom=6}}); panel:EnableMouse(true)
 local title=panel:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); title:SetPoint('TOP',0,-20); title:SetText('VraulCompanion')
 local close=CreateFrame('Button',nil,panel,'UIPanelCloseButton'); close:SetPoint('TOPRIGHT',-5,-5)
 local specs={{'scale','Model scale',.25,2,.05},{'yaw','Rotation (radians)',0,6.283185,.01},{'fov','Field of view',40,100,1},{'alpha','Opacity',.1,1,.05},{'w','Window width',150,1000,10},{'h','Window height',200,1000,10}}
 for i,spec in ipairs(specs) do local k,label,lo,hi,step=unpack(spec); local s=CreateFrame('Slider','VraulCompanionSlider'..i,panel,'OptionsSliderTemplate'); s:SetPoint('TOP',0,-55-(i-1)*49); s:SetWidth(250); s:SetMinMaxValues(lo,hi); s:SetValueStep(step); _G[s:GetName()..'Low']:SetText(tostring(lo)); _G[s:GetName()..'High']:SetText(tostring(hi)); s:SetValue(db[k]); _G[s:GetName()..'Text']:SetText(label..': '..string.format('%.2f',db[k])); sliders[k]=s; s.refresh=function() _G[s:GetName()..'Text']:SetText(label..': '..string.format('%.2f',db[k])) end; s:SetScript('OnValueChanged',function(_,v) if syncing then return end; if math.abs(db[k]-v)<.00001 then return end; db[k]=v; _G[s:GetName()..'Text']:SetText(label..': '..string.format('%.2f',v)); if k=='w' or k=='h' then clamp() else apply() end end) end
 local function button(text,x,y,fn) local b=CreateFrame('Button',nil,panel,'UIPanelButtonTemplate'); b:SetSize(145,25); b:SetPoint('BOTTOMLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn) end
 button('Lock / unlock',20,120,function() lock(not db.locked) end); button('Sheathe / draw',175,120,function() db.sheathed=not db.sheathed; apply() end); button('Reset position',20,85,function() db.x=defaults.x; db.y=defaults.y; clamp() end); button('Show / hide',175,85,function() db.visible=not db.visible; visibility() end); button('Restore defaults',98,50,function() for k,v in pairs(defaults) do db[k]=v end; clamp(); apply(); lock(true); visibility(); sync(); if refreshBehavior then refreshBehavior() end end)
 local behaviorPanel=CreateFrame('Frame',nil,panel); behaviorPanel:SetAllPoints(); behaviorPanel:SetFrameLevel(panel:GetFrameLevel()+10); behaviorPanel:EnableMouse(true)
 local bg=behaviorPanel:CreateTexture(nil,'BACKGROUND'); bg:SetAllPoints(); bg:SetColorTexture(.08,.07,.05,.98)
 local heading=behaviorPanel:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); heading:SetPoint('TOP',0,-20); heading:SetText('VraulCompanion - Behavior')
 local controls={}
 local function check(key,label,y)
  local c=CreateFrame('CheckButton',nil,behaviorPanel,'UICheckButtonTemplate'); c:SetPoint('TOPLEFT',20,y); c.text:SetText(label); controls[key]=c
  c:SetScript('OnClick',function(self) db[key]=not not self:GetChecked(); restartBehavior(); refreshBehavior() end)
 end
 check('behavior','Enable companion behaviors',-48); check('natural','Natural idle variations',-78); check('ambient','Random ambient emotes',-108); check('combat','Combat awareness',-138); check('levelup','Level-up celebrations',-168); check('death','Death awareness',-198); check('afk','AFK resting / return',-228)
 local note=behaviorPanel:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); note:SetPoint('TOPLEFT',25,-291); note:SetWidth(290); note:SetJustifyH('LEFT'); note:SetText('Idle: 15-40 sec. Ambient frequency:')
 local freq={}; for i,v in ipairs({'low','normal','high'}) do local b=CreateFrame('Button',nil,behaviorPanel,'UIPanelButtonTemplate'); b:SetSize(280,26); b:SetPoint('TOP',0,-320-(i-1)*30); b:SetText(({low='Low: 2-5 minutes',normal='Normal: 45-120 seconds',high='High: 15-45 seconds'})[v]); freq[v]=b; b:SetScript('OnClick',function() db.frequency=v; restartBehavior(); refreshBehavior() end) end
 refreshBehavior=function() for k,c in pairs(controls) do c:SetChecked(db[k]); c:SetEnabled(k=='behavior' or db.behavior) end; for v,b in pairs(freq) do b:SetEnabled(db.behavior and db.ambient and db.frequency~=v) end end
 local back=CreateFrame('Button',nil,behaviorPanel,'UIPanelButtonTemplate'); back:SetSize(145,25); back:SetPoint('BOTTOM',0,20); back:SetText('Main Menu'); back:SetScript('OnClick',function() behaviorPanel:Hide() end)
 local bc=CreateFrame('Button',nil,behaviorPanel,'UIPanelCloseButton'); bc:SetPoint('TOPRIGHT',-5,-5); bc:SetScript('OnClick',function() panel:Hide() end)
 local tab=CreateFrame('Button',nil,panel,'UIPanelButtonTemplate'); tab:SetSize(95,22); tab:SetPoint('BOTTOMRIGHT',-15,5); tab:SetText('Behavior'); tab:SetScript('OnClick',function() refreshBehavior(); behaviorPanel:Show() end)
 -- Keep navigation together in a dedicated footer row.
 tab:ClearAllPoints(); tab:SetPoint('BOTTOMLEFT',120,12); tab:SetSize(100,25)
 local personality=CreateFrame('Frame',nil,panel); personality:SetAllPoints(); personality:SetFrameLevel(panel:GetFrameLevel()+12); personality:EnableMouse(true)
 local pbg=personality:CreateTexture(nil,'BACKGROUND'); pbg:SetAllPoints(); pbg:SetColorTexture(.08,.07,.05,.98)
 local ph=personality:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); ph:SetPoint('TOP',0,-20); ph:SetText('VraulCompanion - Personality')
 local pc={}; local pb={}
 for i,spec in ipairs({{'dialogue','Enable dialogue'},{'spontaneous','Spontaneous remarks'},{'eventDialogue','Event dialogue'},{'talkAnimation','Idle talking animation'}}) do
  local key=spec[1]; local c=CreateFrame('CheckButton',nil,personality,'UICheckButtonTemplate'); c:SetPoint('TOPLEFT',20,-48-(i-1)*30); c.text:SetText(spec[2]); pc[key]=c; c:SetScript('OnClick',function(self) db[key]=not not self:GetChecked(); restartBehavior(); refreshPersonality() end)
 end
 local function pbutton(label,x,y,w,fn) local b=CreateFrame('Button',nil,personality,'UIPanelButtonTemplate'); b:SetSize(w,25); b:SetPoint('TOPLEFT',x,y); b:SetText(label); b:SetScript('OnClick',fn); return b end
 local note2=personality:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); note2:SetPoint('TOPLEFT',25,-180); note2:SetText('Spontaneous dialogue frequency:')
 for i,v in ipairs({'low','normal','high'}) do local key=v; pb[key]=pbutton(({low='3-6 minutes',normal='90-180 seconds',high='30-60 seconds'})[key],30,-200-(i-1)*29,280,function() db.dialogueFrequency=key; restartBehavior(); refreshPersonality() end) end
 local duration=personality:CreateFontString(nil,'OVERLAY','GameFontHighlight'); duration:SetPoint('TOP',0,-305)
 pbutton('-',30,-325,50,function() db.bubbleDuration=math.max(3,db.bubbleDuration-1); refreshPersonality() end)
 pbutton('+',260,-325,50,function() db.bubbleDuration=math.min(10,db.bubbleDuration+1); refreshPersonality() end)
 pbutton('Preview dialogue',75,-365,190,function() speak('idle',true) end)
 pbutton('Main Menu',95,-430,150,function() personality:Hide() end)
 local closeP=CreateFrame('Button',nil,personality,'UIPanelCloseButton'); closeP:SetPoint('TOPRIGHT',-5,-5); closeP:SetScript('OnClick',function() panel:Hide() end)
 refreshPersonality=function() for key,c in pairs(pc) do c:SetChecked(db[key]); c:SetEnabled(key=='dialogue' or db.dialogue) end; for key,b in pairs(pb) do b:SetEnabled(db.dialogue and db.spontaneous and db.dialogueFrequency~=key) end; duration:SetText('Bubble duration: '..db.bubbleDuration..' sec') end
 local pt=CreateFrame('Button',nil,panel,'UIPanelButtonTemplate'); pt:SetSize(100,25); pt:SetPoint('BOTTOMRIGHT',-12,12); pt:SetText('Personality'); pt:SetScript('OnClick',function() refreshPersonality(); personality:Show() end)
 local companions=CreateFrame('Frame',nil,panel); companions:SetAllPoints(); companions:SetFrameLevel(panel:GetFrameLevel()+14); companions:EnableMouse(true)
 local cbg=companions:CreateTexture(nil,'BACKGROUND'); cbg:SetAllPoints(); cbg:SetColorTexture(.08,.07,.05,.98)
 local ch=companions:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); ch:SetPoint('TOP',0,-20); ch:SetText('Companions')
 local info=companions:CreateFontString(nil,'OVERLAY','GameFontHighlight'); info:SetPoint('TOP',0,-48); info:SetWidth(290)
 local function refreshCompanions() info:SetText(profile.name..' - '..profile.title..'\nActive companion') end
 local function cbutton(label,x,y,w,fn) local b=CreateFrame('Button',nil,companions,'UIPanelButtonTemplate'); b:SetSize(w,25); b:SetPoint('TOPLEFT',x,y); b:SetText(label); b:SetScript('OnClick',fn); return b end
 local function cycle(delta)
  local keys=profileKeys(); local index=1
  for i,k in ipairs(keys) do if k==db.activeProfile then index=i end end
  switchProfile(keys[(index-1+delta)%#keys+1]); refreshCompanions()
 end
 cbutton('< Previous',20,-100,145,function() cycle(-1) end)
 cbutton('Next >',175,-100,145,function() cycle(1) end)
 local note=companions:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); note:SetPoint('TOP',0,-145); note:SetWidth(290); note:SetText('Experimental equipment editor: enter appearance IDs, not item IDs. 0 hides a slot. Changes are saved per companion.')
 local slots={{1,'Head'},{3,'Shoulder'},{5,'Chest'},{6,'Waist'},{7,'Legs'},{8,'Feet'},{9,'Wrist'},{10,'Hands'},{16,'Weapon'},{19,'Tabard'},{15,'Back'},{4,'Shirt'}}; local selected=1
 local slotText=companions:CreateFontString(nil,'OVERLAY','GameFontHighlight'); slotText:SetPoint('TOP',0,-205)
 local edit=CreateFrame('EditBox',nil,companions,'InputBoxTemplate'); edit:SetSize(140,25); edit:SetPoint('TOP',0,-245); edit:SetAutoFocus(false); edit:SetNumeric(true); edit:SetMaxLetters(9)
 local function refreshGear() local slot=slots[selected][1]; slotText:SetText(slots[selected][2]..' (slot '..slot..')'); local overrides=db.gearOverrides[db.activeProfile] or {}; edit:SetText(tostring(overrides[slot] or profile.gear[slot] or 0)) end
 cbutton('<',20,-195,45,function() selected=(selected-2)%#slots+1; refreshGear() end)
 cbutton('>',275,-195,45,function() selected=selected%#slots+1; refreshGear() end)
 cbutton('Apply appearance',20,-290,145,function() if InCombatLockdown() then msg('Edit out of combat.'); return end; local id=tonumber(edit:GetText()); if not id or id<0 then return end; local slot=slots[selected][1]; local overrides=db.gearOverrides[db.activeProfile] or {}; db.gearOverrides[db.activeProfile]=overrides; overrides[slot]=id; edit:ClearFocus(); init() end)
 cbutton('Reset slot',175,-290,145,function() if InCombatLockdown() then return end; local overrides=db.gearOverrides[db.activeProfile]; if overrides then overrides[slots[selected][1]]=nil end; refreshGear(); init() end)
 companions:SetScript('OnShow',function() refreshCompanions(); refreshGear() end)
 -- Refresh the editor after switching profiles as well.
 companions:HookScript('OnUpdate',function() if companions.lastProfile~=profile then companions.lastProfile=profile; refreshGear() end end)
 local workshop=CreateFrame('Frame',nil,companions); workshop:SetAllPoints(); workshop:SetFrameLevel(companions:GetFrameLevel()+10); workshop:EnableMouse(true)
 local wbg=workshop:CreateTexture(nil,'BACKGROUND'); wbg:SetAllPoints(); wbg:SetColorTexture(.08,.07,.05,1)
 local function label(text,y) local f=workshop:CreateFontString(nil,'OVERLAY','GameFontHighlight'); f:SetPoint('TOP',0,y); f:SetWidth(290); f:SetText(text); return f end
 label('Companion Workshop',-20)
 local status=label('',-55)
 label('Name',-110); label('Title',-175)
 local function field(y) local e=CreateFrame('EditBox',nil,workshop,'InputBoxTemplate'); e:SetSize(260,26); e:SetPoint('TOP',0,y); e:SetAutoFocus(false); e:SetMaxLetters(60); e:SetScript('OnEscapePressed',function(self) self:ClearFocus() end); return e end
 local nameEdit=field(-132); local titleEdit=field(-197)
 local confirmKey
 local function refreshWorkshop()
  confirmKey=nil; status:SetText(profile.name..'\n'..(db.customProfiles[db.activeProfile] and 'Custom profile' or 'Protected built-in template'))
  nameEdit:SetText(profile.name); titleEdit:SetText(profile.title or '')
 end
 local function allowed() if InCombatLockdown() then msg('Manage companions out of combat.'); return false end; return true end
 local function names() local n=nameEdit:GetText():match('^%s*(.-)%s*$'); local t=titleEdit:GetText():match('^%s*(.-)%s*$'); if n=='' then msg('Enter a companion name.'); return end; return n,t end
 local function createCustom(duplicate)
  if not allowed() then return end
  local n,t=names(); if not n then return end
  if duplicate and n==profile.name then n=n:sub(1,53)..' (Copy)' end
  local key; repeat db.nextCustomID=db.nextCustomID+1; key='custom_'..db.nextCustomID until not profiles[key]
  local p=copyTable(profile); p.name=n; p.title=t
  for slot,id in pairs(db.gearOverrides[db.activeProfile] or {}) do p.gear[slot]=id end
  db.customProfiles[key]=p; profiles[key]=p; switchProfile(key); refreshWorkshop(); refreshCompanions(); refreshGear()
 end
 local function wb(text,x,y,fn) local b=CreateFrame('Button',nil,workshop,'UIPanelButtonTemplate'); b:SetSize(145,26); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn); return b end
 wb('Create from template',20,-245,function() createCustom(false) end)
 wb('Duplicate',175,-245,function() createCustom(true) end)
 wb('Save name / title',20,-280,function()
  if not allowed() then return end; if not db.customProfiles[db.activeProfile] then msg('Duplicate a built-in profile first.'); return end
  local n,t=names(); if not n then return end; profile.name=n; profile.title=t; refreshWorkshop(); refreshCompanions()
 end)
 wb('Delete custom',175,-280,function()
  if not allowed() then return end; local key=db.activeProfile
  if not db.customProfiles[key] then msg('Built-in companions cannot be deleted.'); return end
  if confirmKey~=key then confirmKey=key; status:SetText('Click Delete custom again to confirm.'); return end
  switchProfile('vraul'); db.customProfiles[key]=nil; profiles[key]=nil; db.gearOverrides[key]=nil; refreshWorkshop(); refreshCompanions(); refreshGear()
 end)
 label('Create and Duplicate copy the active companion and equipment.',-320)
 local modelPage=CreateFrame('Frame',nil,workshop); modelPage:SetAllPoints(); modelPage:SetFrameLevel(workshop:GetFrameLevel()+10); modelPage:EnableMouse(true)
 local mbg=modelPage:CreateTexture(nil,'BACKGROUND'); mbg:SetAllPoints(); mbg:SetColorTexture(.08,.07,.05,1)
 local function ml(text,y) local f=modelPage:CreateFontString(nil,'OVERLAY','GameFontHighlight'); f:SetPoint('TOP',0,y); f:SetWidth(290); f:SetText(text); return f end
 local function mb(text,x,y,w,fn) local b=CreateFrame('Button',nil,modelPage,'UIPanelButtonTemplate'); b:SetSize(w,26); b:SetPoint('TOPLEFT',x,y); b:SetText(text); b:SetScript('OnClick',fn); return b end
 ml('Experimental character model',-20)
 local modelStatus=ml('',-55); local raceText=ml('',-120)
 local races={{1,'Human'},{2,'Orc'},{3,'Dwarf'},{4,'Night Elf'},{5,'Undead'},{6,'Tauren'},{7,'Gnome'},{8,'Troll'}}
 local ri=2
 local function showRace() raceText:SetText(races[ri][2]..' (race '..races[ri][1]..')') end
 local function refreshModel() ri=2; for i,r in ipairs(races) do if r[1]==profile.modelArgs[7] then ri=i end end; modelStatus:SetText(profile.name..'\nCurrent race: '..(profile.race or 'Unknown')); showRace() end
 mb('<',20,-110,45,function() ri=(ri-2)%#races+1; showRace() end)
 mb('>',275,-110,45,function() ri=ri%#races+1; showRace() end)
 ml('Race override only. Gender follows the client model API; not independently controlled yet.',-165)
 local function modelAllowed() if not allowed() then return false end; if not db.customProfiles[db.activeProfile] then msg('Duplicate a built-in profile first.'); return false end; return true end
 mb('Apply race',20,-230,145,function() if not modelAllowed() then return end; if not profile.originalModelArgs then profile.originalModelArgs=copyTable(profile.modelArgs); profile.originalRace=profile.race end; profile.modelArgs[7]=races[ri][1]; profile.race=races[ri][2]; init(); refreshModel() end)
 mb('Reset model',175,-230,145,function() if not modelAllowed() then return end; if profile.originalModelArgs then profile.modelArgs=copyTable(profile.originalModelArgs); profile.race=profile.originalRace; init() end; refreshModel() end)
 ml('Equipment is retained. Use Main Menu scale and FOV if the new race needs reframing. If invisible, reset model or try /vc retry.',-285)
 mb('Back',98,-410,145,function() modelPage:Hide(); refreshWorkshop() end)
 modelPage:SetScript('OnShow',refreshModel); modelPage:Hide()
 wb('Model',98,-365,function() modelPage:Show() end)
 wb('Back',98,-410,function() workshop:Hide(); refreshCompanions(); refreshGear() end)
 workshop:SetScript('OnShow',refreshWorkshop); workshop:Hide()
 cbutton('Workshop',95,-340,150,function() workshop:Show() end)
 local cc=CreateFrame('Button',nil,companions,'UIPanelCloseButton'); cc:SetPoint('TOPRIGHT',-5,-5); cc:SetScript('OnClick',function() panel:Hide() end)
 local cb=CreateFrame('Button',nil,companions,'UIPanelButtonTemplate'); cb:SetSize(145,25); cb:SetPoint('BOTTOM',0,20); cb:SetText('Main Menu'); cb:SetScript('OnClick',function() companions:Hide() end)
 local ct=CreateFrame('Button',nil,panel,'UIPanelButtonTemplate'); ct:SetSize(100,25); ct:SetPoint('BOTTOMLEFT',12,12); ct:SetText('Companions'); ct:SetScript('OnClick',function() companions:Show() end)
 -- All configuration pages share the same movable parent.
 panel:SetMovable(true); panel:SetClampedToScreen(true)
 local moving=false
 local function stopMenuDrag()
  if moving then panel:StopMovingOrSizing(); moving=false end
 end
 for _,page in ipairs({panel,behaviorPanel,personality,companions,workshop,modelPage}) do
  page:RegisterForDrag('LeftButton')
  page:SetScript('OnDragStart',function() panel:StartMoving(); moving=true end)
  page:SetScript('OnDragStop',stopMenuDrag)
  page:HookScript('OnHide',stopMenuDrag)
 end
 companions:Hide(); personality:Hide(); behaviorPanel:Hide(); panel:Hide()
end
events=CreateFrame('Frame'); events:RegisterEvent('ADDON_LOADED'); events:RegisterEvent('PLAYER_LOGIN'); events:RegisterEvent('DISPLAY_SIZE_CHANGED'); events:RegisterEvent('UI_SCALE_CHANGED')
for _,e in ipairs({'PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED','PLAYER_DEAD','PLAYER_ALIVE','PLAYER_UNGHOST','PLAYER_ENTERING_WORLD','PLAYER_LEVEL_UP','UNIT_FLAGS','PLAYER_FLAGS_CHANGED'}) do local ok=pcall(events.RegisterEvent,events,e); if not ok then msg('Event unavailable: '..e) end end
events:SetScript('OnEvent',function(_,event,name)
 if event=='ADDON_LOADED' and name=='VraulCompanion' then VraulCompanionDB=VraulCompanionDB or {}; db=VraulCompanionDB; if type(db.gearOverrides)~="table" then db.gearOverrides={} end; if type(db.customProfiles)~='table' then db.customProfiles={} end; if type(db.nextCustomID)~='number' then db.nextCustomID=0 end; for key,p in pairs(db.customProfiles) do if type(key)=='string' and key:match('^custom_%d+$') and type(p)=='table' and type(p.gear)=='table' and type(p.modelArgs)=='table' and type(p.animations)=='table' and type(p.dialogue)=='table' and type(p.name)=='string' and type(p.title)=='string' then profiles[key]=p end end; if not profiles[db.activeProfile] then db.activeProfile="vraul" end; profile=profiles[db.activeProfile]; for k,v in pairs(defaults) do if type(db[k])~=type(v) then db[k]=v end end
 elseif event=='PLAYER_LOGIN' then local ok,err=pcall(function() create(); options() end); if not ok then msg(err) end
 elseif event=='PLAYER_ENTERING_WORLD' and startupPending and frame then
  startupPending=false
  local token=modelGeneration
  C_Timer.After(2,function() if token==modelGeneration then init() end end)
 elseif event=='DISPLAY_SIZE_CHANGED' or event=='UI_SCALE_CHANGED' then if frame then clamp() end
 else awareness(event,name) end
end)
SLASH_VRAULCOMPANION1='/vc'; SlashCmdList.VRAULCOMPANION=function(s)
 if not frame then msg('Not initialized'); return end
 s=s:lower():match('^%s*(.-)%s*$'); if s=='lock' then lock(true) elseif s=='unlock' then db.visible=true; visibility(); lock(false) elseif s=='show' then db.visible=true; visibility() elseif s=='hide' then db.visible=false; visibility() elseif s=='toggle' then db.visible=not db.visible; visibility() elseif s=='sheathe' then db.sheathed=not db.sheathed; apply() elseif s=='resetpos' then db.x=defaults.x; db.y=defaults.y; clamp() elseif s=='reset' then for k,v in pairs(defaults) do db[k]=v end; clamp(); apply(); lock(true); visibility(); sync(); if refreshBehavior then refreshBehavior() end elseif s=='behavior' then db.behavior=not db.behavior; restartBehavior(); if refreshBehavior then refreshBehavior() end; msg('Behaviors: '..tostring(db.behavior)) elseif s=='say' then speak('idle',true) elseif s=='retry' then init() elseif s=='debug' then msg('Profile: '..profile.name..' Ready: '..tostring(ready)..' State: '..state..' AFK: '..tostring(UnitIsAFK('player'))..' FPS: '..string.format('%.1f',GetFramerate())) elseif s=='options' or s=='' then if panel then panel:Show() end else msg('Commands: options, lock, unlock, show, hide, toggle, sheathe, resetpos, reset, retry, debug, say') end
end
