local _, A = ...
local C={bg={.075,.12,.105,1},panel={.125,.195,.165,1},hover={.17,.25,.205,1},line={.26,.33,.28,1},gold={.88,.79,.55,1},text={.88,.92,.87,1},muted={.65,.74,.69,1},green={.35,.83,.55,1},chip={.11,.27,.17,1},red={.9,.5,.44,1}}
local MEDIA="Interface\\AddOns\\AgarthaHall\\Media\\"
local F, heading, subtitle, status, home, detail, search, primary, secondary, pager, prev, nextBtn, empty, settingsPanel, form, popup
local workOrderPopup, workOrderPositionDropdown, refreshWorkOrderPosition
local homeRows, detailRows, settingButtons={}, {}, {}
local current="Home"
local page,closed,dungeonFilter=1,false,""
local nav,openProfile,profileWindow,updateProfile
local openRecipe,recipeWindow,updateRecipeWindow
local openContract,contractWindow,updateContractWindow
local openOrder,orderForm,viewOrder,orderView,updateOrderView
local menuOwner,menuFrame,filterDropdown,rosterDropdown
local rosterFilter=""
local professionFilter=""
local detailList,professionTabsPanel,professionMore
local professionTabButtons={}
local refreshProfessionTabs
local recruitButton,recruitPanel,updateRecruitment
local function tint(fs,c) fs:SetTextColor(unpack(c)) end
-- A single type system across the whole hall; the guild wordmark retains its fantasy face.
local function font(fs,size,style)
    if not fs.SetFont then return end
    local face
    if style=="brand" then face="Fonts\\FRIZQT__.TTF"
    elseif style=="bold" or (not style and size>=16) then face=MEDIA.."FiraSans Bold.ttf"
    elseif style=="medium" then face=MEDIA.."FiraSans Medium.ttf"
    else face=MEDIA.."FiraSans Regular.ttf" end
    local ok,applied=pcall(fs.SetFont,fs,face,size,"")
    if not ok or applied==false then A.safe(fs.SetFont,fs,"Fonts\\ARIALN.TTF",size,"") end
    if fs.SetShadowOffset and style~="brand" then fs:SetShadowOffset(0,0) end
end
-- Soft edges: single custom quarter-circle texture + three solid strips, no heavy outlines.
local function rounded(f,color,r)
    r=r or 7
    local t=f:CreateTexture(nil,"BACKGROUND")
    t:SetTexture("Interface\\Buttons\\WHITE8X8");t:SetPoint("TOPLEFT",f,"TOPLEFT",r,0);t:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-r,0);t:SetVertexColor(unpack(color))
    local left=f:CreateTexture(nil,"BACKGROUND");left:SetTexture("Interface\\Buttons\\WHITE8X8");left:SetPoint("TOPLEFT",0,-r);left:SetPoint("BOTTOMLEFT",0,r);left:SetWidth(r);left:SetVertexColor(unpack(color))
    local right=f:CreateTexture(nil,"BACKGROUND");right:SetTexture("Interface\\Buttons\\WHITE8X8");right:SetPoint("TOPRIGHT",0,-r);right:SetPoint("BOTTOMRIGHT",0,r);right:SetWidth(r);right:SetVertexColor(unpack(color))
    local parts={t,left,right}
    for _,v in ipairs({{"TOPLEFT",0,1,0,1},{"TOPRIGHT",1,0,0,1},{"BOTTOMLEFT",0,1,1,0},{"BOTTOMRIGHT",1,0,1,0}}) do
        local q=f:CreateTexture(nil,"BACKGROUND");q:SetTexture(MEDIA.."corner");q:SetSize(r,r);q:SetPoint(v[1]);q:SetTexCoord(v[2],v[3],v[4],v[5]);q:SetVertexColor(unpack(color));parts[#parts+1]=q
    end
    f.ahParts=parts
end
local function colorFrame(f,c)
    for _,t in ipairs(f.ahParts or {}) do t:SetVertexColor(unpack(c)) end
end
local function frame(parent,w,h,x,y,color)
    local f=CreateFrame("Frame",nil,parent)
    f:SetSize(w,h);f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    if color then rounded(f,color,7) end
    return f
end
local function label(parent,txt,size,color,x,y,w)
    local s=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    font(s,size);s:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);s:SetJustifyH("LEFT");s:SetJustifyV("TOP");s:SetText(txt or "");tint(s,color or C.text)
    if w then s:SetWidth(w) end
    return s
end
local function icon(parent,name,size,point,x,y,color)
    local t=parent:CreateTexture(nil,"ARTWORK");t:SetTexture(MEDIA..name);t:SetSize(size,size);t:SetPoint(point,parent,point,x or 0,y or 0);t:SetVertexColor(unpack(color or C.gold));return t
end
local function button(parent,txt,w,h,x,y,fn,base)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(w,h);b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);rounded(b,base or C.panel,6)
    local s=label(b,txt,14,C.gold,0,0,w-8);font(s,14,"medium");s:ClearAllPoints();s:SetPoint("CENTER");s:SetJustifyH("CENTER")
    b.caption=s
    b:SetScript("OnEnter",function(self) colorFrame(self,C.hover) end)
    b:SetScript("OnLeave",function(self) colorFrame(self,base or C.panel) end)
    b:SetScript("OnClick",fn or function() end)
    function b:Text(v) self.caption:SetText(v) end
    return b
end
local function input(parent,w,h,x,y,placeholder)
    local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate")
    e:SetSize(w,h);e:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y);e:SetAutoFocus(false);e:SetFontObject("ChatFontNormal");font(e,14);e:SetTextInsets(8,8,0,0);e:SetMaxLetters(300)
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
    if placeholder then
        local hint=label(e,placeholder,13,C.muted,8,-7,w-15)
        e:SetScript("OnTextChanged",function(self) hint:SetShown(self:GetText()=="") end)
    end
    return e
end
local function line(parent,x,y,w)
    local t=parent:CreateTexture(nil,"ARTWORK");t:SetPoint("TOPLEFT",x,y);t:SetSize(w,1);t:SetColorTexture(unpack(C.line))
end
local function root(w,h)
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetSize(w,h);f:SetFrameStrata("DIALOG");f:SetClampedToScreen(true);f:EnableMouse(true);rounded(f,C.bg,9)
    return f
end
local function hideMenu()
    if menuFrame then menuFrame:Hide() end
    menuOwner=nil
