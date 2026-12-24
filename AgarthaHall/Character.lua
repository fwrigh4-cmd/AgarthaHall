local _, A = ...
-- Only publish the two relevant chains, never the full quest log or item links.
local specs={
    WARRIOR={"Arms","Fury","Protection"}, PALADIN={"Holy","Protection","Retribution"},
    HUNTER={"Beast Mastery","Marksmanship","Survival"}, ROGUE={"Assassination","Combat","Subtlety"},
    PRIEST={"Discipline","Holy","Shadow"}, SHAMAN={"Elemental","Enhancement","Restoration"},
    MAGE={"Arcane","Fire","Frost"}, WARLOCK={"Affliction","Demonology","Destruction"},
    DRUID={"Balance","Feral Combat","Restoration"}
}
function A.specOptions()
    local list={{id="",label="Automatic (talent trees)"}}
    for _,name in ipairs(specs[A.classFile()] or {}) do list[#list+1]={id=name,label=name} end
    list[#list+1]={id="Hybrid",label="Hybrid"}
    return list
end
A.gearSources={{id="",label="Not specified"},{id="GearScore Forever",label="GearScore Forever"},{id="iLvl & GearScore",label="iLvl & GearScore"},{id="Other",label="Other addon"}}
local function validOption(list,value)
    for _,o in ipairs(list) do if value==o.id then return value end end
    return ""
end
local function opts()
    return {{id="",label="Automatic / unknown"},{id="not_started",label="Not started"},{id="complete",label="Completed"}}
end
function A.onyxiaOptions()
    local list=opts()
    for _,o in ipairs(A.objectives("Attunement","onyxia",A.faction(),A.classFile())) do list[#list+1]=o end
    return list
end
function A.tierStageOptions()
    local list=opts()
    for _,o in ipairs(A.tierGroups) do list[#list+1]=o end
    return list
end
function A.tierStepOptions(stage)
    local list={{id="",label="Stage selected — no specific objective"}}
    for _,o in ipairs(A.objectives("Tier 0.5",stage,A.faction(),A.classFile())) do list[#list+1]=o end
    return list
end
function A.characterManual()
    if not A.scope or not A.me then return {} end
    A.scope.characterManual=A.scope.characterManual or {}
    A.scope.characterManual[A.me]=A.scope.characterManual[A.me] or {}
    return A.scope.characterManual[A.me]
end
local function publicTable(t) return A.public(t) and type(t)=="table" end
local function finite(n,min,max)
    n=A.num(n)
    if n and n==n and n>=min and n<=max then return n end
end
local function scanTalents()
    local s,t=C_SpecializationInfo,C_Traits
    if not s or not t then return end
    local group=A.safe(s.GetActiveSpecGroup)
    local config=group and A.safe(s.GetCombatConfigIDForSpecGroup,group)
    local info=config and A.safe(t.GetConfigInfo,config)
    if not publicTable(info) or not publicTable(info.treeIDs) then return end
    local groups,ids,byID={},{},{}
    for _,tree in ipairs(info.treeIDs) do
        local display=A.safe(t.GetGroupDisplayInfoByTreeID,tree)
        if publicTable(display) then
            for _,g in ipairs(display) do
                if not publicTable(g) then return end
                local id=finite(g.groupID,1,10000000);local name=A.clean(g.displayName,40)
                if id and name~="" and not byID[id] then
                    local entry={id=id,name=name,order=finite(g.orderIndex,0,10000) or #groups,spent=0}
                    groups[#groups+1]=entry;ids[#ids+1]=id;byID[id]=entry
                end
            end
        end
    end
    if #groups~=3 then return end
    local currencies=A.safe(t.GetGroupCurrencyInfo,config,ids)
    if not publicTable(currencies) then return end
    for _,g in ipairs(currencies) do
        if not publicTable(g) then return end
        local entry=byID[A.num(g.traitNodeGroupID) or 0]
        if entry and publicTable(g.currencyInfos) then
            for _,c in ipairs(g.currencyInfos) do
                local spent=publicTable(c) and finite(c.spent,0,100)
                if not spent then return end
                entry.spent=entry.spent+spent
            end
        end
    end
    table.sort(groups,function(x,y) return x.order<y.order end)
    local points,total,best,tied={},0,nil,false
    for _,g in ipairs(groups) do
        points[#points+1]=math.floor(g.spent);total=total+g.spent
        if not best or g.spent>best.spent then best=g;tied=false elseif g.spent==best.spent then tied=true end
    end
    if total<=0 or total>100 then return end
    return tied and "Hybrid" or best.name,table.concat(points,"/")
end
-- Quest titles intentionally match exact English names. Route/individual objective
-- counts come from the log; no inference based on the dungeon currently visited.
local ony={
    ["blood and thunder"]=1,["warlord's command"]=2,["eitrigg's wisdom"]=3,["for the horde!"]=4,
    ["what the wind carries"]=5,["the champion of the horde"]=6,["the testament of rexxar"]=6,
    ["oculus illusions"]=7,["emberstrife"]=8,["the test of skulls, chronalis"]=9,
    ["the test of skulls, scryer"]=9,["the test of skulls, somnus"]=9,["the test of skulls, axtroz"]=10,
    ["ascension..."]=11,["blood of the black dragon champion"]=12
}
for _,name in ipairs({"chronalis","scryer","somnus","axtroz"}) do
    ony["test of skulls: "..name]=9;ony["the test of skulls: "..name]=9
end
local tier={}
local function titles(stage,list) for i,name in ipairs(list) do tier[name:lower()]={stage=stage,order=i} end end
titles("t1",{"An Earnest Proposition"})
titles("t2",{"A Supernatural Device","The Ectoplasmic Distiller","Hunting for Ectoplasm","A Portable Power Source","A Shifty Merchant","Return to Mokvar","Just Compensation"})
titles("t3",{"In Search of Anthion","Dead Man's Plea","Proof of Life","Anthion's Strange Request","Anthion's Old Friend","Falrin's Vendetta","The Instigator's Enchantment","The Challenge","Anthion's Parting Words"})
titles("t4",{"Bodley's Unfortunate Fate","Three Kings of Flame","Components of Importance","The Left Piece of Lord Valthalak's Amulet","I See Alcaz Island In Your Future...","More Components of Importance","The Right Piece of Lord Valthalak's Amulet","Final Preparations","Mea Culpa, Lord Valthalak","Return to Bodley","Back to the Beginning","Saving the Best for Last"})
local function objectiveSummary(id)
    local objectives=A.safe(C_QuestLog.GetQuestObjectives,id)
    local lines={}
    if publicTable(objectives) then
        for _,o in ipairs(objectives) do
            if publicTable(o) then
                local detail=A.clean(o.text,100)
                local have,need=finite(o.numFulfilled,0,100000),finite(o.numRequired,1,100000)
                if detail~="" then
                    -- Existing objective text normally includes counts. Append if it doesn't.
                    if have and need and not detail:find("%d+%s*/%s*%d+") then detail=detail.." ("..have.."/"..need..")" end
                    lines[#lines+1]=detail
                elseif have and need then lines[#lines+1]=have.."/"..need end
            end
            if #lines>=5 then break end
        end
    end
    return A.clean(table.concat(lines,"; "),280)
end
local function scanQuests()
    local q=C_QuestLog
    if not q then return end
    local on,ts
    local count=finite(A.safe(q.GetNumQuestLogEntries),0,500)
    if count then
        for i=1,count do
            local info=A.safe(q.GetInfo,i)
            if publicTable(info) and A.public(info.isHeader) and not info.isHeader and A.public(info.isHidden) and not info.isHidden then
                local title=A.clean(info.title,120);local id=finite(info.questID,1,10000000)
                local lower=A.lower(title);local rank=A.faction()=="Horde" and ony[lower];local t=tier[lower]
                if id and rank and (not on or rank>on.rank) then
                    on={title=title,detail=objectiveSummary(id),id=id,rank=rank}
                end
                if id and t then
                    local order=tonumber(t.stage:sub(2))*100+t.order
                    if not ts or order>ts.rank then ts={title=title,detail=objectiveSummary(id),id=id,rank=order,stage=t.stage} end
                end
            end
        end
    end
    local function done(id) local v=A.safe(q.IsQuestFlaggedCompleted,id);return A.public(v) and v==true end
    if A.faction()=="Horde" and done(6602) then on={title="Completed",detail="Blood of the Black Dragon Champion turned in",complete=true} end
    -- The eight class-specific Horde final hand-ins (9007-9014).
    -- The client returns completion flags; no completion inferred from missing quests.
    if A.faction()=="Horde" then
        for id=9007,9014 do
            if done(id) then ts={title="Completed",detail="Saving the Best for Last turned in",stage="complete",complete=true};break end
        end
    end
    return on,ts
end
local function manualOn(m)
    if m.onyxia=="complete" then return "Completed","","Reported" end
    if m.onyxia=="not_started" then return "Not started","","Reported" end
    local o=A.objectiveIndex[m.onyxia or ""]
    if o and o.kind=="Attunement" and o.group=="onyxia" then return o.title,o.place,"Reported" end
    return "Unknown","",""
end
local function manualTier(m)
    if m.tierStage=="complete" then return "Completed","","","Reported" end
    if m.tierStage=="not_started" then return "Not started","","","Reported" end
    local stage=A.groupLabel("Tier 0.5",m.tierStage)
    if stage~="" then
        local o=A.objectiveIndex[m.tierStep or ""]
        return stage,o and o.title or "Stage selected",o and o.place or "","Reported"
    end
    return "Unknown","","",""
end
local fields={"spec","split","specSource","ilvl","gs","gearSource","gearStamp","onyxia","onyxiaDetail","onyxiaSource","tier","tierQuest","tierDetail","tierSource"}
local limits={40,20,16,10,10,40,14,120,280,16,60,120,280,16}
local function serialize(p)
    local v={}
    for i,k in ipairs(fields) do v[i]=A.clean(tostring(p[k] or ""),limits[i]) end
    return A.pack(unpack(v))
end
local function build()
    local m=A.characterManual()
    local spec,split=A.safe(scanTalents)
    local specSource=spec and "Talent trees" or ""
    if m.spec and m.spec~="" then spec,split,specSource=m.spec,split,"Reported" end
    local _,equipped=A.safe(GetAverageItemLevel)
    local ilvl=finite(equipped,1,1000)
    local on,ts=A.safe(scanQuests)
    local o,od,os=manualOn(m)
    local t,tq,td,tsource=manualTier(m)
    -- Live quest data supersedes manual fallback. No active quest is NOT "not started".
    -- Retain a labeled historical checkpoint between quests (never assume the next quest).
    local function checkpoint(last)
        if not last then return "", "", "" end
        local done=last.id and C_QuestLog and A.safe(C_QuestLog.IsQuestFlaggedCompleted,last.id)
        if A.public(done) and done==true then return last.title,"Last completed step; next quest not detected.","Last turn-in" end
        return last.title,"Last observed; current objective not detected.","Last seen"
    end
    if on then
        o,od,os=on.title,on.detail,on.complete and "Quest flag" or "Quest log"
        m.lastOnyxia=on
    elseif o=="Unknown" and m.lastOnyxia then
        if m.lastOnyxia.complete then o,od,os="Completed",m.lastOnyxia.detail,"Last seen"
        else o,od,os=checkpoint(m.lastOnyxia) end
    end
    if ts then
        t=ts.complete and "Completed" or A.groupLabel("Tier 0.5",ts.stage)
        tq,td,tsource=ts.complete and "" or ts.title,ts.detail,ts.complete and "Quest flag" or "Quest log"
        m.lastTier=ts
    elseif t=="Unknown" and m.lastTier then
        local last=m.lastTier
        t=last.complete and "Completed" or A.groupLabel("Tier 0.5",last.stage)
        if last.complete then tq,td,tsource="",last.detail,"Last seen" else tq,td,tsource=checkpoint(last) end
    end
    return {spec=spec or "",split=split or "",specSource=specSource,ilvl=ilvl and string.format("%.1f",ilvl) or "",gs=m.gs or "",gearSource=m.gearSource or "",gearStamp=m.gearStamp or "",onyxia=o,onyxiaDetail=od,onyxiaSource=os,tier=t,tierQuest=tq,tierDetail=td,tierSource=tsource}
end
local nextScan
function A.shareCharacter(force)
    if not A.scope or not A.enabled() then return end
    local p=A.safe(build)
    if not p then return end
    local payload=serialize(p)
    local old=A.scope.characters[A.me]
    if not force and old and serialize(old)==payload then return end
    p.stamp=A.now()
    A.scope.characters[A.me]=p
    local queued=A.queue("CHARACTER",A.pack(p.stamp,payload),true)
    A.changed()
    return queued
end
function A.saveCharacter(settings)
    if not A.enabled() or not A.scope then return false,"Guild not loaded." end
    local gs=A.clean(settings.gs,10)
    if gs~="" and not gs:match("^%d+$") then return false,"GearScore must be a whole number." end
    if gs~="" and not finite(gs,1,100000) then return false,"Enter a GearScore from 1 to 100000." end
    local m=A.characterManual()
    m.spec=validOption(A.specOptions(),settings.spec)
    m.onyxia=validOption(A.onyxiaOptions(),settings.onyxia)
    m.tierStage=validOption(A.tierStageOptions(),settings.tierStage)
    m.tierStep=validOption(A.tierStepOptions(m.tierStage),settings.tierStep)
    m.gs=gs;m.gearSource=gs~="" and validOption(A.gearSources,settings.gearSource) or ""
    m.gearStamp=gs~="" and A.now() or nil
    local queued=A.shareCharacter(true)
    return true,queued and "Character profile saved and queued for guild sync." or "Profile saved locally; use Sync guild to retry."
end
A.receivers.CHARACTER=function(key,payload)
    if not A.member(key) or not A.scope then return end
    local p=A.unpack(payload)
    local stamp=finite(p[1],1,A.now()+300)
    local old=A.scope.characters[key]
    if not stamp or not p[2] or (old and old.stamp>stamp) then return end
    local v=A.unpack(p[2]);if #v~=#fields then return end
    local profile={stamp=stamp}
    for i,k in ipairs(fields) do profile[k]=A.clean(v[i],limits[i]) end
    if not finite(profile.ilvl,1,1000) then profile.ilvl="" end
    if not finite(profile.gs,1,100000) then profile.gs="";profile.gearStamp="";profile.gearSource="" end
    A.scope.characters[key]=profile;A.changed()
end
function A.characterProfile(key) return A.scope and A.scope.characters and A.scope.characters[key] end
local function dirty() nextScan=nextScan or A.clock()+2 end
for _,event in ipairs({"QUEST_LOG_UPDATE","QUEST_TURNED_IN","QUEST_ACCEPTED","QUEST_REMOVED","PLAYER_TALENT_UPDATE","ACTIVE_TALENT_GROUP_CHANGED","TRAIT_CONFIG_UPDATED","GET_ITEM_INFO_RECEIVED","PLAYER_ENTERING_WORLD"}) do A.on(event,dirty) end
A.on("PLAYER_EQUIPMENT_CHANGED",function(slot)
    if slot==4 or slot==19 then return end
    local m=A.characterManual()
    -- Do not keep presenting a manual score for a different equipment set.
    m.gs="";m.gearSource="";m.gearStamp=nil;dirty()
end)
function A.characterTick()
    if nextScan and A.clock()>=nextScan then nextScan=nil;A.shareCharacter(false) end
end
