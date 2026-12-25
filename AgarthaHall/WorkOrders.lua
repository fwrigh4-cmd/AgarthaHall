local _, A = ...
A.workMaterials={{id="requester",label="I provide materials"},{id="crafter",label="Crafter provides materials"},{id="discuss",label="Discuss materials"}}
A.workOrderTTL=14*86400
local sequence=0
-- The board stores all orders; only newly received recent eligible orders notify.
-- Pending popups are local to this login/character, never sent or saved.
local alertQueue, alertScope, alertCharacter = {}, nil, nil
local alertFreshness = 300
local function resetAlertScope()
    if alertScope~=A.scope or alertCharacter~=A.me then
        alertQueue={};alertScope=A.scope;alertCharacter=A.me
    end
end
local function orders()
    if not A.scope then return nil end
    A.scope.workOrders=A.scope.workOrders or {}
    return A.scope.workOrders
end
local function validMaterials(m) return m=="requester" or m=="crafter" or m=="discuss" end
local function validState(s) return s=="open" or s=="completed" or s=="cancelled" end
local function quantity(v)
    local n=tonumber(v)
    if n and n>=1 and n<=100 and n==math.floor(n) then return n end
end
local function gold(v)
    if v=="" then return "" end
    if type(v)~="string" or #v>12 or not v:match("^%d+%.?%d*$") then return nil end
    local whole,decimal=v:match("^(%d+)%.?(%d*)$")
    if not whole or #decimal>2 then return nil end
    local n=tonumber(v)
    if n and n>=0 and n<=1000000 then return tostring(n) end
end
function A.workMaterialsText(m)
    if m=="requester" then return "Requester provides mats" end
    if m=="crafter" then return "Crafter provides mats" end
    return "Discuss materials"
end
function A.workOfferText(o) return o.offer=="" and "Discuss price" or o.offer.."g offered (total)" end
function A.workTargetText(o) return o.target=="" and "Any guild crafter" or A.display(o.target) end
local function encode(o)
    return A.pack(o.id,o.recipeID,o.recipeName,o.profession,o.quantity,o.materials,o.offer,o.notes,o.target,o.created,o.updated,o.state)
end
local function send(o) return A.queue("WORKORDER",encode(o),true) end
function A.pruneWorkOrders()
    local list=orders();if not list then return end
    local now=A.now()
    for k,o in pairs(list) do if now-o.created>A.workOrderTTL then list[k]=nil end end
end
function A.getWorkOrder(key)
    local list=orders();if not list then return end
    A.pruneWorkOrders()
    local o=list[key]
    if o and A.member(o.owner) then return o end
