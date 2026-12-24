local _, A = ...

-- A small, self-contained launcher. No minimap library dependency.
local TEXTURE="Interface\\AddOns\\AgarthaHall\\Media\\minimap"
local DEFAULT_ANGLE=225
local button,dragging,lastDrag
local function validNumber(v)
    local n=A.num(v)
    if n and n==n and math.abs(n)<1000000 then return n end
end
local function angle()
    return (validNumber(A.settings and A.settings.minimapAngle) or DEFAULT_ANGLE)%360
end
local function shapeRadius(c,s)
    local width=validNumber(A.safe(Minimap.GetWidth,Minimap)) or 140
    local height=validNumber(A.safe(Minimap.GetHeight,Minimap)) or width
    -- Default round minimap. Also support a plain square minimap from common map addons.
    local shape=A.str(A.safe(GetMinimapShape))
    local factor=1
    if shape=="SQUARE" then factor=1/math.max(math.abs(c),math.abs(s),.01) end
    return math.max(15,width/2-2)*c*factor,math.max(15,height/2-2)*s*factor
end
local function position()
    if not button or not Minimap or not A.settings then return end
    local radians=math.rad(angle())
    local x,y=shapeRadius(math.cos(radians),math.sin(radians))
    button:ClearAllPoints()
    button:SetPoint("CENTER",Minimap,"CENTER",x,y)
end
local function atan2(y,x)
    if math.atan2 then return math.atan2(y,x) end
    -- Lua 5.1-compatible quadrant fallback.
    if x>0 then return math.atan(y/x) end
    if x<0 then return math.atan(y/x)+(y>=0 and math.pi or -math.pi) end
    if y>0 then return math.pi/2 end
    if y<0 then return -math.pi/2 end
    return 0
end
local function moveToCursor()
    if not dragging or not Minimap or not A.settings then return end
    local cx,cy=A.safe(Minimap.GetCenter,Minimap)
    local mx,my=A.safe(GetCursorPosition)
    local scale=validNumber(A.safe(Minimap.GetEffectiveScale,Minimap))
    cx,cy,mx,my=validNumber(cx),validNumber(cy),validNumber(mx),validNumber(my)
    if not cx or not cy or not mx or not my or not scale or scale<=0 then return end
    local x,y=mx/scale-cx,my/scale-cy
    if x*x+y*y<4 then return end
    A.settings.minimapAngle=math.deg(atan2(y,x))%360
    position()
end
local function stopDrag()
    if not button then return end
    if dragging then lastDrag=A.clock() end
    dragging=false
    button:SetScript("OnUpdate",nil)
end
local function create()
    if button or not Minimap then return end
    button=CreateFrame("Button","AgarthaHallMinimapButton",Minimap)
    button:SetSize(34,34)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((validNumber(A.safe(Minimap.GetFrameLevel,Minimap)) or 1)+10)
    button:SetNormalTexture(TEXTURE)
    local highlight=button:CreateTexture(nil,"HIGHLIGHT")
    highlight:SetAllPoints(button)
    highlight:SetTexture(TEXTURE)
    highlight:SetBlendMode("ADD")
    highlight:SetAlpha(.23)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick",function()
        if dragging or (lastDrag and A.clock()-lastDrag<.2) then return end
        if A.enabled() and A.toggle then A.toggle() end
    end)
    button:SetScript("OnDragStart",function()
        if not A.enabled() then return end
        if GameTooltip then GameTooltip:Hide() end
        dragging=true
        button:SetScript("OnUpdate",moveToCursor)
        moveToCursor()
    end)
    button:SetScript("OnDragStop",function() moveToCursor();stopDrag() end)
    button:SetScript("OnHide",stopDrag)
    button:SetScript("OnEnter",function(self)
        if dragging or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:AddLine("Agartha Hall",.88,.79,.55)
        GameTooltip:AddLine("Click to open / close headquarters.",.88,.92,.87)
        GameTooltip:AddLine("Drag to reposition.",.65,.74,.69)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    -- Re-anchor when a minimap skin or UI scaling changes the map size.
    if Minimap.HookScript then A.safe(Minimap.HookScript,Minimap,"OnSizeChanged",position) end
end
function A.updateMinimap()
    if not A.settings then return end
    if not A.enabled() or not A.settings.minimap then
        if button then button:Hide() end
        return
    end
    if not Minimap then return end
    create()
    if button then position();button:Show() end
end
function A.resetMinimap()
    if not A.settings then return end
    A.settings.minimapAngle=DEFAULT_ANGLE
    A.settings.minimap=true
    A.updateMinimap()
end
A.on("PLAYER_ENTERING_WORLD",function() A.updateMinimap() end)
A.on("UI_SCALE_CHANGED",function() A.updateMinimap() end)
