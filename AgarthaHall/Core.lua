local _, A = ...
A.version = "0.5.5"
A.prefix = "AgarthaHall2"
A.handlers = {}
A.roster = {}
A.shortNames = {}
A.listings = {}
A.status = "Ready"
A.maxRecipes = 1000

function A.safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a,b,c,d,e,f,g,h,i,j,k,l = pcall(fn, ...)
    if ok then return a,b,c,d,e,f,g,h,i,j,k,l end
end
function A.public(v)
    return not (issecretvalue and issecretvalue(v))
end
function A.str(v)
    return A.public(v) and type(v) == "string" and v or ""
end
function A.num(v)
    return A.public(v) and tonumber(v) or nil
end
function A.now()
    return (GetServerTime and A.safe(GetServerTime)) or time()
end
function A.clock() return GetTime() end
function A.clean(v, limit)
    local s = A.str(v):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        :gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
        :gsub("[%z\1-\31\127]", " "):gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
    limit = limit or 160
    if #s > limit then
        -- Avoid cutting a UTF-8 character at the byte boundary.
        local n = limit
        while n > 0 and s:byte(n+1) and s:byte(n+1) >= 128 and s:byte(n+1) < 192 do n=n-1 end
        s = s:sub(1,n)
    end
    return s
end
function A.lower(v) return A.str(v):lower() end
function A.realm(v) return A.lower(v):gsub("[%s%-']", "") end
-- Forever has regional-unique First Surname names. UnitFullName/UnitName
-- return the surname in the slot other WoW clients use for the realm; guild
-- roster and addon chat instead use "First Surname-" (empty transport realm).
-- Normalize both formats before identifying the player or a guild sender.
local regionalMode
function A.regionalNames()
    if regionalMode~=nil then return regionalMode end
    local enabled=A.safe(RegionalUniqueNamesEnabled)
    if A.public(enabled) and type(enabled)=="boolean" then regionalMode=enabled;return enabled end
    local _,_,_,interface=A.safe(GetBuildInfo)
    interface=A.num(interface)
    if interface and interface>=16000 and interface<17000 then regionalMode=true;return true end
    return false
end
local function trimName(value)
    return A.str(value):gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," ")
end
local function regionalFull(name,surname)
    name=trimName(name)
    if name=="" then return nil end
    if name:find(" ",1,true) then
        -- Full first/surname followed by an optional transport realm.
        name=trimName(name:match("^([^%-]+)") or "")
    else
        -- Older Agartha Hall used the surname as a realm ("First-Surname").
        name=trimName(name:gsub("%-+$",""))
        local first,last=name:match("^([^%-]+)%-(.+)$")
        if first then name=trimName(first.." "..last)
        else
            surname=trimName(surname):gsub("%-+$","")
            if name~="" and surname~="" then name=trimName(name.." "..surname) end
        end
    end
    return name~="" and name or nil
end
function A.full(name, realm)
    if A.regionalNames() then return regionalFull(name,realm) end
    name = A.str(name)
    if name == "" then return nil end
    local n, r = name:match("^([^%-]+)%-(.+)$")
    if n then return n .. "-" .. A.realm(r) end
    realm = A.realm(realm or (GetNormalizedRealmName and A.safe(GetNormalizedRealmName)) or GetRealmName())
    return name .. "-" .. realm
end
function A.key(name) return A.lower(A.full(name)) end
function A.short(name)
    if A.regionalNames() then return regionalFull(name) or "?" end
    return A.str(name):match("^([^%-]+)") or "?"
end
function A.resolve(name)
    name = A.str(name)
    if name == "" then return nil end
    if A.regionalNames() then
        local key=A.key(name)
        -- Never map a given name alone to another character with a surname.
        if key~="" and (key==A.me or A.roster[key]) then return key end
        return nil
    end
    if name:find("-",1,true) then
        local key = A.key(name)
        if A.roster[key] or key == A.me then return key end
        return nil
    end
    return A.shortNames[A.lower(name)] or (A.key(name) == A.me and A.me)
end
function A.display(key)
    return A.roster[key] and A.roster[key].name or (A.scope and A.scope.profiles[key] and A.scope.profiles[key].name) or A.short(key)
end
function A.note(msg)
    A.status = msg
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd8bd80Agartha Hall|r  " .. msg) end
    if A.refresh then A.refresh() end
end
function A.changed()
    if A.refresh then A.refresh() end