end
function A.workOrderKey(o) return o.owner..":"..o.id end
function A.workOrderRows(query,includeClosed)
    local result={};local list=orders();if not list then return result end
    A.pruneWorkOrders();query=A.lower(query)
    for _,o in pairs(list) do
        if A.member(o.owner) and (includeClosed or o.state=="open") and
           A.lower(o.recipeName.." "..o.profession.." "..A.display(o.owner).." "..A.workTargetText(o).." "..o.notes):find(query,1,true)
        then result[#result+1]=o end
    end
    table.sort(result,function(a,b)
        if (a.state=="open")~=(b.state=="open") then return a.state=="open" end
        if a.created~=b.created then return a.created>b.created end
        return A.workOrderKey(a)>A.workOrderKey(b)
    end)
    return result
end
function A.createWorkOrder(recipeKey,target,materials,qty,offer,notes)
    local list=orders()
    if not A.enabled() or not list then return false,"Guild not loaded or access not unlocked." end
    local group=A.recipeGroup(recipeKey)
    if not group then return false,"Recipe unavailable; sync the guild directory." end
    target=A.str(target)
    if target~="" then
        local found=false
        for _,c in ipairs(group.crafters) do if c.owner==target and target~=A.me and A.member(target) then found=true;break end end
        if not found then return false,"Choose an eligible guild crafter." end
    end
    qty=quantity(qty);offer=gold(A.clean(offer,20))
    if not qty then return false,"Enter a whole quantity from 1 to 100." end
    if offer==nil then return false,"Enter a gold offer (e.g. 10 or 12.50), or leave it blank." end
    if not validMaterials(materials) then return false,"Choose who provides materials." end
    A.pruneWorkOrders()
    local open,count=0,0
    for _,o in pairs(list) do if o.owner==A.me then count=count+1;if o.state=="open" then open=open+1 end end end
    if open>=30 or count>=200 then return false,"Work order limit reached (30 open, 200 recent)." end
    sequence=sequence+1;local now=A.now()
    local id=tostring(now).."-"..tostring(math.random(100000,999999)).."-"..sequence
    local o={id=id,owner=A.me,recipeID=tostring(group.key),recipeName=A.clean(group.recipe.name,140),profession=A.clean(group.book.name,64),quantity=qty,materials=materials,offer=offer,notes=A.clean(notes,300),target=target,created=now,updated=now,state="open"}
    list[A.workOrderKey(o)]=o
    local queued=send(o);A.changed()
    return true,queued and "Work order posted to guild." or "Saved locally; use Sync guild to retry."
end
function A.canCraftOrder(o)
    if not o or o.state~="open" or not A.member(o.owner) or o.owner==A.me or (o.target~="" and o.target~=A.me) then return false end
    local group=A.recipeGroup(o.recipeID)
    return group and group.knownByYou or false
end
local function queueAlert(o)
    resetAlertScope()
    if not A.settings.workOrderAlerts or A.now()-o.created>alertFreshness or not A.canCraftOrder(o) then return end
    -- A chat receipt is useful even when multiple orders arrive or combat delays a toast.
    if DEFAULT_CHAT_FRAME then
        local item=o.recipeName..(o.quantity>1 and (" x"..o.quantity) or "")
        DEFAULT_CHAT_FRAME:AddMessage("|cffd8bd80Agartha Hall|r  New work order: "..item.." from "..A.display(o.owner)..".")
    end
    if #alertQueue<30 then alertQueue[#alertQueue+1]=A.workOrderKey(o) end
end
function A.workOrderAlertTick()
    resetAlertScope()
    if not A.scope or not A.settings or not A.settings.workOrderAlerts or not A.enabled() then
        alertQueue={};return
    end
    -- Avoid interrupting combat; show queued orders afterwards if still open and eligible.
    if InCombatLockdown and A.safe(InCombatLockdown) then return end
    if not A.showWorkOrderAlert or (A.workOrderAlertVisible and A.workOrderAlertVisible()) then return end
    while #alertQueue>0 do
        local key=table.remove(alertQueue,1)
        local o=A.getWorkOrder(key)
        if A.canCraftOrder(o) and A.now()-o.created<=alertFreshness then
            A.showWorkOrderAlert(o,false)
            return
        end
    end
end
function A.closeWorkOrder(key,state)
    local o=A.getWorkOrder(key)
    if not o or o.owner~=A.me or o.state~="open" or (state~="completed" and state~="cancelled") then return end
    o.state=state;o.updated=math.max(A.now(),o.updated+1)
    local queued=send(o)
    A.note(queued and ("Work order "..state..".") or ("Work order "..state.." locally; use Sync guild."))
end
function A.shareWorkOrders()
    local list=orders();if not list then return end
    A.pruneWorkOrders()
    for _,o in pairs(list) do if o.owner==A.me then send(o) end end
end
A.receivers.WORKORDER=function(owner,payload)
    local list=orders();if not list or not A.member(owner) or owner==A.me then return end
    local f=A.unpack(payload)
    if #f~=12 then return end
    local id,recipeID=f[1],f[2]
    local created,updated=tonumber(f[10]),tonumber(f[11])
    local qty,offer=quantity(f[5]),gold(f[7])
    if #id>40 or not id:match("^[%d%-]+$") or #recipeID>16 or not recipeID:match("^%d+$") or tonumber(recipeID)<=0
        or not created or not updated or created>updated or updated>A.now()+300 or A.now()-created>A.workOrderTTL
        or not qty or offer==nil or not validMaterials(f[6]) or not validState(f[12]) then return end
    local name,profession=A.clean(f[3],140),A.clean(f[4],64)
    if name=="" or profession=="" then return end
    local target=""
    if f[9]~="" then if #f[9]>160 then return end;target=A.key(f[9]);if target=="" or target==owner then return end end
    A.pruneWorkOrders()
    local key=owner..":"..id;local old=list[key]
    if old and (old.updated>=updated or old.state~="open") then return end
    if old then
        -- Only the original requester may change status. Order terms are immutable.
        if f[12]=="open" then return end
        old.state=f[12];old.updated=updated
    else
        local count=0;for _,o in pairs(list) do if o.owner==owner then count=count+1 end end
        if count>=200 then return end
        list[key]={id=id,owner=owner,recipeID=recipeID,recipeName=name,profession=profession,quantity=qty,materials=f[6],offer=offer,notes=A.clean(f[8],300),target=target,created=created,updated=updated,state=f[12]}
        -- Do not alert on duplicate sync packets or completed/cancelled history.
        if f[12]=="open" then queueAlert(list[key]) end
    end
    A.changed()
end
