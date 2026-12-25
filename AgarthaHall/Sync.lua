local _, A = ...
local normal, urgent, partial, seen = {}, {}, {}, {}
local nextSend, serial, lastHello, lastReply = 0,0,-1000,-1000
local pendingReply
local retries=0
A.receivers = {}
A.syncAvailable = false
function A.resetSync()
    normal, urgent, partial, seen = {}, {}, {}, {}
    nextSend, lastHello, lastReply = 0,-1000,-1000
    pendingReply = nil
    retries=0
end
function A.setupSync()
    local register = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
    local send = C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
    local ok,result = pcall(register or function() return false end,A.prefix)
    A.syncAvailable = ok and (result==nil or result==true or result==0 or result==1) and type(send) == "function"
    A.transport = send
end
function A.queue(kind, payload, priority)
    if not A.enabled() or not A.syncAvailable or not A.scope or type(payload)~="string" or #payload>100000 then return false end
    serial=serial+1
    local token = tostring(A.now()).."-"..serial
    local chunks, i = {},1
    repeat
        local j = math.min(i+179,#payload)
        -- Each part is valid UTF-8 even for localized recipe names.
        while j>=i and payload:byte(j+1) and payload:byte(j+1)>=128 and payload:byte(j+1)<192 do j=j-1 end
        if j<i and #payload>0 then return false end
        chunks[#chunks+1]=payload:sub(i,j)
        i=j+1
    until i>#payload
    if #chunks>600 then return false end
    local q=priority and urgent or normal
    if #q+#chunks>2400 then return false end
    for part, chunk in ipairs(chunks) do
        q[#q+1]=table.concat({"1",kind,token,part,#chunks,chunk},"|")
    end
    return true
end
function A.syncTick()
    if not A.enabled() then return end
    local t=A.clock()
    if pendingReply and t>=pendingReply then
        pendingReply=nil
        lastReply=t
        if A.shareOwn then A.shareOwn() end
    end
    if t>=nextSend and A.scope and A.syncAvailable then
        local q=#urgent>0 and urgent or normal
        if #q>0 then
            nextSend=t+0.32
            if InCombatLockdown and InCombatLockdown() then nextSend=t+1; return end
            local msg=q[1]
            local ok,result=pcall(A.transport,A.prefix,msg,"GUILD")
            if ok and (result==nil or result==true or result==0) then
                table.remove(q,1);retries=0
            elseif ok and (result==3 or result==8 or result==11) and retries<8 then
                retries=retries+1;nextSend=t+math.min(20,2*retries)
            else
                normal={};urgent={};retries=0
                A.note("Guild send failed ("..tostring(result).."). Saved local data; use Sync guild to retry.")
                if not ok or result==1 or result==2 or result==4 then A.syncAvailable=false end
            end
        end
    end
    for k,p in pairs(partial) do if t-p.last>300 then partial[k]=nil end end
    for k,expiry in pairs(seen) do if t>expiry then seen[k]=nil end end
end
function A.queueCount() return #normal+#urgent end
function A.receive(prefix,msg,channel,sender)
    if not A.enabled() or A.str(prefix)~=A.prefix or A.str(channel)~="GUILD" or not A.scope then return end
    sender=A.str(sender);msg=A.str(msg)
    if #msg>255 then return end
    local key=A.resolve(sender)
    if not key then A.updateRoster();key=A.resolve(sender) end
    if not key or key==A.me or not A.member(key) then return end
    local kind,token,part,total,chunk=msg:match("^1|([A-Z]+)|([%d%-]+)|(%d+)|(%d+)|(.*)$")
    part,total=tonumber(part),tonumber(total)
    if not kind or not A.receivers[kind] or #token>32 or not part or not total or part<1 or total<1 or part>total or total>600 then return end
    local id=key..":"..kind..":"..token
    if seen[id] then return end
    local p=partial[id]
    if not p then
        local count=0;for _ in pairs(partial) do count=count+1 end
        if count>=100 then return end
        p={parts={},total=total,count=0,last=A.clock()}
        partial[id]=p
    end
    if p.total~=total then return end
    if not p.parts[part] then p.parts[part]=chunk;p.count=p.count+1 end
    p.last=A.clock()
    if p.count==total then
        partial[id]=nil;seen[id]=A.clock()+600
        local payload=table.concat(p.parts)
        if #payload<=100000 then A.receivers[kind](key,payload) end
    end
end
function A.hello(manual)
    if not A.scope then return false end
    local t=A.clock()
    if t-lastHello < (manual and 20 or 60) then return false end
    if not A.queue("HELLO",A.version,true) then return false end
    lastHello=t
    return true
end
A.receivers.HELLO=function()
    local t=A.clock()
    if not pendingReply and t-lastReply>25 then pendingReply=t+2+math.random()*8 end
end
function A.shareProfile()
    if not A.scope then return end
    local class,classFile=A.safe(UnitClass,"player")
    local profile={name=A.playerName,level=A.num(A.safe(UnitLevel,"player")) or 0,class=A.clean(class,40),role=A.settings.role,available=A.settings.available,stamp=A.now()}
    A.scope.profiles[A.me]=profile
    A.queue("PROFILE",A.pack(profile.name,profile.level,profile.class,profile.role,profile.available and "1" or "0",profile.stamp),true)
end
A.receivers.PROFILE=function(key,payload)
    local f=A.unpack(payload)
    local stamp=tonumber(f[6])
    local old=A.scope.profiles[key]
    if not stamp or stamp>A.now()+300 or (old and old.stamp and old.stamp>stamp) then return end
    local role=f[4]
    if role~="Tank" and role~="Healer" and role~="DPS" then role="Any" end
    A.scope.profiles[key]={name=A.display(key),level=math.min(100,math.max(0,tonumber(f[2]) or 0)),class=A.clean(f[3],40),role=role,available=f[5]=="1",stamp=stamp}
    A.changed()
end
function A.shareOwn()
    A.shareProfile()
    if A.shareCharacter then A.shareCharacter(true) end
    if A.shareRecipes then A.shareRecipes() end
    if A.shareRequests then A.shareRequests() end
    if A.shareWorkOrders then A.shareWorkOrders() end
end
A.on("CHAT_MSG_ADDON",A.receive)
