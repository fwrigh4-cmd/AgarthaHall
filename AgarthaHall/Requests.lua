local _, A = ...
A.requestKinds = {"Attunement","Tier 0.5","Dungeon","Quest","Crafting","Materials","Other"}
A.requestTTL=14*86400
local function validKind(kind)
    for _,k in ipairs(A.requestKinds) do if k==kind then return true end end
end
local function validRole(role)
    return role=="Any" or role=="Tank" or role=="Healer" or role=="DPS"
end
local sequence=0
local function encode(r)
    return A.pack(r.id,r.kind,r.title,r.detail,r.role,r.created,r.updated,r.state,r.group or "",r.objective or "")
end
local function send(r) return A.queue("REQUEST",encode(r),true) end
function A.createRequest(kind,group,objective,custom,detail,role)
    if not A.enabled() then return false,"Agartha Hall unlocks at level 60 or for the guild master." end
    if not A.scope then return false,"Guild not loaded." end
    if not validKind(kind) or not validRole(role) then return false,"Choose a request type and needed role." end
    if kind=="Attunement" or kind=="Tier 0.5" then
        local allowed=false
        for _,o in ipairs(A.objectives(kind,group,A.faction(),A.classFile())) do if o.id==objective then allowed=true end end
        if not allowed then return false,"Choose a valid quest objective for your character." end
    end
    if kind=="Dungeon" then objective="" elseif kind~="Attunement" and kind~="Tier 0.5" then group="";objective="" end
    local title,place,dungeon=A.requestContext(kind,group,objective,custom)
    if not title then return false,"Choose an activity and specific objective, or enter a title." end
    detail=A.clean(detail,300)
    local own=0
    local matchKey=A.objectiveKey(objective)
    for _,r in pairs(A.scope.requests) do
        if r.owner==A.me and r.state=="open" and A.now()-r.created<A.requestTTL then
            own=own+1
            if r.kind==kind and r.group==group and ((matchKey and matchKey==A.objectiveKey(r.objective)) or (r.objective==objective and r.title==title)) then
                return false,"You already have an open request for this objective."
            end
        end
    end
    if own>=30 then return false,"Close an existing request first (30 open request limit)." end
    sequence=sequence+1
    local now=A.now()
    local id=tostring(now).."-"..tostring(math.random(100000,999999)).."-"..sequence
    local r={id=id,owner=A.me,kind=kind,title=title,detail=detail,role=role,created=now,updated=now,state="open",group=group or "",objective=objective or "",place=place,dungeon=dungeon,min=60,max=60}
    A.scope.requests[A.me..":"..id]=r
    local queued=send(r);A.changed()
    return true,queued and "Request posted to guild." or "Request saved locally; sync unavailable or busy."
end
function A.closeRequest(r)
    if not A.enabled() or not A.scope or r.owner~=A.me then return end
    r.state="closed";r.updated=math.max(A.now(),r.updated+1)
    local queued=send(r); A.note(queued and "Request closed." or "Request closed locally; sync unavailable.")
end
function A.pruneRequests()
    if not A.scope then return end
    local now=A.now()
    for key,r in pairs(A.scope.requests) do if now-r.created>A.requestTTL then A.scope.requests[key]=nil end end
end
function A.shareRequests()
    if not A.scope then return end
    A.pruneRequests()
    for _,r in pairs(A.scope.requests) do if r.owner==A.me then send(r) end end
end
A.receivers.REQUEST=function(owner,payload)
    if not A.member(owner) then return end
    local f=A.unpack(payload)
    local id,kind,role=f[1],f[2],f[5]
    local created,updated=tonumber(f[6]),tonumber(f[7])
    local state,group,objective=f[8],f[9] or "",f[10] or ""
    if not id or #id>40 or not id:match("^[%d%-]+$") or not validKind(kind) or not validRole(role) or not created or not updated then return end
    if A.now()-created>A.requestTTL or updated>A.now()+300 or created>updated or (state~="open" and state~="closed") then return end
    local title,place,dungeon=A.requestContext(kind,group,objective,f[3])
    if not title then return end
    local key=owner..":"..id
    local old=A.scope.requests[key]
    if old and (old.updated>updated or old.state=="closed") then return end
    local count=0
    for _,r in pairs(A.scope.requests) do if r.owner==owner then count=count+1 end end
    if not old and count>=200 then return end
    A.scope.requests[key]={id=id,owner=owner,kind=kind,title=title,detail=A.clean(f[4],300),role=role,created=created,updated=updated,state=state,group=group,objective=objective,place=place,dungeon=dungeon,min=60,max=60}
    A.changed()
end
local function dungeonMatches(actual,filter)
    if not filter or filter=="" then return true end
    if actual==filter then return true end
    if filter=="strat" then return actual=="stratud" or actual=="stratlive" end
    if filter=="dire" then return actual=="dme" or actual=="dmw" or actual=="dmn" end
    return false
