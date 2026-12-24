local _, A = ...
-- Public advertisements are deliberately user-confirmed, never sent by a timer.
A.recruitTemplates={{id="raids",label="Build the raid roster"},{id="community",label="Endgame guild community"},{id="progression",label="Attunements & professions"}}
A.recruitRoles={{id="all",label="All roles"},{id="tank",label="Tanks"},{id="heal",label="Healers"},{id="dps",label="DPS"},{id="tankheal",label="Tanks & healers"}}
A.recruitChannels={{id="trade",label="Trade"},{id="general",label="General"}}
A.recruitCooldown=120
local function yes(fn)
    local value=A.safe(fn)
    return A.public(value) and (value==true or value==1)
end
function A.canRecruit()
    if not A.scope or not A.enabled() then return false end
    local guild,rank,rankIndex=A.safe(GetGuildInfo,"player")
    if A.lower(guild)~=A.lower(A.guild) or A.str(guild)=="" then return false end
    rankIndex=A.num(rankIndex)
    if rankIndex==0 then return true end
    -- Officer recruitment uses the guild's own rank permissions. A high officer
    -- rank is supported even when officer-note APIs are absent on a client.
    local invite=yes(CanGuildInvite) or yes(C_GuildInfo and C_GuildInfo.CanInvite)
    if not invite then return false end
    return rankIndex==1 or yes(CanGuildPromote) or yes(CanEditOfficerNote) or yes(CanViewOfficerNote)
end
local function prefs()
    if not A.scope then return end
    A.scope.recruitment=A.scope.recruitment or {}
    return A.scope.recruitment
end
local function channelBase(kind)
    if kind=="trade" then return "Trade" end
    if kind=="general" then return "General" end
end
local function channelNameMatches(name,base)
    name=A.lower(name);base=A.lower(base)
    return name==base or name:match("^"..base.."%s*%-%s*")~=nil
end
function A.recruitChannel(kind)
    local base=channelBase(kind)
    if not base then return end
    if GetChannelList then
        local list=A.safe(function() return {GetChannelList()} end)
        if type(list)=="table" then
            for i=1,#list,3 do
                local id,name,disabled=A.num(list[i]),A.str(list[i+1]),list[i+2]
                if id and id>0 and id==math.floor(id) and channelNameMatches(name,base) and A.public(disabled) and disabled~=true and disabled~=1 then return id,name end
            end
        end
    end
    -- Fallback only if the list API is absent. Never hardcode a channel id.
    if not GetChannelList and GetChannelName then
        local id,name=A.safe(GetChannelName,base);id=A.num(id)
        if id and id>0 and id==math.floor(id) and channelNameMatches(name,base) then return id,A.str(name) end
    end
end
function A.tradeChannel() return A.recruitChannel("trade") end
-- Recognize unchanged v0.5.0 presets so we can refresh them without overwriting custom ads.
local function oldRecruitTemplate(template,role)
    local guild=A.clean(A.guild,100)
    if guild=="" then return "" end
    local roles={all="players of all roles",tank="tanks",heal="healers",dps="DPS",tankheal="tanks and healers"}
    local audience=roles[role] or roles.all
    local intro="<"..guild.."> Horde guild recruiting active level 60 "..audience..". "
    local body
    if template=="community" then
        body="Building a friendly endgame community for dungeons, attunements, professions and future raids. Whisper for info!"
    elseif template=="progression" then
        body="Coordinate Tier 0.5 and Onyxia attunements, guild dungeon runs, recipes and crafting work orders. Whisper for info!"
    else
        body="Building our raid roster and helping members prepare for endgame. Guild dungeon runs, attunements and professions. Whisper for info!"
    end
    return A.clean(intro..body,255)
end
function A.recruitTemplate(template,role)
    local guild=A.clean(A.guild,100)
    if guild=="" then return "" end
    local priority={all="All roles welcome.",tank="All welcome; especially tanks.",heal="All welcome; especially healers.",dps="All welcome; especially DPS.",tankheal="All welcome; especially tanks and healers."}
    local intro="<"..guild.."> Horde guild welcoming players working toward 60 and fresh 60s! "
    local body
    if template=="community" then
        body="Grow with us through dungeons, professions and future raids."
    elseif template=="progression" then
        body="Get ready for endgame with dungeon groups, Onyxia attunements, Tier 0.5 and professions."
    else
        body="Let's get raid-ready together with dungeon runs, attunements and Tier 0.5."
    end
    local tail=" "..(priority[role] or priority.all).." Whisper for info!"
    return A.clean(intro..body,255-#tail)..tail
end
function A.recruitPreferences()
    local p=prefs() or {}
    local template,role=p.template or "raids",p.role or "all"
    -- A custom advertisement stays exactly as the officer wrote it.
    if p.draft then
        local unchanged=false
        for _,t in ipairs(A.recruitTemplates) do
            for _,r in ipairs(A.recruitRoles) do
                if p.draft==oldRecruitTemplate(t.id,r.id) then unchanged=true;break end
            end
            if unchanged then break end
        end
        if unchanged then p.draft=A.recruitTemplate(template,role) end
    end
    local selected=p.channel
    if not channelBase(selected) then
        selected=A.recruitChannel("trade") and "trade" or (A.recruitChannel("general") and "general" or "trade")
    end
    return template,role,p.draft or A.recruitTemplate(template,role),selected
end
function A.saveRecruitDraft(template,role,draft,kind)
    if not A.canRecruit() then return end
    local p=prefs();if not p then return end
    p.template=template;p.role=role;p.draft=A.str(draft)
    if channelBase(kind) then p.channel=kind end
end
function A.recruitRemaining()
    local p=prefs();local last=p and tonumber(p.lastPrepared) or 0
    return math.max(0,math.min(A.recruitCooldown,A.recruitCooldown-(A.now()-(last or 0))))
end
function A.prepareRecruitment(draft,kind)
    if not A.canRecruit() then return false,"Recruitment requires guild master or officer permissions." end
    local p=prefs()
    kind=kind or "trade"
    local base=channelBase(kind)
    if not base then return false,"Choose Trade or General chat." end
    local message=A.clean(draft,1000)
    if message=="" then return false,"Enter a recruitment message." end
    if #message>255 then return false,"Keep the advertisement within 255 bytes." end
    -- Do not prepare advertisements without the actual guild name.
    if not A.lower(message):find(A.lower(A.guild),1,true) then return false,"Include your guild name in the advertisement." end
    local wait=A.recruitRemaining()
    if wait>0 then return false,"Wait "..wait.."s before preparing another advertisement." end
    local id=A.recruitChannel(kind)
    if not id then
        return false,base=="Trade" and "Trade chat is unavailable. Join Trade in a capital city or select General." or "General chat is unavailable. Join the zone General channel or select Trade."
    end
    if type(ChatFrame_OpenChat)~="function" then return false,"Chat input is unavailable on this client." end
    local ok=pcall(ChatFrame_OpenChat,"/"..id.." "..message)
    if not ok then return false,"Could not open "..base.." chat." end
    p.lastPrepared=A.now();p.channel=kind
    return true,"Draft in "..base.." chat. Review it and press Enter to send."
end