end
local function dropdown(parent,w,x,y,onSelect)
    local b
    b=button(parent,"Select...",w,32,x,y,function()
        if menuOwner==b then hideMenu();return end
        hideMenu();menuOwner=b
        if not menuFrame then
            menuFrame=root(300,302);menuFrame:SetFrameStrata("TOOLTIP")
            menuFrame.items={}
            for i=1,7 do
                local slot=i
                menuFrame.items[i]=button(menuFrame,"",280,32,10,-8-(i-1)*35,function()
                    local owner=menuOwner
                    local option=owner and owner.options[(owner.menuPage-1)*7+slot]
                    if option then hideMenu();owner:Select(option.id,true) end
                end)
            end
            menuFrame.back=button(menuFrame,"Previous",90,28,10,-260,function() if menuOwner then menuOwner.menuPage=math.max(1,menuOwner.menuPage-1);menuFrame:Refresh() end end)
            menuFrame.forward=button(menuFrame,"Next",90,28,200,-260,function()
                if menuOwner then menuOwner.menuPage=math.min(math.max(1,math.ceil(#menuOwner.options/7)),menuOwner.menuPage+1);menuFrame:Refresh() end
            end)
            function menuFrame:Refresh()
                local owner=menuOwner;if not owner then self:Hide();return end
                local count=#owner.options
                local w=math.max(300,owner:GetWidth())
                self:SetWidth(w);self:SetHeight(count>7 and 302 or math.max(48,count*35+12))
                for i,slot in ipairs(self.items) do
                    local option=owner.options[(owner.menuPage-1)*7+i]
                    slot:SetWidth(w-20);slot.caption:SetWidth(w-28)
                    slot:SetShown(option~=nil)
                    if option then slot:Text(option.label) end
                end
                self.back:SetShown(count>7);self.forward:SetShown(count>7)
            end
        end
        b.menuPage=1;menuFrame:ClearAllPoints();menuFrame:SetPoint("TOPLEFT",b,"BOTTOMLEFT",0,-3)
        -- Anchor above lower controls where necessary; clamp independently of the main window.
        menuFrame:Refresh();menuFrame:Show()
    end)
    b.caption:SetJustifyH("LEFT");b.caption:ClearAllPoints();b.caption:SetPoint("LEFT",12,0);b.caption:SetWidth(w-34)
    label(b,"▼",12,C.gold,w-23,-9,18)
    b.options={}
    function b:Select(id,notify)
        for _,option in ipairs(self.options) do
            if option.id==id then self.value=id;self:Text(option.label);if notify and onSelect then onSelect(id) end;return end
        end
        self.value=nil;self:Text("Select...")
    end
    function b:Options(options,selected)
        self.options=options or {}
        if selected==false then self:Select(nil,false)
        else self:Select(selected or (self.options[1] and self.options[1].id),false) end
    end
    return b
end
local function age(stamp)
    local n=math.max(0,A.now()-(stamp or 0))
    if n<60 then return "just now" elseif n<3600 then return math.floor(n/60).."m ago" elseif n<86400 then return math.floor(n/3600).."h ago" end
    return math.floor(n/86400).."d ago"
end
local function row(parent,i,h)
    local f=frame(parent,716,h,0,-(i-1)*(h+8),C.panel)
    f.title=label(f,"",15,C.gold,13,-9,545);font(f.title,15,"bold")
    f.desc=label(f,"",13,C.muted,13,-30,550)
    f.meta=label(f,"",13,C.muted,13,-47,550)
    for _,s in ipairs({f.title,f.desc,f.meta}) do if s.SetMaxLines then s:SetMaxLines(1) end;if s.SetWordWrap then s:SetWordWrap(false) end end
    f.action=button(f,"Offer help",116,28,587,-19,function() if f.fn then f.fn() end end,C.chip)
    tint(f.action.caption,C.green)
    f.extra=button(f,"Work order",106,28,471,-19,function() if f.extraFn then f.extraFn() end end,C.chip)
    tint(f.extra.caption,C.green);f.extra:Hide()
    -- Order cards replace the large action button with a price and a compact status chip.
    f.orderStyled=false;f.orderFn=false
    f.orderPrice=label(f,"",15,C.green,536,-15,167);f.orderPrice:SetJustifyH("RIGHT");font(f.orderPrice,15,"medium");f.orderPrice:Hide()
    f.orderChip=frame(f,64,20,639,-38,C.chip)
    f.orderChip:ClearAllPoints();f.orderChip:SetPoint("TOPRIGHT",f,"TOPRIGHT",-13,-38)
    f.orderStatus=label(f.orderChip,"",12,C.green,0,0,56)
    f.orderStatus:ClearAllPoints();f.orderStatus:SetPoint("CENTER");f.orderStatus:SetJustifyH("CENTER");f.orderStatus:SetJustifyV("MIDDLE");font(f.orderStatus,12,"medium")
    f.orderChip:Hide()
    f:EnableMouse(true)
    f:SetScript("OnEnter",function(self)
        if self.orderFn then colorFrame(self,C.hover) end
        if GameTooltip and self.fullTitle then
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:AddLine(self.fullTitle,1,.85,.6,true)
            GameTooltip:AddLine(self.fullDesc or "",.9,.9,.85,true)
            GameTooltip:AddLine(self.fullMeta or "",.65,.75,.7,true)
            if self.orderFn then GameTooltip:AddLine("Click to view work order",.35,.83,.55) end
            GameTooltip:Show()
        end
    end)
    f:SetScript("OnLeave",function(self) if self.orderFn then colorFrame(self,C.panel) end;if GameTooltip then GameTooltip:Hide() end end)
    f:SetScript("OnMouseUp",function(self,which)
        if which=="LeftButton" and self.orderFn then
            colorFrame(self,C.panel);if GameTooltip then GameTooltip:Hide() end;self.orderFn()
        end
    end)
    return f
end
local function fill(f,title,desc,meta,act,fn,isOrder)
    isOrder=isOrder==true
    f.orderStyled=isOrder
    f.title:SetWidth(isOrder and 515 or 550);f.desc:SetWidth(isOrder and 515 or 550);f.meta:SetWidth(isOrder and 515 or 550)
    f.orderFn=false;f.orderPrice:Hide();f.orderChip:Hide();colorFrame(f,C.panel)
    f.extra:Hide();f.extraFn=nil
    f.title:SetText(title);f.desc:SetText(desc);f.meta:SetText(meta or "");f.fullTitle=title;f.fullDesc=desc;f.fullMeta=meta;f.fn=fn
    f.action:SetShown(fn~=nil);if act then f.action:Text(act) end;f:Show()
end
local function requestFill(f,r)
    local own=r.owner==A.me
    local context=A.groupLabel(r.kind,r.group)
    local desc=(context~="" and context.."  ·  " or r.kind.."  ·  ")..(r.place~="" and r.place or (r.detail~="" and r.detail or "Guild assistance"))
    local meta=A.short(A.display(r.owner)).."  ·  "..r.role.."  ·  "..(r.state=="closed" and "Closed" or age(r.created))
    if r.detail~="" and r.place~="" then meta=meta.."  ·  "..r.detail end
    local action=r.state=="open" and (own and "Close" or "Offer help")
    fill(f,r.title,desc,meta,action,action and function()
        if own then A.closeRequest(r) else A.whisper(A.display(r.owner),"Hi! I can help with "..r.title..".") end
    end or nil)
end
local function requestGroupFill(f,group,includeClosed)
    local count=#group.requests
    if count==1 then requestFill(f,group.first);return end
    local r=group.first
    local context=A.groupLabel(r.kind,r.group)
    local place=#group.places>1 and "Multiple routes" or (group.places[1] or "Guild assistance")
    local roleText=group.openCount>0 and ("  ·  Needs "..table.concat(group.roles," / ")) or ""
    local desc=(context~="" and context.."  ·  " or "")..place..roleText
    local names={}
    for i=1,math.min(2,#group.members) do
        local owner=group.members[i]
        names[#names+1]=A.short(A.display(owner))..(owner==A.me and " (you)" or "")
    end
    local preview=table.concat(names,", ")..(#group.members>2 and " +"..(#group.members-2).." more" or "")
    local countText=group.openCount>0 and (#group.members..(#group.members==1 and " guildmate" or " guildmates")) or (group.closedCount.." closed")
    if group.closedCount>0 and group.openCount>0 then countText=countText.."  ·  "..group.closedCount.." closed" end
    fill(f,r.title,desc,countText.."  ·  "..preview,"Requests ("..count..")",function() openContract(group.key,includeClosed) end)
end
local function orderFill(f,o)
    local title=o.recipeName..(o.quantity>1 and " × "..o.quantity or "")
    local materials=o.materials=="requester" and "Materials provided" or (o.materials=="crafter" and "Crafter provides materials" or "Discuss materials")
    local desc=o.profession.." · "..materials
    local meta="Requested by "..A.display(o.owner)..(o.owner==A.me and " (you)" or "")
    local state=o.state=="open" and "Open" or (o.state=="completed" and "Completed" or "Cancelled")
    fill(f,title,desc,meta,nil,nil,true)
    -- Preserve the negotiated terms and target in the detail panel and tooltip.
    f.fullDesc=desc.." · "..A.workOfferText(o)
    f.fullMeta=meta.." · For: "..A.workTargetText(o).." · "..state
    if A.canCraftOrder(o) then f.fullMeta=f.fullMeta.." · You can craft" end
    if o.target~="" then
        f.meta:SetText(meta.." · For "..A.workTargetText(o))
    end
    f.orderPrice:SetText(o.offer=="" and "Negotiable" or o.offer.."g")
    tint(f.orderPrice,o.state=="cancelled" and C.muted or C.green)
    local chipWidth=o.state=="open" and 53 or 88
    f.orderChip:SetWidth(chipWidth);f.orderStatus:SetWidth(chipWidth-8)
    f.orderStatus:SetText(state)
    local chipColor=o.state=="open" and C.chip or (o.state=="completed" and {.16,.27,.22,1} or {.30,.18,.16,1})
    colorFrame(f.orderChip,chipColor)
    tint(f.orderStatus,o.state=="open" and C.green or (o.state=="completed" and C.muted or C.red))
    f.orderPrice:Show();f.orderChip:Show()
    f.orderFn=function() viewOrder(A.workOrderKey(o)) end
end
local specs={
    Requests={"Contract board","Level 60 guild assistance, organized by objective.","New request","Show closed"},
    Attunements={"Attunements","Onyxia and dungeon access requests.","New attunement","Show closed"},
    ["Tier 0.5"]={"Tier 0.5","Find guildmates working on your dungeon set upgrade.","New request","Show closed"},
    ["Work Orders"]={"Work orders","Guild crafting and enchantment requests. Click an order for details.","Browse recipes","Show closed"},
    Recipes={"Profession directory","One listing per recipe. Find the guildmates who can craft it.","Import recipes","Sync guild"},
    ["Guild LFG"]={"Guild LFG","Recent endgame listings from level 60 guildmates.","Refresh",""},
    Members={"Roster","Endgame guild progression, builds and availability.","Sync guild","My profile"},
    Recruitment={"Recruitment","Prepare guild advertisements in Trade or zone General chat.","",""},
    Settings={"Preferences","Configure guild and crafting alerts.","",""}
}
nav=function(which)
    if which=="Recruitment" and not A.canRecruit() then which="Home" end
    hideMenu();if form then form:Hide() end;if profileWindow then profileWindow:Hide() end;if recipeWindow then recipeWindow:Hide() end;if contractWindow then contractWindow:Hide() end;if orderForm then orderForm:Hide() end;if orderView then orderView:Hide() end
    current=which;page=1;closed=false;dungeonFilter="";rosterFilter="";professionFilter=""
    if filterDropdown then filterDropdown:Select("",false) end
    if rosterDropdown then rosterDropdown:Select("",false) end
    if search then search:SetText("") end
    A.refresh()
end
local roleChoices={{id="Any",label="Any role"},{id="Tank",label="Tank"},{id="Healer",label="Healer"},{id="DPS",label="DPS"}}
local function makeForm()
    form=root(590,510);form:SetPoint("CENTER",F,"CENTER");form:SetFrameLevel(F:GetFrameLevel()+20);form:Hide()
    label(form,"Post a guild request",23,C.gold,20,-17,540)
    label(form,"Request type",13,C.muted,20,-61)
    local kind,group,objective,title,role,notes,hint,glabel,olabel,tlabel,matchHint
    local function updateMatchHint()
        local id=objective and objective.value
        if not id or (kind.value~="Tier 0.5" and kind.value~="Attunement") then matchHint:SetText("");return end
        local count=A.sharedObjectiveCount(id,A.me)
        matchHint:SetText(count>0 and (count.." guildmate(s) already requested this objective — coordinate a run!") or "No other guild requests for this objective yet.")
    end
    local function refreshObjectives()
        if kind.value=="Attunement" or kind.value=="Tier 0.5" then
            objective:Options(A.objectives(kind.value,group.value,A.faction(),A.classFile()),false)
            local o=objective.value and A.objectiveIndex[objective.value]
            hint:SetText(o and (o.place..(o.hint~="" and "  ·  "..o.hint or "")) or "Select an objective.")
        else hint:SetText(kind.value=="Dungeon" and "Endgame dungeon request. Add specific loot or boss details below." or "Enter a specific request title.") end
        updateMatchHint()
    end
    local function refreshKinds()
        local k=kind.value
        local structured=k=="Attunement" or k=="Tier 0.5" or k=="Dungeon"
        local quest=k=="Attunement" or k=="Tier 0.5"
        group:SetShown(structured);glabel:SetShown(structured);objective:SetShown(quest);olabel:SetShown(quest);title:SetShown(not structured);tlabel:SetShown(not structured)
        if structured then
            glabel:SetText(k=="Dungeon" and "Dungeon" or (k=="Attunement" and "Attunement / dungeon key" or "Upgrade stage"))
            group:Options(A.groupOptions(k),k=="Attunement" and "onyxia" or false);refreshObjectives()
        else hint:SetText("Enter a specific request title.");updateMatchHint() end
        hideMenu()
    end
    kind=dropdown(form,550,20,-81,refreshKinds)
    local kinds={};for _,k in ipairs(A.requestKinds) do kinds[#kinds+1]={id=k,label=k} end
    kind:Options(kinds)
    glabel=label(form,"Activity",13,C.muted,20,-125)
    group=dropdown(form,550,20,-145,refreshObjectives)
    olabel=label(form,"Quest / objective",13,C.muted,20,-190)
    objective=dropdown(form,550,20,-210,function(id)
        local o=A.objectiveIndex[id];hint:SetText(o and (o.place..(o.hint~="" and "  ·  "..o.hint or "")) or "");updateMatchHint()
    end)
    tlabel=label(form,"Title",13,C.muted,20,-125)
    title=input(form,540,32,25,-145,"e.g. Enchant Weapon – Crusader");title:SetMaxLetters(100)
    hint=label(form,"",13,C.gold,20,-252,550)
    matchHint=label(form,"",13,C.green,20,-274,550)
    label(form,"Needed role",13,C.muted,20,-292)
    role=dropdown(form,230,20,-312);role:Options(roleChoices)
    label(form,"Notes / availability (optional)",13,C.muted,20,-357)
    notes=input(form,540,32,25,-377,"e.g. Available tonight after 8 PM")
    local msg=label(form,"",13,C.red,20,-420,550)
    button(form,"Cancel",116,34,20,-458,function() hideMenu();form:Hide() end)
    button(form,"Post request",160,34,410,-458,function()
        hideMenu()
        local ok,text=A.createRequest(kind.value,group.value or "",objective.value or "",title:GetText(),notes:GetText(),role.value)
        msg:SetText(text)
        if ok then form:Hide();A.note(text) end
    end,C.chip)
    function form:UpdateMatches() updateMatchHint() end
    function form:Reset(defaultKind)
        kind:Options(kinds,defaultKind or "Attunement");role:Options(roleChoices,"Any");title:SetText("");notes:SetText("");msg:SetText("");refreshKinds();self:Show()
    end
end
local function setting(parent,title,hint,key,y)
    label(parent,title,16,C.gold,13,y,530)
    label(parent,hint,13,C.muted,13,y-23,530)
    local b=button(parent,"",120,32,580,y-4,function()
        A.settings[key]=not A.settings[key];if key=="available" then A.shareProfile() elseif key=="minimap" and A.updateMinimap then A.updateMinimap() end;A.refresh()
    end);b.setting=key;return b
end
function A.syncNow()
    if not A.enabled() then return end
    if not A.scope then return A.note("Guild not loaded.") end
    A.requestRoster()
    if A.hello(true) then A.shareOwn();A.note("Guild sync requested. Transfers may take a minute.")
    else A.note("Sync unavailable or requested recently; try again in 20 seconds.") end
end
refreshProfessionTabs=function()
    if not professionTabsPanel then return end
    local tabs,extras=A.professionTabs()
    local selected=""
    for i,tab in ipairs(tabs) do
        local b=professionTabButtons[i]
        b.professionId=tab.id;b:Text(tab.label)
        local active=professionFilter==tab.id
        if active then selected=tab.id end
        colorFrame(b,active and C.chip or C.panel);tint(b.caption,active and C.green or C.gold)
    end
    local extraSelected
    for _,tab in ipairs(extras) do if tab.id==professionFilter then extraSelected=tab.id end end
    if professionFilter~="" and selected=="" and not extraSelected then professionFilter="";page=1;colorFrame(professionTabButtons[1],C.chip);tint(professionTabButtons[1].caption,C.green) end
    professionMore:SetShown(#extras>0)
    if #extras>0 then
        local choices={{id="",label="Other"}}
        for _,tab in ipairs(extras) do choices[#choices+1]=tab end
        professionMore:Options(choices,extraSelected or "")
        colorFrame(professionMore,extraSelected and C.chip or C.panel);tint(professionMore.caption,extraSelected and C.green or C.gold)
    end
end
function A.refresh()
    if not F or not status or not F:IsShown() then return end
    if not A.enabled() then A.closeForLockout();return end
    local canRecruit=A.canRecruit()
    if recruitButton then recruitButton:SetShown(canRecruit) end
    if current=="Recruitment" and not canRecruit then current="Home" end
    status:SetText((A.scope and A.guild or "Guild not loaded").."  ·  "..A.status)
    if form and form:IsShown() then form:UpdateMatches() end
    if profileWindow and profileWindow:IsShown() and updateProfile then updateProfile() end
    if recipeWindow and recipeWindow:IsShown() and updateRecipeWindow then updateRecipeWindow() end
    if contractWindow and contractWindow:IsShown() and updateContractWindow then updateContractWindow() end
    if orderView and orderView:IsShown() and updateOrderView then updateOrderView() end
    home:SetShown(current=="Home");detail:SetShown(current~="Home")
    if current=="Home" then
        local requests=A.requestGroups("",false)
        local orders=A.workOrderRows("",false)
        local orderCount=math.min(#orders,2)
        local requestCount=math.min(#requests,4-orderCount)
        orderCount=math.min(#orders,4-requestCount)
        for i,row in ipairs(homeRows) do
            if i<=requestCount then requestGroupFill(row,requests[i],false)
            elseif i<=requestCount+orderCount then orderFill(row,orders[i-requestCount])
            else row:Hide() end
        end
        empty:SetShown(#requests==0 and #orders==0)
        return
    end
    local spec=specs[current];heading:SetText(spec[1])
    subtitle:SetText(spec[2])
    local requestTab=current=="Requests" or current=="Attunements" or current=="Tier 0.5"
    primary:SetShown(spec[3]~="");primary:Text(spec[3]);secondary:SetShown(spec[4]~="");secondary:Text((requestTab or current=="Work Orders") and (closed and "Open only" or "Show closed") or spec[4])
    filterDropdown:SetShown(requestTab);rosterDropdown:SetShown(current=="Members");search:SetShown(current~="Settings" and current~="Recruitment")
    settingsPanel:SetShown(current=="Settings");recruitPanel:SetShown(current=="Recruitment")
    local recipesTab=current=="Recipes"
    professionTabsPanel:SetShown(recipesTab)
    detailList:ClearAllPoints();detailList:SetPoint("TOPLEFT",detail,"TOPLEFT",0,recipesTab and -164 or -97)
    if recipesTab then refreshProfessionTabs() end
    for _,r in ipairs(detailRows) do r:Hide() end
    prev:SetShown(current~="Settings" and current~="Recruitment");nextBtn:SetShown(current~="Settings" and current~="Recruitment");pager:SetShown(current~="Settings" and current~="Recruitment")
    if current=="Recruitment" then updateRecruitment();return end
    if current=="Settings" then
        for _,b in ipairs(settingButtons) do b:Text(A.settings[b.setting] and "On" or "Off") end
        if refreshWorkOrderPosition then refreshWorkOrderPosition() end
        return
    end
    local q=search:GetText();local data={}
    if requestTab then data=A.requestGroups(q,closed,current~="Requests" and (current=="Attunements" and "Attunement" or "Tier 0.5") or nil,dungeonFilter)
    elseif current=="Recipes" then data=A.recipeGroups(q,professionFilter)
    elseif current=="Work Orders" then data=A.workOrderRows(q,closed)
    elseif current=="Guild LFG" then data=A.listingRows(q)
    elseif current=="Members" then
        for key,r in pairs(A.roster) do
            local c=A.characterProfile(key)
            local hay=r.name.." "..r.class
            if c then hay=hay.." "..c.spec.." "..c.onyxia.." "..c.tier.." "..c.tierQuest.." "..c.onyxiaDetail.." "..c.tierDetail end
            local matches=rosterFilter=="" or (rosterFilter=="no_profile" and not c)
                or (c and ((rosterFilter=="ony_complete" and c.onyxia=="Completed")
                or (rosterFilter=="tier_complete" and c.tier=="Completed")
                or (rosterFilter=="ony_active" and c.onyxiaSource=="Quest log")
                or (rosterFilter=="tier_active" and c.tierSource=="Quest log")))
            if A.member(key) and matches and A.lower(hay):find(A.lower(q),1,true) then data[#data+1]={r=r,key=key} end
        end
        table.sort(data,function(a,b) if a.r.online~=b.r.online then return a.r.online end;return a.r.name<b.r.name end)
    end
    local pageSize=recipesTab and 4 or 5
    local pages=math.max(1,math.ceil(#data/pageSize));page=math.min(pages,math.max(1,page));pager:SetText(#data..(current=="Recipes" and " recipes" or (requestTab and " contracts" or " results")).."  ·  Page "..page.." / "..pages)
    if #data==0 then
        local hint=requestTab and "Post a request or change your dungeon filter." or (current=="Work Orders" and "Browse recipes to place a work order." or (recipesTab and "Try another profession, clear your search or sync the guild." or "No matching guild data."))
        fill(detailRows[1],recipesTab and "No matching recipes" or "Nothing here yet",hint,"",nil,nil);return
    end
    for i,r in ipairs(detailRows) do
        local item=i<=pageSize and data[(page-1)*pageSize+i] or nil
        if item then
            if requestTab then requestGroupFill(r,item,closed)
            elseif current=="Work Orders" then orderFill(r,item)
            elseif current=="Recipes" then
                local count=#item.crafters
                local names={}
                for j=1,math.min(2,count) do
                    local c=item.crafters[j]
                    names[#names+1]=A.short(A.display(c.owner))..(c.owner==A.me and " (you)" or "")
                end
                local preview=table.concat(names,", ")..(count>2 and " +"..(count-2).." more" or "")
                local desc=item.book.name.."  ·  "..count..(count==1 and " crafter" or " crafters").."  ·  "..item.onlineCount.." online"
                fill(r,item.recipe.name,desc,preview,"Crafters ("..count..")",function() openRecipe(item.key) end)
                r.title:SetWidth(435);r.desc:SetWidth(435);r.meta:SetWidth(435)
                r.extraFn=function() openOrder(item.key) end;r.extra:Text("Work order");r.extra:Show()
            elseif current=="Guild LFG" then
                local d=item.dungeon;local matches=A.matchingRequests(d[1])
                fill(r,d[2].."  ·  "..A.short(A.display(item.owner)),item.text,item.role.."  ·  "..age(item.last).."  ·  "..#matches.." matching open request(s)",item.owner~=A.me and "Whisper",item.owner~=A.me and function() A.whisper(A.display(item.owner),"Hi! Still need someone for "..d[2].."?") end or nil)
            else
                local m=item.r;local p=A.scope and A.scope.profiles[item.key]
                local c=A.characterProfile(item.key)
                local desc=(m.online and "Online" or "Offline").."  ·  "..(p and p.role or m.rank)
                if m.level and m.level<60 and m.rankIndex==0 then desc="Level "..m.level.."  ·  Guild master  ·  "..desc end
                if c then
                    desc=desc.."  ·  "..(c.spec~="" and c.spec or "Spec unknown")..(c.split~="" and " "..c.split or "")..(c.gs~="" and "  ·  GS "..c.gs.." (reported)" or "")..(c.ilvl~="" and "  ·  iLvl "..c.ilvl or "")
                end
                local meta=c and ("Onyxia: "..c.onyxia.."  ·  0.5: "..c.tier) or "Progression profile not shared"
                fill(r,A.short(m.name).."  ·  "..m.class,desc,meta,"Profile",function() openProfile(item.key) end)
            end
        end
    end
end
local function makeProfile()
    profileWindow=root(700,618);profileWindow:SetPoint("CENTER",F,"CENTER");profileWindow:SetFrameLevel(F:GetFrameLevel()+25);profileWindow:Hide()
    local scale=math.min(1,UIParent:GetWidth()/800,UIParent:GetHeight()/710);if scale<1 then profileWindow:SetScale(scale) end
    local title=label(profileWindow,"Character profile",24,C.gold,20,-16,530)
    local sub=label(profileWindow,"",13,C.muted,20,-48,650)
    button(profileWindow,"Close",80,30,600,-17,function() hideMenu();profileWindow:Hide() end)
    line(profileWindow,20,-70,660)
    local viewer=frame(profileWindow,660,534,20,-82)
    local editor=frame(profileWindow,660,534,20,-82)
    local key,editing
    local function card(y,h,heading)
        local panel=frame(viewer,660,h,0,y,C.panel)
        label(panel,heading,14,C.gold,13,-10,630)
        return panel
    end
    local build=card(0,82,"SPECIALIZATION & EQUIPMENT")
    local buildText=label(build,"",16,C.text,13,-32,630)
    local gearText=label(build,"",13,C.muted,13,-57,630)
    local ony=card(-91,110,"ONYXIA ATTUNEMENT")
    local onyTitle=label(ony,"",16,C.text,13,-31,630)
    local onyDetail=label(ony,"",13,C.muted,13,-53,630)
    local t=card(-210,142,"DUNGEON SET 0.5")
    local tTitle=label(t,"",16,C.text,13,-31,630)
    local tQuest=label(t,"",14,C.text,13,-54,630)
    local tDetail=label(t,"",13,C.muted,13,-80,630)
    local pro=card(-361,91,"PROFESSIONS")
    local proText=label(pro,"",14,C.text,13,-32,630)
    local role=label(viewer,"",13,C.muted,0,-462,660)
    local editButton,whisper
    local function source(s) return s and s~="" and "  ·  "..s or "" end
    updateProfile=function()
        if not key or editing then return end
        local c=A.characterProfile(key);local p=A.scope and A.scope.profiles[key]
        local r=A.roster[key]
        title:SetText(A.short(A.display(key)).."  ·  "..((r and r.class) or (key==A.me and A.classFile() or "Level 60")))
        sub:SetText(c and ("Character snapshot  ·  Synced "..age(c.stamp)) or "No character snapshot shared yet")
        buildText:SetText(c and c.spec~="" and (c.spec..(c.split~="" and "  "..c.split or "")..source(c.specSource)) or "Specialization unknown")
        local equipment=c and c.ilvl~="" and ("Equipped iLvl "..c.ilvl) or "Equipped iLvl unavailable"
        if c and c.gs~="" then equipment=equipment.."  ·  GS "..c.gs.." (reported"..(c.gearSource~="" and ", "..c.gearSource or "")..(tonumber(c.gearStamp) and ", "..age(tonumber(c.gearStamp)) or "")..")" end
        gearText:SetText(equipment)
        onyTitle:SetText(c and c.onyxia..source(c.onyxiaSource) or "Unknown")
        onyDetail:SetText(c and c.onyxiaDetail or "Awaiting character sync")
        tTitle:SetText(c and c.tier..source(c.tierSource) or "Unknown")
        tQuest:SetText(c and c.tierQuest or "")
        tDetail:SetText(c and c.tierDetail or "")
        local books={}
        for _,book in pairs(A.scope and A.scope.recipes[key] or {}) do books[#books+1]=book.name.." "..book.skill.."/"..book.max.." ("..#book.recipes.." recipes)" end
        table.sort(books)
        proText:SetText(#books>0 and table.concat(books,"  ·  ") or "No recipe books imported")
        role:SetText(p and (p.role.."  ·  "..(p.available and "Available to help" or "Unavailable")) or "Availability not shared")
        editButton:SetShown(key==A.me);whisper:SetShown(key~=A.me)
    end
    label(editor,"Manual profile details",19,C.gold,0,0,660)
    label(editor,"Recognized quests and verified turn-ins override these fallback selections.",13,C.muted,0,-28,660)
    label(editor,"Specialization override",13,C.muted,0,-57)
    local spec=dropdown(editor,320,0,-77)
    label(editor,"GearScore (optional)",13,C.muted,0,-122)
    local gs=input(editor,150,32,5,-142,"Score");gs:SetMaxLetters(6)
    label(editor,"GearScore source",13,C.muted,180,-122)
    local gear=dropdown(editor,480,180,-142)
    label(editor,"Onyxia — current step",13,C.muted,0,-188)
    local o=dropdown(editor,660,0,-208)
    label(editor,"Dungeon set 0.5 — current stage",13,C.muted,0,-254)
    local tstep
    local tstage=dropdown(editor,660,0,-274,function(id) tstep:Options(A.tierStepOptions(id),"") end)
    label(editor,"Current objective",13,C.muted,0,-320)
    tstep=dropdown(editor,660,0,-340)
    label(editor,"GearScore is reported, not calculated here; equipment changes clear it. Blank fields are not treated as incomplete quests.",13,C.muted,0,-385,660)
    local message=label(editor,"",13,C.red,0,-426,660)
    spec:Options(A.specOptions(),"");gear:Options(A.gearSources,"");o:Options(A.onyxiaOptions(),"");tstage:Options(A.tierStageOptions(),"");tstep:Options(A.tierStepOptions(""),"")
    local function view()
        editing=false;editor:Hide();viewer:Show();updateProfile()
    end
    local function edit()
        editing=true;viewer:Hide();editor:Show()
        local m=A.characterManual()
        spec:Options(A.specOptions(),m.spec or "");gs:SetText(m.gs or "");gear:Options(A.gearSources,m.gearSource or "")
        o:Options(A.onyxiaOptions(),m.onyxia or "")
        tstage:Options(A.tierStageOptions(),m.tierStage or "")
        tstep:Options(A.tierStepOptions(m.tierStage),m.tierStep or "")
        message:SetText("")
    end
    editButton=button(viewer,"Edit profile",140,34,520,-493,edit,C.chip)
    whisper=button(viewer,"Whisper",140,34,520,-493,function() A.whisper(A.display(key)) end,C.chip)
    button(editor,"Back",100,34,0,-493,function() hideMenu();view() end)
    button(editor,"Save & sync",160,34,500,-493,function()
        hideMenu()
        local ok,msg=A.saveCharacter({spec=spec.value,gs=gs:GetText(),gearSource=gear.value,onyxia=o.value,tierStage=tstage.value,tierStep=tstep.value})
        message:SetText(msg)
        if ok then view();A.note(msg) end
    end,C.chip)
    openProfile=function(owner)
        if not A.scope or not A.member(owner) then return A.note("Guild profile unavailable.") end
        key=owner
        if key==A.me then A.shareCharacter(false) end
        hideMenu();view();profileWindow:Show()
    end
end
local function makeRecipeWindow()
    recipeWindow=root(756,522);recipeWindow:SetPoint("CENTER",F,"CENTER");recipeWindow:SetFrameLevel(F:GetFrameLevel()+25);recipeWindow:Hide()
    local scale=math.min(1,UIParent:GetWidth()/800,UIParent:GetHeight()/710);if scale<1 then recipeWindow:SetScale(scale) end
    local title=label(recipeWindow,"Recipe crafters",23,C.gold,20,-17,460)
    if title.SetMaxLines then title:SetMaxLines(1) end
    if title.SetWordWrap then title:SetWordWrap(false) end
    local note=label(recipeWindow,"",13,C.muted,20,-48,710)
    button(recipeWindow,"Back",82,30,649,-17,function() recipeWindow:Hide() end)
    local orderBtn=button(recipeWindow,"Work order",125,30,510,-17,function() if recipeWindow.selected then openOrder(recipeWindow.selected) end end,C.chip)
    line(recipeWindow,20,-78,716)
    local list=frame(recipeWindow,716,377,20,-90)
    local rows={}
    for i=1,5 do rows[i]=row(list,i,69) end
    local selected,crafterPage=nil,1
    local prevBtn,nextPageBtn,crafterPager
    updateRecipeWindow=function()
        local group=A.recipeGroup(selected)
        for _,r in ipairs(rows) do r:Hide() end
        orderBtn:SetShown(group~=nil)
        if not group then
            title:SetText("Recipe unavailable")
            note:SetText("No current guildmate has shared this recipe.")
            fill(rows[1],"No crafters found","Import your recipes or sync with guildmates.","",nil,nil)
            crafterPager:SetText("");prevBtn:Hide();nextPageBtn:Hide()
            return
        end
        local count=#group.crafters
        local pages=math.max(1,math.ceil(count/5))
        crafterPage=math.min(math.max(crafterPage,1),pages)
        title:SetText(group.recipe.name)
        note:SetText(group.book.name.."  ·  "..count..(count==1 and " crafter" or " crafters").."  ·  "..group.onlineCount.." online")
        for i,r in ipairs(rows) do
            local c=group.crafters[(crafterPage-1)*5+i]
            if c then
                local b=c.book
                local own=c.owner==A.me
                local name=A.short(A.display(c.owner))..(own and " (you)" or "")
                local desc=b.name.."  ·  "..b.skill.."/"..b.max.."  ·  "..(c.online and "Online" or "Offline")
                local meta=(own and "You know this recipe  ·  " or "").."Imported "..age(b.stamp)
                fill(r,name,desc,meta,not own and "Ask crafter" or nil,not own and function()
                    if A.member(c.owner) then A.whisper(A.display(c.owner),"Hi! Can you craft "..c.recipe.name.."?") end
                end or nil)
            end
        end
        prevBtn:SetShown(pages>1);nextPageBtn:SetShown(pages>1)
        crafterPager:SetText(count.." shared crafter"..(count==1 and "" or "s").."  ·  Page "..crafterPage.." / "..pages)
    end
    prevBtn=button(recipeWindow,"Previous",95,28,20,-484,function() crafterPage=math.max(1,crafterPage-1);updateRecipeWindow() end)
    nextPageBtn=button(recipeWindow,"Next",95,28,641,-484,function() crafterPage=crafterPage+1;updateRecipeWindow() end)
    crafterPager=label(recipeWindow,"",13,C.muted,132,-492,490)
    openRecipe=function(key)
        selected=key;recipeWindow.selected=key;crafterPage=1;updateRecipeWindow();recipeWindow:Show()
    end
end
local function makeContractWindow()
    contractWindow=root(756,522);contractWindow:SetPoint("CENTER",F,"CENTER");contractWindow:SetFrameLevel(F:GetFrameLevel()+25);contractWindow:Hide()
    local scale=math.min(1,UIParent:GetWidth()/800,UIParent:GetHeight()/710);if scale<1 then contractWindow:SetScale(scale) end
    local title=label(contractWindow,"Contract requests",23,C.gold,20,-17,590)
    if title.SetMaxLines then title:SetMaxLines(1) end
    if title.SetWordWrap then title:SetWordWrap(false) end
    local note=label(contractWindow,"",13,C.muted,20,-48,710)
    button(contractWindow,"Back",82,30,649,-17,function() contractWindow:Hide() end)
    line(contractWindow,20,-78,716)
    local list=frame(contractWindow,716,377,20,-90)
    local rows={}
    for i=1,5 do rows[i]=row(list,i,69) end
    local selected,showHistory,contractPage=nil,false,1
    local prevBtn,nextPageBtn,contractPager
    updateContractWindow=function()
        local group=A.requestGroup(selected,showHistory)
        for _,r in ipairs(rows) do r:Hide() end
        if not group then
            title:SetText("Contract complete or unavailable")
            note:SetText("No matching open requests remain.")
            fill(rows[1],"No requests","Go back to the contract board.","",nil,nil)
            contractPager:SetText("");prevBtn:Hide();nextPageBtn:Hide()
            return
        end
        local count=#group.requests
        local pages=math.max(1,math.ceil(count/5))
        contractPage=math.min(math.max(contractPage,1),pages)
        title:SetText(group.first.title)
        note:SetText(group.openCount.." open request"..(group.openCount==1 and "" or "s")..(group.closedCount>0 and "  ·  "..group.closedCount.." closed" or ""))
        for i,f in ipairs(rows) do
            local r=group.requests[(contractPage-1)*5+i]
            if r then
                local own=r.owner==A.me
                local name=A.short(A.display(r.owner))..(own and " (you)" or "")
                local place=(r.place and r.place~="" and r.place or "Guild assistance")
                local desc=place.."  ·  Needs "..r.role.."  ·  "..(r.state=="closed" and "Closed" or "Open")
                local meta=(r.detail~="" and r.detail.."  ·  " or "").."Posted "..age(r.created)
                local action=r.state=="open" and (own and "Close" or "Offer help") or nil
                fill(f,name,desc,meta,action,action and function()
                    if r.state~="open" or not A.member(r.owner) then return end
                    if own then A.closeRequest(r) else A.whisper(A.display(r.owner),"Hi! I can help with "..r.title..".") end
                end or nil)
            end
        end
        prevBtn:SetShown(pages>1);nextPageBtn:SetShown(pages>1)
        contractPager:SetText(count.." request"..(count==1 and "" or "s").."  ·  Page "..contractPage.." / "..pages)
    end
    prevBtn=button(contractWindow,"Previous",95,28,20,-484,function() contractPage=math.max(1,contractPage-1);updateContractWindow() end)
    nextPageBtn=button(contractWindow,"Next",95,28,641,-484,function() contractPage=contractPage+1;updateContractWindow() end)
    contractPager=label(contractWindow,"",13,C.muted,132,-492,490)
    openContract=function(key,includeClosed)
        selected=key;showHistory=includeClosed and true or false;contractPage=1
        updateContractWindow();contractWindow:Show()
    end
end
local function makeOrderWindows()
    orderForm=root(590,444);orderForm:SetPoint("CENTER",F,"CENTER");orderForm:SetFrameLevel(F:GetFrameLevel()+35);orderForm:Hide()
    orderView=root(590,362);orderView:SetPoint("CENTER",F,"CENTER");orderView:SetFrameLevel(F:GetFrameLevel()+35);orderView:Hide()
    local scale=math.min(1,UIParent:GetWidth()/800,UIParent:GetHeight()/710)
    if scale<1 then orderForm:SetScale(scale);orderView:SetScale(scale) end
    label(orderForm,"Place a work order",23,C.gold,20,-17,550)
    local recipe=label(orderForm,"",16,C.gold,20,-55,550)
    label(orderForm,"Send to",13,C.muted,20,-86)
    local target=dropdown(orderForm,550,20,-106)
    label(orderForm,"Materials",13,C.muted,20,-150)
    local materials=dropdown(orderForm,550,20,-170);materials:Options(A.workMaterials)
    label(orderForm,"Quantity",13,C.muted,20,-215)
    label(orderForm,"Total gold offer (optional)",13,C.muted,154,-215)
    local qty=input(orderForm,100,32,25,-235);qty:SetMaxLetters(3)
    local offer=input(orderForm,410,32,159,-235,"Leave blank to discuss price");offer:SetMaxLetters(12)
    label(orderForm,"Notes (optional)",13,C.muted,20,-278)
    local notes=input(orderForm,540,32,25,-298,"e.g. Crusader on my main-hand weapon")
    local msg=label(orderForm,"",13,C.red,20,-345,550)
    local selected
    button(orderForm,"Cancel",116,34,20,-386,function() hideMenu();orderForm:Hide() end)
    button(orderForm,"Post work order",170,34,400,-386,function()
        hideMenu()
        local ok,message=A.createWorkOrder(selected,target.value,materials.value,qty:GetText(),offer:GetText(),notes:GetText())
        msg:SetText(message)
        if ok then orderForm:Hide();nav("Work Orders");A.note(message) end
    end,C.chip)
    openOrder=function(key)
        local group=A.recipeGroup(key);if not group then return A.note("Recipe unavailable.") end
        hideMenu();if recipeWindow then recipeWindow:Hide() end
        selected=key;recipe:SetText(group.recipe.name.."  ·  "..group.book.name)
        local choices={{id="",label="Any guild crafter"}}
        for _,c in ipairs(group.crafters) do if c.owner~=A.me then choices[#choices+1]={id=c.owner,label=A.display(c.owner)..(c.online and " (online)" or " (offline)")} end end
        target:Options(choices,"");materials:Options(A.workMaterials,"requester");qty:SetText("1");offer:SetText("");notes:SetText("");msg:SetText("")
        orderForm:Show()
    end
    local title=label(orderView,"Work order",22,C.gold,20,-17,550)
    local who=label(orderView,"",14,C.muted,20,-59,550)
    local terms=label(orderView,"",15,C.text,20,-99,550)
    local note=label(orderView,"",14,C.text,20,-150,550)
    local hint=label(orderView,"",13,C.muted,20,-255,550)
    local orderKey
    local close=button(orderView,"Back",105,34,20,-304,function() orderView:Hide() end)
    local cancel=button(orderView,"Cancel order",130,34,286,-304,function() A.closeWorkOrder(orderKey,"cancelled");orderView:Hide() end)
    local complete=button(orderView,"Mark complete",145,34,425,-304,function() A.closeWorkOrder(orderKey,"completed");orderView:Hide() end,C.chip)
    local craft=button(orderView,"Offer to craft",145,34,425,-304,function()
        local o=A.getWorkOrder(orderKey)
        if A.canCraftOrder(o) then A.whisper(A.display(o.owner),"Hi! I can craft "..o.recipeName.." for your guild work order. Let's arrange materials and trade.") end
    end,C.chip)
    updateOrderView=function()
        local o=A.getWorkOrder(orderKey)
        cancel:Hide();complete:Hide();craft:Hide()
        if not o then title:SetText("Work order unavailable");who:SetText("");terms:SetText("");note:SetText("");hint:SetText("");return end
        title:SetText(o.recipeName..(o.quantity>1 and " x"..o.quantity or ""))
        who:SetText("Requested by "..A.display(o.owner).."  ·  "..o.profession.."\nFor: "..A.workTargetText(o).."  ·  "..(o.state=="open" and "Open" or (o.state=="completed" and "Completed" or "Cancelled")))
        terms:SetText(A.workMaterialsText(o.materials).."\n"..A.workOfferText(o))
        note:SetText("Notes: "..(o.notes~="" and o.notes or "None"))
        local own=o.owner==A.me and o.state=="open"
        local eligible=A.canCraftOrder(o)
        cancel:SetShown(own);complete:SetShown(own);craft:SetShown(eligible)
        if o.state~="open" then hint:SetText("This order is closed.")
        elseif own then hint:SetText("Mark complete after the in-game trade, or cancel if no longer needed.")
        elseif eligible then hint:SetText("Offer to craft opens a whisper. Arrange materials and payment in-game.")
        elseif o.target~="" and o.target~=A.me then hint:SetText("This order was sent to a specific crafter.")
        else hint:SetText("Import your profession if you know this recipe.") end
    end
    viewOrder=function(key)
        orderKey=key;updateOrderView();orderView:Show()
    end
end
local function makeRecruitment()
    recruitPanel=frame(detail,716,425,0,-53,C.panel);recruitPanel:Hide()
    local template,roles,channelChoice,editor,info,channel,feedback,prepare,loadedGuild,loading
    local function save()
        if not loading and loadedGuild==A.guildKey and A.canRecruit() then
            A.saveRecruitDraft(template.value,roles.value,editor:GetText(),channelChoice.value)
        end
    end
    label(recruitPanel,"Advertisement template",13,C.muted,18,-16)
    label(recruitPanel,"Recruiting for",13,C.muted,304,-16)
    label(recruitPanel,"Advertisement channel",13,C.muted,530,-16)
    template=dropdown(recruitPanel,272,18,-36,function() save() end)
    roles=dropdown(recruitPanel,212,304,-36,function() save() end)
    channelChoice=dropdown(recruitPanel,168,530,-36,function()
        save();feedback:SetText("");if updateRecruitment then updateRecruitment() end
    end)
    template:Options(A.recruitTemplates,"raids");roles:Options(A.recruitRoles,"all");channelChoice:Options(A.recruitChannels,"trade")
    label(recruitPanel,"Recruitment advertisement",16,C.gold,18,-84,490)
    button(recruitPanel,"Load template",130,28,568,-78,function()
        editor:SetText(A.recruitTemplate(template.value,roles.value));save();feedback:SetText("")
    end)
    local area=frame(recruitPanel,680,132,18,-114,C.bg)
    editor=CreateFrame("EditBox",nil,area)
    editor:SetPoint("TOPLEFT",area,"TOPLEFT",10,-8);editor:SetPoint("BOTTOMRIGHT",area,"BOTTOMRIGHT",-10,8)
    editor:SetAutoFocus(false);editor:SetMultiLine(true);editor:SetMaxLetters(255)
    editor:SetFontObject("ChatFontNormal");font(editor,15);editor:SetTextInsets(4,4,4,4)
    editor:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    info=label(recruitPanel,"",13,C.muted,18,-254,680)
    channel=label(recruitPanel,"",14,C.gold,18,-281,680)
    feedback=label(recruitPanel,"",13,C.text,18,-311,680)
    editor:SetScript("OnTextChanged",function(self) save();info:SetText(#A.clean(self:GetText(),1000).."/255 bytes") end)
    prepare=button(recruitPanel,"Prepare in Trade",176,34,522,-369,function()
        if not A.canRecruit() then return A.note("Recruitment access is restricted.") end
        hideMenu();editor:ClearFocus()
        local ok,message=A.prepareRecruitment(editor:GetText(),channelChoice.value);feedback:SetText(message)
        tint(feedback,ok and C.green or C.red)
        if ok then F:Hide();A.note(message) end
    end,C.chip)
    label(recruitPanel,"Review the draft in chat and press Enter to send. No automatic broadcasts.",13,C.muted,18,-371,488)
    updateRecruitment=function()
        if loadedGuild~=A.guildKey then
            loadedGuild=A.guildKey;loading=true
            local t,r,draft,kind=A.recruitPreferences();template:Options(A.recruitTemplates,t);roles:Options(A.recruitRoles,r);channelChoice:Options(A.recruitChannels,kind);editor:SetText(draft);feedback:SetText("");loading=false
        end
        info:SetText(#A.clean(editor:GetText(),1000).."/255 bytes")
        local kind=channelChoice.value
        local base=kind=="general" and "General" or "Trade"
        local id,name=A.recruitChannel(kind)
        local remain=A.recruitRemaining()
        local unavailable=kind=="general" and "General unavailable. Join the zone General channel." or "Trade unavailable. Try General or a capital city."
        channel:SetText(id and ("Destination: /"..id.." - "..name) or unavailable)
        tint(channel,id and C.gold or C.muted)
        if remain>0 then prepare:Text("Wait "..remain.."s") else prepare:Text("Prepare in "..base) end
    end
    -- Recheck channel and cooldown while visible, without sending or altering drafts.
    local elapsed=0
    recruitPanel:SetScript("OnUpdate",function(self,dt)
        elapsed=elapsed+dt;if elapsed>=1 then elapsed=0;if updateRecruitment and A.canRecruit() then updateRecruitment() end end
    end)
end
local function makeDetailList()
    professionTabsPanel=frame(detail,716,64,0,-94)
    professionTabsPanel:Hide()
    local tabs=A.professionTabs()
    for i,tab in ipairs(tabs) do
        local slot=i
        local x=((i-1)%5)*144;local y=-math.floor((i-1)/5)*34
        local b=button(professionTabsPanel,tab.label,140,28,x,y,function()
            professionFilter=professionTabButtons[slot].professionId;page=1;A.refresh()
        end)
        b.professionId=tab.id
        b:SetScript("OnLeave",function(self) colorFrame(self,self.professionId==professionFilter and C.chip or C.panel) end)
        professionTabButtons[i]=b
    end
    professionMore=dropdown(professionTabsPanel,140,576,-34,function(id) professionFilter=id;page=1;A.refresh() end)
    professionMore:SetScript("OnLeave",function(self) colorFrame(self,self.value==professionFilter and professionFilter~="" and C.chip or C.panel) end)
    professionMore:Hide()
    detailList=frame(detail,716,370,0,-97)
    for i=1,5 do detailRows[i]=row(detailList,i,69) end
end
local function makeSettings()
    settingsPanel=frame(detail,716,425,0,-53,C.panel);settingsPanel:Hide()
    settingButtons[1]=setting(settingsPanel,"Guild LFG notifications","Alert for recognized level 60 endgame listings.","alerts",-12)
    settingButtons[2]=setting(settingsPanel,"Work order notifications","Notify me when I can craft a new guild order.","workOrderAlerts",-62)
    settingButtons[3]=setting(settingsPanel,"Work order sound","Play a short sound for crafting notifications.","workOrderSound",-112)
    settingButtons[4]=setting(settingsPanel,"LFG alerts while busy","Allow LFG alerts while grouped, in an instance or in combat.","busy",-162)
    settingButtons[5]=setting(settingsPanel,"Watch guild chat","Recognize group advertisements in guild chat.","guildChat",-212)
    settingButtons[6]=setting(settingsPanel,"Available to help","Share availability with level 60 guildmates.","available",-262)
    settingButtons[7]=setting(settingsPanel,"Minimap crest","Show the Agartha Hall shortcut; drag to move it.","minimap",-312)
    label(settingsPanel,"Preferred role",16,C.gold,13,-362,156);label(settingsPanel,"Shared with the guild.",13,C.muted,13,-385,156)
    local role=dropdown(settingsPanel,134,179,-366,function(id) A.settings.role=id;A.shareProfile() end);role:Options(roleChoices,A.settings.role)
    label(settingsPanel,"Work order position",16,C.gold,350,-362,218)
    label(settingsPanel,"Drag the alert to fine-tune.",13,C.muted,350,-385,218)
    workOrderPositionDropdown=dropdown(settingsPanel,120,580,-366,function(id) A.setWorkOrderPosition(id) end)
    refreshWorkOrderPosition()
end
function A.createUI()
    if F then return end
    F=root(756,666);F:Hide();F:SetPoint("CENTER");F:SetMovable(true);F:RegisterForDrag("LeftButton");F:SetScript("OnDragStart",F.StartMoving);F:SetScript("OnDragStop",F.StopMovingOrSizing)
    local scale=math.min(1,UIParent:GetWidth()/800,UIParent:GetHeight()/710);if scale<1 then F:SetScale(scale) end
    F:SetScript("OnHide",function() hideMenu();if form then form:Hide() end;if profileWindow then profileWindow:Hide() end;if recipeWindow then recipeWindow:Hide() end;if contractWindow then contractWindow:Hide() end;if orderForm then orderForm:Hide() end;if orderView then orderView:Hide() end end)
    -- Match the full-color burgundy, silver and gold minimap emblem.
    icon(F,"minimap",48,"TOPLEFT",19,-15,{1,1,1,1})
    local wordmark=label(F,"AGARTHA FOREVER",27,C.gold,80,-16,344);font(wordmark,27,"brand");label(F,"Guild Headquarters  ·  Endgame",13,C.muted,81,-48,344)
    recruitButton=button(F,"Recruit",104,30,432,-20,function() nav("Recruitment") end,C.chip);recruitButton:Hide()
    button(F,"Settings",90,30,546,-20,function() nav("Settings") end)
    button(F,"Close",82,30,649,-20,function() F:Hide() end)
    line(F,20,-78,716)
    home=frame(F,716,550,20,-94)
    label(home,"GUILD REQUESTS",14,C.muted,0,-1,320)
    button(home,"Work orders",126,30,333,5,function() nav("Work Orders") end,C.chip)
    button(home,"New request",132,30,584,5,function() form:Reset("Attunement") end,C.chip)
    button(home,"Sync guild",105,30,469,5,A.syncNow)
    local preview=frame(home,716,302,0,-38)
    for i=1,4 do homeRows[i]=row(preview,i,66) end
    empty=label(preview,"No open guild requests or work orders yet.",15,C.muted,8,-12,700)
    line(home,0,-344,716)
    local tiles={{"Contracts","contracts","Requests"},{"Attunements","attune","Attunements"},{"Tier 0.5","tier","Tier 0.5"},{"Professions","craft","Recipes"},{"Guild LFG","lfg","Guild LFG"},{"Roster","roster","Members"}}
    for i,v in ipairs(tiles) do
        local target=v[3];local x=((i-1)%3)*242;local y=-361-math.floor((i-1)/3)*91
        local b=button(home,"",232,80,x,y,function() nav(target) end)
        local t=b:CreateTexture(nil,"ARTWORK");t:SetTexture(MEDIA..v[2]);t:SetSize(28,28);t:SetPoint("TOP",b,"TOP",0,-12);t:SetVertexColor(unpack(C.gold))
        b.caption:ClearAllPoints();b.caption:SetPoint("BOTTOM",0,13);b:Text(v[1])
    end
    detail=frame(F,716,550,20,-91);detail:Hide()
    button(detail,"‹ Home",86,30,0,0,function() nav("Home") end)
    heading=label(detail,"",21,C.gold,100,-2,600)
    subtitle=label(detail,"",13,C.muted,100,-26,610)
    search=input(detail,250,30,5,-53)
    local searchHint=label(search,"Search...",13,C.muted,8,-7,235)
    search:SetScript("OnTextChanged",function(self) searchHint:SetShown(self:GetText()=="");page=1;A.refresh() end)
    filterDropdown=dropdown(detail,188,262,-53,function(id) dungeonFilter=id;page=1;A.refresh() end)
    local filters={{id="",label="All dungeons"}};for _,g in ipairs(A.groupOptions("Dungeon")) do filters[#filters+1]=g end;filterDropdown:Options(filters)
    rosterDropdown=dropdown(detail,188,262,-53,function(id) rosterFilter=id;page=1;A.refresh() end)
    rosterDropdown:Options({{id="",label="All members"},{id="ony_complete",label="Onyxia completed"},{id="ony_active",label="Onyxia active quest"},{id="tier_complete",label="Tier 0.5 completed"},{id="tier_active",label="Tier 0.5 active quest"},{id="no_profile",label="Not synced"}})
    primary=button(detail,"",140,30,576,-53,function()
        if current=="Requests" then form:Reset("Attunement")
        elseif current=="Attunements" then form:Reset("Attunement")
        elseif current=="Tier 0.5" then form:Reset("Tier 0.5")
        elseif current=="Recipes" then A.importRecipes()
        elseif current=="Work Orders" then nav("Recipes")
        elseif current=="Members" then A.syncNow() else A.refresh() end
    end,C.chip)
    secondary=button(detail,"",116,30,454,-53,function() if current=="Recipes" then A.syncNow()
        elseif current=="Members" then openProfile(A.me)
        else closed=not closed;page=1;A.refresh() end end)
    makeDetailList()
    prev=button(detail,"Previous",95,28,0,-489,function() page=math.max(1,page-1);A.refresh() end)
    nextBtn=button(detail,"Next",95,28,621,-489,function() page=page+1;A.refresh() end)
    pager=label(detail,"",13,C.muted,112,-497,490)
    makeSettings()
    status=label(F,"",12,C.muted,20,-647,716)
    makeForm()
    makeProfile()
    makeRecipeWindow()
    makeContractWindow()
    makeOrderWindows()
    makeRecruitment()
end
function A.open(which)
    if not A.enabled() then return A.note("Agartha Hall unlocks at level 60 or for the guild master.") end
    if not F then A.createUI() end
    F:Show();nav(which or "Home")
end
function A.toggle() if F and F:IsShown() then F:Hide() else A.open() end end
function A.closeForLockout()
    if F then F:Hide() end
    if popup then popup:Hide() end
    if workOrderPopup then workOrderPopup:Hide() end
    hideMenu()
end
function A.showAlert(l)
    if not A.enabled() then return end
    if not popup then
        popup=root(424,147);popup:SetFrameStrata("HIGH");popup:SetPoint("TOP",UIParent,"TOP",0,-100)
        label(popup,"AGARTHA  /  GUILD LFG",14,C.gold,15,-11,390)
        popup.title=label(popup,"",20,C.gold,15,-34,390)
        popup.info=label(popup,"",13,C.muted,15,-60,390)
        popup.msg=label(popup,"",13,C.text,15,-80,390)
        button(popup,"Whisper",105,29,15,-109,function()
            local v=popup.listing;if v then A.whisper(A.display(v.owner),"Hi! Still need someone for "..v.dungeon[2].."?") end;popup:Hide()
        end,C.chip)
        button(popup,"View listings",123,29,129,-109,function() popup:Hide();A.open("Guild LFG") end)
        button(popup,"Dismiss",105,29,304,-109,function() popup:Hide() end)
        popup:SetScript("OnUpdate",function(self) if self.untilTime and A.clock()>self.untilTime then self:Hide() end end)
    end
    popup.listing=l;popup.title:SetText(l.dungeon[2]);popup.info:SetText(A.short(A.display(l.owner)).."  ·  Level 60  ·  "..l.role);popup.msg:SetText(A.clean(l.text,95));popup.untilTime=A.clock()+14;popup:Show()
end
function A.demo() A.showAlert({owner=A.me,dungeon=A.dungeonByID.brd,role="DPS",text="Preview only: LFM BRD, need DPS."}) end

-- Crafting alerts use their own toast so a guild LFG alert is never overwritten.
local function hasCustomWorkOrderPosition()
    local x,y=A.settings.workOrderX,A.settings.workOrderY
    return type(x)=="number" and type(y)=="number" and x>=0 and x<=1 and y>=0 and y<=1
end
local function currentWorkOrderPosition()
    local id=A.settings.workOrderPosition
    if id=="bottomRight" or (id=="custom" and hasCustomWorkOrderPosition()) then return id end
    return "topLeft"
end
refreshWorkOrderPosition=function()
    if not workOrderPositionDropdown then return end
    local choices={{id="topLeft",label="Top left"},{id="bottomRight",label="Bottom right"}}
    if hasCustomWorkOrderPosition() then choices[#choices+1]={id="custom",label="Custom"} end
    workOrderPositionDropdown:Options(choices,currentWorkOrderPosition())
end
local function placeWorkOrderPopup(p)
    if not p then return end
    local pos=currentWorkOrderPosition()
    p:ClearAllPoints()
    if pos=="bottomRight" then
        p:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-24,160)
    elseif pos=="custom" then
        p:SetPoint("CENTER",UIParent,"BOTTOMLEFT",A.settings.workOrderX*UIParent:GetWidth(),A.settings.workOrderY*UIParent:GetHeight())
    else
        p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",24,-120)
    end
end
function A.setWorkOrderPosition(pos,reset)
    if pos~="topLeft" and pos~="bottomRight" and not (pos=="custom" and hasCustomWorkOrderPosition()) then return end
    if reset then A.settings.workOrderX=nil;A.settings.workOrderY=nil end
    A.settings.workOrderPosition=pos
    if workOrderPopup and workOrderPopup.moving then workOrderPopup:StopMovingOrSizing();workOrderPopup.moving=false end
    placeWorkOrderPopup(workOrderPopup)
    refreshWorkOrderPosition()
end
local function saveWorkOrderPosition(p)
    local x,y=p:GetCenter()
    local left,bottom=UIParent:GetLeft() or 0,UIParent:GetBottom() or 0
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if not x or not y or not w or not h or w<=0 or h<=0 then return end
    A.settings.workOrderX=math.max(0,math.min(1,(x-left)/w))
    A.settings.workOrderY=math.max(0,math.min(1,(y-bottom)/h))
    A.settings.workOrderPosition="custom"
    refreshWorkOrderPosition()
end
function A.workOrderAlertVisible()
    return workOrderPopup and workOrderPopup:IsShown() or false
end
local function playWorkOrderSound()
    if not A.settings.workOrderSound then return end
    -- Use the bundled custom notification; fall back to a standard WoW sound.
    local played=A.safe(PlaySoundFile,MEDIA.."WorkOrderAlert.wav","SFX")
    if played~=true and played~=1 then
        local sound=SOUNDKIT and (SOUNDKIT.TELL_MESSAGE or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        if sound then A.safe(PlaySound,sound,"SFX") end
    end
end
function A.showWorkOrderAlert(o,demo)
    if not A.enabled() or not o or (not demo and not A.canCraftOrder(o)) then return end
    if not workOrderPopup then
        local p=root(420,156);workOrderPopup=p;p.moving=false;p:Hide();p:SetFrameStrata("HIGH")
        placeWorkOrderPopup(p)
        p:SetMovable(true);p:RegisterForDrag("LeftButton")
        p:SetScript("OnDragStart",function(self)
            self.moving=true;self:StartMoving()
        end)
        p:SetScript("OnDragStop",function(self)
            if not self.moving then return end
            self:StopMovingOrSizing();self.moving=false
            saveWorkOrderPosition(self)
            self.untilTime=math.max(self.untilTime or 0,A.clock()+12)
        end)
        p:SetScript("OnHide",function(self)
            if self.moving then self:StopMovingOrSizing();self.moving=false end
        end)
        icon(p,"craft",22,"TOPLEFT",15,-11,C.gold)
        label(p,"AGARTHA  /  WORK ORDER",13,C.gold,46,-14,276)
        local dragHint=label(p,"Drag to move",11,C.muted,310,-15,97);dragHint:SetJustifyH("RIGHT")
        p.title=label(p,"",17,C.gold,15,-39,390)
        p.title:SetMaxLines(2)
        p.info=label(p,"",13,C.muted,15,-78,390)
        p.terms=label(p,"",13,C.text,15,-98,390)
        local view=button(p,"View order",125,30,15,-119,function()
            local v=p.order;local preview=p.preview;p:Hide()
            A.open("Work Orders")
            if not preview and v then viewOrder(A.workOrderKey(v)) end
        end,C.chip)
        button(p,"Dismiss",96,30,309,-119,function() p:Hide() end)
        p:SetScript("OnUpdate",function(self)
            if (not self.moving and A.clock()>self.untilTime) or (not self.preview and (not A.settings.workOrderAlerts or not A.canCraftOrder(A.getWorkOrder(A.workOrderKey(self.order))))) then self:Hide() end
        end)
    end
    local p=workOrderPopup
    p.order=o;p.preview=demo
    if not p.moving then placeWorkOrderPopup(p) end
    p.title:SetText(o.recipeName..(o.quantity>1 and " x"..o.quantity or ""))
    p.info:SetText(demo and "Preview only  |  No guild order created" or "Requested by "..A.display(o.owner))
    p.terms:SetText(o.profession.."  |  "..A.workOfferText(o))
    p.untilTime=A.clock()+(demo and 30 or 12);p:Show()
    playWorkOrderSound()
end
function A.demoWorkOrderAlert()
    A.showWorkOrderAlert({recipeName="Major Mana Potion",quantity=20,profession="Alchemy",offer="10"},true)
end