end
function A.requestRows(query,includeClosed,kindFilter,dungeonFilter,objectiveFilter)
    local rows={}
    if not A.scope then return rows end
    A.pruneRequests();query=A.lower(query)
    for _,r in pairs(A.scope.requests) do
        local objective=r.objective and A.objectiveIndex[r.objective]
        if objective then r.title=objective.title end
        if A.member(r.owner) and (r.state=="open" or includeClosed) and (not kindFilter or kindFilter==r.kind)
            and dungeonMatches(r.dungeon,dungeonFilter)
            and (not objectiveFilter or A.objectiveKey(r.objective)==objectiveFilter)
            and A.lower(r.title.." "..r.kind.." "..r.detail.." "..(r.place or "").." "..A.groupLabel(r.kind,r.group).." "..A.display(r.owner)):find(query,1,true)
        then rows[#rows+1]=r end
    end
    table.sort(rows,function(a,b)
        local ap=(a.kind=="Attunement" or a.kind=="Tier 0.5") and 1 or 0
        local bp=(b.kind=="Attunement" or b.kind=="Tier 0.5") and 1 or 0
        if ap~=bp then return ap>bp end
        if a.created==b.created then return a.id>b.id end
        return a.created>b.created
    end)
    return rows
end
-- Requests sharing a dungeon can be planned together without assuming identical quest prerequisites.
function A.matchingRequests(dungeon)
    if not dungeon or dungeon=="" then return {} end
    return A.requestRows("",false,nil,dungeon)
end

-- Exact matching follows canonical objective keys, ignoring preferred farm route.
-- Closed, expired and non-level-60 guild entries are already removed by requestRows.
function A.sharedObjectiveRows(objectiveID)
    local key=A.objectiveKey(objectiveID)
    if not key then return {} end
    return A.requestRows("",false,nil,nil,key)
end
function A.sharedObjectiveCount(objectiveID,excludeOwner)
    local owners,count={},0
    for _,r in ipairs(A.sharedObjectiveRows(objectiveID)) do
        if r.owner~=excludeOwner and not owners[r.owner] then
            owners[r.owner]=true;count=count+1
        end
    end
    return count
end


-- Group only catalogued, identical quest objectives. The match key deliberately
-- joins alternate farming routes, but a dungeon name or a free-text title on
-- its own is not proof of an identical goal. Individual requests stay intact.
function A.requestGroupKey(r)
    local match=A.objectiveKey(r.objective)
    if match and (r.kind=="Attunement" or r.kind=="Tier 0.5") then
        return "objective:"..r.kind..":"..(r.group or "")..":"..match
    end
    return "request:"..r.owner..":"..r.id
end
local function summarize(group)
    local opened,history={},{}
    for _,r in ipairs(group.requests) do
        if r.state=="open" then opened[#opened+1]=r else history[#history+1]=r end
    end
    group.openCount=#opened;group.closedCount=#history
    group.requests={}
    for _,r in ipairs(opened) do group.requests[#group.requests+1]=r end
    for _,r in ipairs(history) do group.requests[#group.requests+1]=r end
    group.first=group.requests[1]
    local owners,roles,places={},{},{}
    group.members={};group.roles={};group.places={}
    -- The summary describes active requests; history remains individually visible.
    for _,r in ipairs(#opened>0 and opened or history) do
        if not owners[r.owner] then owners[r.owner]=true;group.members[#group.members+1]=r.owner end
        if not roles[r.role] then roles[r.role]=true;group.roles[#group.roles+1]=r.role end
        local place=r.place or ""
        if place~="" and not places[place] then places[place]=true;group.places[#group.places+1]=place end
    end
    table.sort(group.members,function(a,b) return A.display(a)<A.display(b) end)
    table.sort(group.roles)
    table.sort(group.places)
    return group
end
function A.requestGroups(query,includeClosed,kindFilter,dungeonFilter,objectiveFilter)
    local matches=A.requestRows(query,includeClosed,kindFilter,dungeonFilter,objectiveFilter)
    local groups,byKey={},{}
    for _,r in ipairs(matches) do
        local key=A.requestGroupKey(r)
        if not byKey[key] then
            local group={key=key,requests={}}
            byKey[key]=group;groups[#groups+1]=group
        end
    end
    if #groups==0 then return groups end
    -- A search or dungeon filter selects a group if any member matches.
    -- Show the rest of the exact same objective, including alternative routes.
    local all=matches
    if A.lower(query)~="" or (dungeonFilter and dungeonFilter~="") then
        all=A.requestRows("",includeClosed,kindFilter,nil,objectiveFilter)
    end
    for _,r in ipairs(all) do
        local group=byKey[A.requestGroupKey(r)]
        if group then group.requests[#group.requests+1]=r end
    end
    for _,group in ipairs(groups) do summarize(group) end
    return groups
end
function A.requestGroup(key,includeClosed)
    if not key then return end
    local group={key=key,requests={}}
    for _,r in ipairs(A.requestRows("",includeClosed)) do
        if A.requestGroupKey(r)==key then group.requests[#group.requests+1]=r end
    end
    if #group.requests>0 then return summarize(group) end
end
