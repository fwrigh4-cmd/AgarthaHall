local A={}
local now,clock=1798139000,0
local combat=false
RegionalUniqueNamesEnabled=function() return true end
GetNormalizedRealmName=function() return "" end
GetRealmName=function() return "" end
UnitFullName=function() return "Test","Crafter" end
UnitName=UnitFullName
UnitLevel=function() return 60 end
GetGuildInfo=function() return "Test Guild","Member",1,"" end
GetNumGuildMembers=function() return 3 end
GetGuildRosterInfo=function(i)
    return ({"Test Crafter-","Test Requester-","Other Crafter-"})[i],"Member",1,60,"Mage","Orgrimmar","","",true,nil,"MAGE"
end
GetServerTime=function() return now end
GetTime=function() return clock end
IsInGuild=function() return true end
InCombatLockdown=function() return combat end
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function() return true end}
local chat,toast={},{}
DEFAULT_CHAT_FRAME={AddMessage=function(_,s) chat[#chat+1]=s end}
for _,n in ipairs({"Core.lua","Sync.lua","Professions.lua","WorkOrders.lua"}) do
    assert(loadfile("AgarthaHall/"..n))("AgarthaHall",A)
end
A.initDB();A.setupSync();assert(A.loadGuild())
assert(A.settings.workOrderAlerts and A.settings.workOrderSound)
A.scope.recipes[A.me]={["171"]={id=171,name="Alchemy",stamp=now,skill=300,max=300,recipes={{id=17580,name="Major Mana Potion"}}}}
local sender="Test Requester-"
local requester="test requester"
local count=0
local show=false
A.showWorkOrderAlert=function(o,demo) assert(A.canCraftOrder(o));toast[#toast+1]=o;show=true end
A.workOrderAlertVisible=function() return show end
local function recv(id,recipe,target,age,state,from,updated)
    count=count+1
    local payload=A.pack(id,recipe,"Major Mana Potion","Alchemy",20,"requester","10","",target,now-age,now+(updated or 0),state or "open")
    local chunks={}
    for i=1,#payload,180 do chunks[#chunks+1]=payload:sub(i,i+179) end
    for i,c in ipairs(chunks) do
        A.receive(A.prefix,table.concat({"1","WORKORDER",tostring(now).."-"..count,i,#chunks,c},"|"),"GUILD",from or sender)
    end
end
local function dismiss() show=false;A.workOrderAlertTick() end
recv("1-1",17580,"",0)
assert(#chat==1 and #toast==0)
A.workOrderAlertTick();assert(#toast==1 and toast[1].quantity==20)
recv("1-1",17580,"",0);dismiss()
assert(#chat==1 and #toast==1,"resync must not replay")
recv("1-2",17580,"Test Crafter-",1);A.workOrderAlertTick()
assert(#chat==2 and #toast==2,"explicit match gets alert")
dismiss()
recv("1-3",17580,"Other Crafter-",1)
recv("1-4",99999,"",1)
recv("1-5",17580,"",360)
recv("1-6",17580,"",1,"completed")
recv("1-7",17580,"",1,"open","Test Crafter-")
dismiss();assert(#chat==2 and #toast==2,"no stale, unrelated, own or closed alerts")
assert(A.getWorkOrder(requester..":1-5"),"stale order remains on board")
A.settings.workOrderAlerts=false
recv("1-8",17580,"",1);dismiss();assert(#chat==2 and #toast==2,"mute")
A.settings.workOrderAlerts=true
combat=true
recv("1-9",17580,"",1);A.workOrderAlertTick()
assert(#chat==3 and #toast==2,"combat suppresses popup")
combat=false;A.workOrderAlertTick();assert(#toast==3)
dismiss()
-- Two simultaneous orders queue; second appears only after first has gone.
recv("1-10",17580,"",1);recv("1-11",17580,"",1)
A.workOrderAlertTick();assert(#toast==4);A.workOrderAlertTick();assert(#toast==4)
dismiss();assert(#toast==5);dismiss()
combat=true;recv("1-12",17580,"",1);recv("1-12",17580,"",1,"cancelled",nil,1)
combat=false;dismiss();assert(#toast==5,"closed in queue cannot notify")
print("PASS: exact recipe and target match; self/unknown/closed/old/muted/resync suppression; combat deferral; queue sequencing and close invalidation.")
