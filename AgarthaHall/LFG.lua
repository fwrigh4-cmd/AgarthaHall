local _, A = ...
local alerts={}
local lastBroadcast={}
local function roleFrom(msg)
    local n=A.normal(msg)
    local roles={}
    if A.word(n,"tank") or A.word(n,"tanks") then roles[#roles+1]="Tank" end
    if A.word(n,"heal") or A.word(n,"heals") or A.word(n,"healer") or A.word(n,"healers") then roles[#roles+1]="Healer" end
    if A.word(n,"dps") or A.word(n,"damage") then roles[#roles+1]="DPS" end
    return #roles>0 and table.concat(roles," / ") or "Any"
end
function A.parseLFG(msg)
    local n=A.normal(msg)
    for _,bad in ipairs({"wts","wtb","selling","sell","boost","boosting","carry","boosts","lf guild","lfguild","lfm guild","guild recruiting","recruiting","full now","group full","filled","no longer"}) do
        if A.word(n,bad) then return nil end
    end
    local intent=A.word(n,"lfg") or A.word(n,"lfm") or A.word(n,"looking for group") or A.word(n,"looking for more")
        or A.word(n,"need") or A.word(n,"needs") or A.word(n,"forming") or A.word(n,"lf tank") or A.word(n,"lf healer") or A.word(n,"lf dps")
        or n:match(" lf %d+ ") or n:match(" lf%d+m? ") or n:match(" lf%d+ m ") or n:match(" lfm%d+ ")
    if not intent then return nil end
    local dungeon=A.findDungeon(msg)
    if not dungeon or not A.endgameDungeons[dungeon[1]] then return nil end
    return dungeon,roleFrom(msg)
end
function A.isEligible(d)
    return A.enabled() and d and A.endgameDungeons[d[1]] == true
end
local function busy()
    if A.settings.busy then return false end
    return (IsInGroup and A.safe(IsInGroup)) or (IsInInstance and A.safe(IsInInstance)) or (InCombatLockdown and A.safe(InCombatLockdown))
end
local function add(owner,d,role,msg,source,stamp)
    if not A.level60Member(owner) or not A.isEligible(d) or not A.scope then return end
    local id=owner..":"..d[1]
    local now=A.now()
    local old=A.listings[id]
    if not old or now-old.last>900 then alerts[id]=nil end
    A.listings[id]={owner=owner,dungeon=d,role=A.clean(role,50),text=A.clean(msg,180),source=source,stamp=stamp or now,last=now}
    if A.playerLevel()==60 and owner~=A.me and A.settings.alerts and A.settings.available and A.isEligible(d) and not busy() and not alerts[id] then
        alerts[id]=now
        if A.showAlert then A.showAlert(A.listings[id]) end
    end
    A.changed()
end
local function broadcast(d,role,msg,source)
    if not A.scope or not A.me or A.playerLevel()~=60 then return end
    local id=A.guildKey..":"..A.me..":"..d[1]
    local now=A.now()
    if lastBroadcast[id] and now-lastBroadcast[id]<300 then return end
    if A.queue("LFG",A.pack(d[1],role,A.clean(msg,180),source,now),true) then lastBroadcast[id]=now end
end
local function handleChat(msg,sender,source)
    if not A.scope then return end
    local key=A.resolve(sender)
    if not key then return end
    msg=A.str(msg)
    local d,role=A.parseLFG(msg)
    if not d then return end
    add(key,d,role,msg,source)
    -- Only the original author relays their listing; other listeners never rebroadcast.
    if key==A.me then broadcast(d,role,msg,source) end
end
function A.channelChat(msg,sender,_,channel,_,_,_,_,base)
    local c=A.lower(base)
    if c=="" then c=A.lower(channel):gsub("^%d+%.%s*","") end
    c=c:gsub("[%s%-]","")
    if c=="lookingforgroup" or c=="lfg" or c=="worldlfg" or c=="lookingforgroup(world)" then handleChat(msg,sender,"LFG chat") end
end
A.on("CHAT_MSG_CHANNEL",A.channelChat)
A.on("CHAT_MSG_GUILD",function(msg,sender)
    if A.settings.guildChat then handleChat(msg,sender,"Guild chat") end
end)
A.receivers.LFG=function(key,payload)
    local f=A.unpack(payload)
    local d=A.dungeonByID[f[1]]
    local stamp=tonumber(f[5])
    if not d or not A.isEligible(d) or not stamp or stamp>A.now()+60 or A.now()-stamp>600 then return end
    if f[4]~="LFG chat" and f[4]~="Guild chat" and f[4]~="Group Finder" then return end
    if f[4]=="Guild chat" and not A.settings.guildChat then return end
    add(key,d,f[2],f[3],f[4],stamp)
end
-- Group Finder: only our own non-private listing; no search polling or secret text reading.
function A.ownGroupFinder()
    if not A.scope or not C_LFGList or A.playerLevel()~=60 then return end
    local entry=A.safe(C_LFGList.GetActiveEntryInfo)
    if not A.public(entry) or type(entry)~="table" or not A.public(entry.privateGroup) or entry.privateGroup~=false then return end
    local ids=entry.activityIDs
    if not A.public(ids) or type(ids)~="table" or #ids~=1 then return end
    local info=A.safe(C_LFGList.GetActivityInfoTable,ids[1])
    if not A.public(info) or type(info)~="table" then return end
    local name=A.str(info.fullName)
    local d=A.findDungeon(name)
    if not d then d=A.findDungeon(A.str(info.shortName)) end
    if not A.isEligible(d) then return end
    local msg="Group Finder listing: "..d[2]
    add(A.me,d,"Any",msg,"Group Finder")
    broadcast(d,"Any",msg,"Group Finder")
end
A.on("LFG_LIST_ACTIVE_ENTRY_UPDATE",A.ownGroupFinder)
function A.listingRows(query)
    local now=A.now()
    local rows={}
    for id,l in pairs(A.listings) do
        if now-l.last>900 or not A.level60Member(l.owner) then A.listings[id]=nil
        elseif A.lower(l.dungeon[2].." "..l.text.." "..A.display(l.owner)):find(A.lower(query),1,true) then rows[#rows+1]=l end
    end
    table.sort(rows,function(a,b) return a.last>b.last end)
    for k in pairs(alerts) do if not A.listings[k] then alerts[k]=nil end end
    for k,t in pairs(lastBroadcast) do if now-t>900 then lastBroadcast[k]=nil end end
    return rows
end