end
function A.on(event, fn)
    A.handlers[event] = A.handlers[event] or {}
    table.insert(A.handlers[event], fn)
end
function A.initDB()
    if type(AgarthaHallDB) ~= "table" then AgarthaHallDB = {} end
    local db = AgarthaHallDB
    db.guilds = type(db.guilds) == "table" and db.guilds or {}
    db.settings = type(db.settings) == "table" and db.settings or {}
    local defaults = {alerts=true, busy=false, guildChat=true, role="Any", available=true, minimap=true, minimapAngle=225, workOrderAlerts=true, workOrderSound=true, workOrderPosition="topLeft"}
    for k,v in pairs(defaults) do if db.settings[k] == nil then db.settings[k] = v end end
    A.db = db
    A.settings = db.settings
end
-- Repair caches written by earlier builds before sharing them. Only identical
-- normalized full names collide. Recipes merge per profession using the newest
-- snapshot; distinct request IDs survive and a closed request stays closed.
function A.migrateRegionalIdentity(scope)
    if not scope or not A.regionalNames() then return end
    local function newer(old,value)
        if not old then return value end
        if (tonumber(value.stamp) or 0)>(tonumber(old.stamp) or 0) then return value end
        return old
    end
    local function byOwner(source,merge)
        if type(source)~="table" then return {} end
        local keys,result={},{}
        for key in pairs(source) do if type(key)=="string" then keys[#keys+1]=key else result[key]=source[key] end end
        -- Process already-normalized keys first so equal timestamps are stable.
        table.sort(keys,function(a,b)
            local ac,bc=A.key(a)==a,A.key(b)==b
            if ac~=bc then return ac end
            return a<b
        end)
        for _,oldKey in ipairs(keys) do
            local value=source[oldKey]
            local key=A.key(oldKey)
            if key=="" or type(value)~="table" then result[oldKey]=value
            else result[key]=merge(result[key],value,key) end
        end
        return result
    end
    scope.profiles=byOwner(scope.profiles,function(old,value,key)
        local best=newer(old,value)
        local display=A.full(best.name)
        best.name=display and A.key(display)==key and display or A.full(key) or key
        return best
    end)
    scope.characters=byOwner(scope.characters,newer)
    scope.recipes=byOwner(scope.recipes,function(old,value)
        old=old or {}
        for id,book in pairs(value) do
            local k=tostring(id)
            if type(book)=="table" then old[k]=newer(old[k],book)
            elseif old[k]==nil then old[k]=book end
        end
        return old
    end)
    scope.characterManual=byOwner(scope.characterManual,function(old,value)
        old=old or {}
        local oldGearStamp=tonumber(old.gearStamp) or 0
        for k,v in pairs(value) do if old[k]==nil then old[k]=v end end
        if (tonumber(value.gearStamp) or 0)>oldGearStamp then
            old.gs=value.gs;old.gearSource=value.gearSource;old.gearStamp=value.gearStamp
        end
        return old
    end)
    local requests={}
    for oldKey,r in pairs(scope.endgameRequests or scope.requests or {}) do
        if type(r)=="table" and type(r.id)=="string" then
            local owner=A.key(r.owner)
            if owner~="" then
                local key=owner..":"..r.id
                local old=requests[key]
                r.owner=owner
                if not old or (r.state=="closed" and old.state~="closed") or
                    (r.state==old.state and (tonumber(r.updated) or 0)>(tonumber(old.updated) or 0)) then
                    requests[key]=r
                end
            else requests[oldKey]=r end
        else requests[oldKey]=r end
    end
    scope.endgameRequests=requests
    scope.requests=requests
end
function A.playerLevel() return A.num(A.safe(UnitLevel,"player")) end
function A.isGuildMaster()
    local guild,_,rankIndex=A.safe(GetGuildInfo,"player")
    return A.clean(guild,100)~="" and A.num(rankIndex)==0
end
function A.enabled()
    local level=A.playerLevel()
    return level==60 or (level~=nil and level>=1 and level<60 and A.isGuildMaster())
end
-- Clear the session, not SavedVariables, if early access is revoked.
function A.clearGuildSession()
    A.scope=nil;A.guildKey=nil;A.guild=nil;A.roster={};A.shortNames={};A.listings={}
    if A.resetSync then A.resetSync() end
end
function A.loadGuild()
    if not A.enabled() then return false end
    local n,r
    if UnitFullName then n,r = A.safe(UnitFullName,"player") end
    if A.str(n)=="" then n,r=A.safe(UnitName,"player") end
    A.playerName = A.full(n,A.str(r)~="" and r or nil)
    A.me = A.key(A.playerName)
    if A.me=="" then return false end
    local guild, _, _, guildRealm = A.safe(GetGuildInfo,"player")
    guild = A.clean(guild,100)
    if guild == "" then
        -- A nil guild name during login is not evidence of leaving.
        if IsInGuild and A.safe(IsInGuild) then return false end
        if A.scope then A.clearGuildSession() end
        return false
    end
    local key = A.lower(guild) .. "@" .. A.realm(A.str(guildRealm) ~= "" and guildRealm or (GetNormalizedRealmName and A.safe(GetNormalizedRealmName)) or GetRealmName())
    if A.guildKey ~= key then
        A.guildKey = key
        A.listings = {}
        A.roster = {}
        A.shortNames = {}
        if A.resetSync then A.resetSync() end
        A.db.guilds[key] = A.db.guilds[key] or {profiles={}, recipes={}, requests={}}
        A.scope = A.db.guilds[key]
        A.scope.profiles = A.scope.profiles or {}
        A.scope.characters = A.scope.characters or {}
        A.scope.recipes = A.scope.recipes or {}
        A.scope.workOrders = A.scope.workOrders or {}
        if not A.scope.endgameRequests and A.scope.requests then A.scope.legacyRequests=A.scope.requests end
        A.scope.endgameRequests = A.scope.endgameRequests or {}
        A.scope.requests = A.scope.endgameRequests
        A.migrateRegionalIdentity(A.scope)
    end
    A.guild = guild
    A.updateRoster()
    return true
end
function A.updateRoster()
    if not A.scope then return end
    local count = A.num(A.safe(GetNumGuildMembers)) or 0
    if count <= 0 then return end
    local roster, shortNames = {}, {}
    for i=1,math.min(count,2000) do
        local name,rank,rankIndex,level,class,zone,_,_,online,_,classFile = A.safe(GetGuildRosterInfo,i)
        name = A.str(name)
        if name ~= "" then
            local full = A.full(name)
            local key = A.key(full)
            roster[key] = {name=full,rank=A.clean(rank,48),rankIndex=A.num(rankIndex),level=A.num(level),class=A.clean(class,40),zone=A.clean(zone,64),online=A.public(online) and (online == true or online == 1),classFile=A.str(classFile)}
            local short = A.lower(A.short(full))
            if shortNames[short] == nil then shortNames[short] = key elseif shortNames[short] ~= key then shortNames[short] = false end
        end
    end
    if next(roster) then A.roster, A.shortNames = roster,shortNames end
end
function A.requestRoster()
    if C_GuildInfo and C_GuildInfo.GuildRoster then A.safe(C_GuildInfo.GuildRoster)
    elseif GuildRoster then A.safe(GuildRoster) end
end
function A.whisper(name, initial)
    if not name or name == "" or A.key(name) == A.me then return end
    if A.regionalNames() then name=A.full(name) end
    if name and ChatFrame_OpenChat then ChatFrame_OpenChat("/w " .. name .. " " .. (initial or "")) end
end
-- Wire format: tab and newlines delimit fields/records. Percent-escape them.
function A.pack(...)
    local fields = {...}
    for i=1,#fields do
        fields[i] = tostring(fields[i]):gsub("%%","%%25"):gsub("\t","%%09"):gsub("\n","%%0A"):gsub("\r","%%0D")
    end
    return table.concat(fields,"\t")
end
function A.unpack(s)
    local out = {}
    for f in (s.."\t"):gmatch("(.-)\t") do
        out[#out+1] = f:gsub("%%(%x%x)",function(h) return string.char(tonumber(h,16)) end)
    end
    return out
end
function A.lines(s)
    local out={}
    for line in (s.."\n"):gmatch("(.-)\n") do out[#out+1]=line end
    return out
end
function A.level60Member(key)
    if key==A.me then return A.playerLevel()==60 end
    local r=A.roster[key]
    return r~=nil and r.level==60
end
function A.member(key)
    if not A.enabled() then return false end
    if key==A.me then return true end
    local r=A.roster[key]
    return r~=nil and (r.level==60 or (r.level~=nil and r.level>=1 and r.level<60 and r.rankIndex==0))
end
