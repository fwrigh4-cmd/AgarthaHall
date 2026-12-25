local _, A = ...
local frame=CreateFrame("Frame")
local ready=false
local startup, tick=0,0
A.on("PLAYER_LOGIN",function()
    A.initDB();A.setupSync();A.updateMinimap()
    ready=true
    if A.enabled() then
        A.loadGuild(); A.requestRoster();startup=A.clock()+4
        A.note("Loaded. Type /ah to open the guild hall.")
    end
end)
A.on("GUILD_ROSTER_UPDATE",function()
    if ready and A.enabled() then A.loadGuild();A.changed() end
end)
A.on("PLAYER_GUILD_UPDATE",function()
    if not ready or not A.enabled() then return end
    local old=A.guildKey
    A.loadGuild();A.requestRoster()
    if old~=A.guildKey then startup=A.clock()+4 end
    A.changed()
end)
A.on("PLAYER_LEVEL_UP",function(level)
    if ready and A.num(level)==60 then startup=A.clock()+4;A.note("Level 60 reached — Agartha Hall unlocked.") end
end)
for event in pairs(A.handlers) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,...)
    for _,fn in ipairs(A.handlers[event] or {}) do
        local ok,err=pcall(fn,...)
        if not ok then
            -- Restricted/secret values and not-yet-ready UI data must not disrupt gameplay.
            A.lastError=event..": "..tostring(err)
        end
    end
end)
frame:SetScript("OnUpdate",function(_,elapsed)
    if not ready then return end
    tick=tick+elapsed
    if tick<.3 then return end
    tick=0
    if startup>0 and A.clock()>startup then
        startup=0
        A.updateMinimap()
        if A.loadGuild() then A.hello(false);A.shareOwn()
        elseif A.enabled() and IsInGuild and A.safe(IsInGuild) then startup=A.clock()+5 end
    end
    A.characterTick()
    A.syncTick()
    A.workOrderAlertTick()
end)
SLASH_AGARTHAHALL1="/ah"
SLASH_AGARTHAHALL2="/agartha"
SlashCmdList.AGARTHAHALL=function(msg)
    if not ready then return end
    local cmd=A.lower(msg):match("^%s*(.-)%s*$")
    if not A.enabled() then return A.note("Agartha Hall unlocks at level 60.") end
    if cmd=="import" then A.importRecipes()
    elseif cmd=="sync" then A.syncNow()
    elseif cmd=="demo" then A.demo()
    elseif cmd=="demo order" or cmd=="test order" then A.demoWorkOrderAlert()
    elseif cmd=="order reset" then A.setWorkOrderPosition("topLeft",true);A.note("Work order alert position reset.")
    elseif cmd=="order top left" then A.setWorkOrderPosition("topLeft");A.note("Work order alerts: top left.")
    elseif cmd=="order bottom right" then A.setWorkOrderPosition("bottomRight");A.note("Work order alerts: bottom right.")
    elseif cmd=="minimap" then
        A.settings.minimap=not A.settings.minimap;A.updateMinimap()
        A.note(A.settings.minimap and "Minimap launcher shown." or "Minimap launcher hidden; use /ah minimap to show it.")
    elseif cmd=="minimap reset" then A.resetMinimap();A.note("Minimap launcher reset.")
    elseif cmd=="status" then
        local version,build,_,toc=A.safe(GetBuildInfo)
        A.note("Client "..tostring(version).." ("..tostring(toc).."); sync "..(A.syncAvailable and "available" or "unavailable").."; queued "..A.queueCount().."; roster "..tostring(A.safe(GetNumGuildMembers) or 0)..".")
        if A.lastError then A.note("Last handled event issue: "..A.clean(A.lastError,200)) end
    elseif cmd=="recipes" then A.open("Recipes")
    elseif cmd=="orders" then A.open("Work Orders")
    elseif cmd=="recruit" then if A.canRecruit() then A.open("Recruitment") else A.note("Recruitment requires guild master or authorized officer rank.") end
    elseif cmd=="lfg" then A.open("Guild LFG")
    elseif cmd=="help" then A.note("/ah • /ah recipes • /ah recruit /ah import • /ah lfg • /ah sync • /ah demo • /ah minimap • /ah minimap reset • /ah status")
    else A.toggle() end
end
