local A={}
local level,rank,rankName,guild=42,2,"Member","Example Guild"
local remoteRank,remoteLevel=0,45
local now,clock=1798139000,0
local messages,alerts={},0
local minimapVisible,windowClosed=false,0
RegionalUniqueNamesEnabled=function() return true end
GetNormalizedRealmName=function() return "" end
GetRealmName=function() return "" end
UnitFullName=function() return "Local","Player" end
UnitName=UnitFullName
UnitClass=function() return "Rogue","ROGUE" end
UnitLevel=function() return level end
GetGuildInfo=function() return guild,rankName,rank,"" end
GetNumGuildMembers=function() return 4 end
GetGuildRosterInfo=function(i)
    local names={"Local Player-","Other Leader-","Junior Officer-","Max Member-"}
    local ranks={rank,remoteRank,1,2}
    local levels={level,remoteLevel,48,60}
    return names[i],"Member",ranks[i],levels[i],"Rogue","City","","",true,nil,"ROGUE"
end
GetServerTime=function() return now end
GetTime=function() return clock end
IsInGuild=function() return guild~=nil end
CanGuildInvite=function() return true end
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function(_,msg,_) messages[#messages+1]=msg;return true end}
local frame={scripts={}}
function frame:RegisterEvent() end
function frame:SetScript(event,fn) self.scripts[event]=fn end
CreateFrame=function() return frame end
SlashCmdList={}
for _,name in ipairs({"Core.lua","Dungeons.lua","Progression.lua","Sync.lua","Recruitment.lua","LFG.lua"}) do
    assert(loadfile("AgarthaHall/"..name))("AgarthaHall",A)
end
A.updateMinimap=function() minimapVisible=A.enabled() end
A.closeForLockout=function() windowClosed=windowClosed+1 end
A.characterTick=function() end
A.workOrderAlertTick=function() end
A.showAlert=function() alerts=alerts+1 end
local toggles=0;A.toggle=function() toggles=toggles+1 end
assert(loadfile("AgarthaHall/Main.lua"))("AgarthaHall",A)
local function event(name,...) frame.scripts.OnEvent(frame,name,...) end
local function advance(seconds) clock=clock+seconds;frame.scripts.OnUpdate(frame,seconds) end
-- Fail closed for lower-level members, officers, missing rank or guild.
assert(not A.enabled());rank=1;assert(not A.enabled());rank=nil;assert(not A.enabled())
rank=2;rankName="Guild Master";assert(not A.enabled(),"rank title is not a permission")
rank=0;guild=nil;assert(not A.enabled());guild="Example Guild"
rank=2;rankName="Member";event("PLAYER_LOGIN");assert(not A.scope and not minimapVisible)
SlashCmdList.AGARTHAHALL("");assert(toggles==0)
-- Promotion while online unlocks the minimap, complete scope, and recruitment.
rank=0;remoteRank=2;event("GUILD_ROSTER_UPDATE")
assert(A.scope and A.enabled() and minimapVisible and A.canRecruit())
SlashCmdList.AGARTHAHALL("");assert(toggles==1)
assert(A.member(A.me) and A.member("max member") and not A.member("junior officer"))
advance(5);assert(A.scope.profiles[A.me].level==42 and #messages>0)
-- Below-60 master can monitor real endgame listings, but never receives an endgame helper alert.
A.receivers.LFG("max member",A.pack("brd","Tank","LFM BRD","LFG chat",now))
assert(#A.listingRows("")==1 and alerts==0)
A.receivers.LFG(A.me,A.pack("brd","Tank","LFM BRD","Guild chat",now))
assert(#A.listingRows("")==1)
-- Revocation closes the UI, hides the launcher, discards queues, preserves stored data.
local saved=A.scope;assert(A.queue("HELLO","test"));local sent=#messages
rank=1;advance(1)
assert(not A.enabled() and not A.scope and not minimapVisible and windowClosed==1 and A.queueCount()==0 and #messages==sent)
assert(A.db.guilds["example guild@"]==saved)
-- At level 60 everyone can access; only a roster-verified lower-level master can sync.
level=60;rank=2;remoteRank=0;event("PLAYER_LEVEL_UP",60);advance(1)
assert(A.enabled() and A.scope and minimapVisible and not A.canRecruit())
assert(A.member("other leader") and not A.member("junior officer"))
local function profile(sender,token)
    local payload=A.pack(sender,45,"Rogue","Any","1",now)
    A.receive(A.prefix,"1|PROFILE|"..token.."|1|1|"..payload,"GUILD",sender.."-")
end
profile("Other Leader","123-1");profile("Junior Officer","123-2")
assert(A.scope.profiles["other leader"] and not A.scope.profiles["junior officer"])
remoteRank=1;A.updateRoster();assert(not A.member("other leader"))
A.scope.profiles["other leader"]=nil;profile("Other Leader","123-3");assert(not A.scope.profiles["other leader"])
print("PASS: guild master rank-only early access, live promotion/revocation, minimap and recruitment access, preservation of saved data, roster-verified remote sync, level-60 LFG eligibility.")
