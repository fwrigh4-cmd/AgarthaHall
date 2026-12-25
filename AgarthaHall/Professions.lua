local _, A = ...
local function stored(owner)
    A.scope.recipes[owner]=A.scope.recipes[owner] or {}
    return A.scope.recipes[owner]
end
local function sendBook(book)
    local rows={A.pack(book.id,book.name,book.skill,book.max,book.stamp,#book.recipes)}
    for _,r in ipairs(book.recipes) do rows[#rows+1]=A.pack(r.id,r.name) end
    return A.queue("RECIPES",table.concat(rows,"\n"))
end
function A.shareRecipes()
    if not A.scope then return end
    for _,book in pairs(A.scope.recipes[A.me] or {}) do sendBook(book) end
end
function A.importRecipes()
    if not A.scope then return A.note("Join or load your guild before importing.") end
    if InCombatLockdown and InCombatLockdown() then return A.note("Import recipes after combat.") end
    local api=C_TradeSkillUI
    if not api or not api.GetAllRecipeIDs or not api.GetRecipeInfo then return A.note("Modern professions API not available.") end
    if A.safe(api.IsTradeSkillLinked) or A.safe(api.IsTradeSkillGuild) or A.safe(api.IsNPCCrafting) then return A.note("Open your own profession, not a linked or NPC profession.") end
    local info=A.safe(api.GetBaseProfessionInfo) or A.safe(api.GetChildProfessionInfo)
    if not A.public(info) or type(info)~="table" then return A.note("Open a crafting profession first, then click Import Recipes.") end
    local name=A.clean(info.professionName or info.parentProfessionName,64)
    local id=A.num(info.professionID) or A.num(info.parentProfessionID)
    local ids=A.safe(api.GetAllRecipeIDs)
    if name=="" or not id or not A.public(ids) or type(ids)~="table" or #ids==0 then return A.note("No recipe data yet. Open your profession and try again.") end
    local recipes, unique, unreadable={}, {},0
    for _,rid in ipairs(ids) do
        local r=A.safe(api.GetRecipeInfo,rid)
        if not A.public(r) or type(r)~="table" or not A.public(r.learned) or type(r.learned)~="boolean" then unreadable=unreadable+1
        elseif r.learned==true then
            local title=A.clean(r.name,140)
            local spell=A.num(r.recipeID) or A.num(rid)
            if title~="" and spell and not unique[spell] then
                unique[spell]=true;recipes[#recipes+1]={id=spell,name=title}
            else
                if title=="" or not spell then unreadable=unreadable+1 end
            end
        end
    end
    if unreadable>0 then return A.note("Recipe data is incomplete. Wait for the profession window to finish loading and try again.") end
    if #recipes==0 then return A.note("No learned recipes found. Existing library was not overwritten.") end
    if #recipes>A.maxRecipes then return A.note("Recipe list exceeds this version's safety limit.") end
    table.sort(recipes,function(a,b) return A.lower(a.name)<A.lower(b.name) end)
    local book={id=id,name=name,skill=A.num(info.skillLevel) or 0,max=A.num(info.maxSkillLevel) or 0,stamp=A.now(),recipes=recipes}
    stored(A.me)[tostring(id)]=book
    local queued=sendBook(book)
    A.note("Imported "..#recipes.." "..name.." recipes."..(queued and " Sharing with guild..." or " Saved locally; guild sync unavailable or busy."))
end
A.receivers.RECIPES=function(key,payload)
    local rows=A.lines(payload)
    local h=A.unpack(rows[1] or "")
    local id,stamp,count=tonumber(h[1]),tonumber(h[5]),tonumber(h[6])
    local name=A.clean(h[2],64)
    if not id or id<1 or name=="" or not stamp or stamp>A.now()+300 or not count or count<1 or count>A.maxRecipes or count~=#rows-1 then return end
    local books=stored(key)
    if books[tostring(id)] and books[tostring(id)].stamp>stamp then return end
    local recipes, unique={},{}
    for i=2,#rows do
        local f=A.unpack(rows[i])
        local rid=tonumber(f[1]);local title=A.clean(f[2],140)
        if not rid or rid<1 or title=="" or unique[rid] then return end
        unique[rid]=true;recipes[#recipes+1]={id=rid,name=title}
    end
    books[tostring(id)]={id=id,name=name,skill=math.max(0,tonumber(h[3]) or 0),max=math.max(0,tonumber(h[4]) or 0),stamp=stamp,recipes=recipes}
    A.changed()
end
function A.recipeRows(query)
    local rows={}
    if not A.scope then return rows end
    query=A.lower(query)
    for owner,books in pairs(A.scope.recipes) do
        if A.member(owner) then
            for _,book in pairs(books) do
                for _,r in ipairs(book.recipes) do
                    local hay=A.lower(r.name.." "..book.name.." "..A.display(owner))
                    if hay:find(query,1,true) then
                        rows[#rows+1]={owner=owner,recipe=r,book=book,online=(owner==A.me or A.roster[owner] and A.roster[owner].online)}
                    end
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.recipe.name==b.recipe.name then return A.display(a.owner)<A.display(b.owner) end
        return A.lower(a.recipe.name)<A.lower(b.recipe.name)
    end)
    return rows
end


-- A spell ID identifies a recipe regardless of its learner or display locale.
-- Keep one crafter entry per character, selecting the most recent import if
-- the same learned spell happens to occur in more than one profession book.
-- Keep the standard crafting categories visible even before a guildmate imports
-- one. Extra profession types are derived from guild imports, not guessed.
local commonProfessions={"Alchemy","Blacksmithing","Enchanting","Engineering","Leatherworking","Tailoring","Cooking","First Aid"}
function A.professionTabs()
    local tabs,extra,known={{id="",label="All"}},{},{}
    for _,name in ipairs(commonProfessions) do
        local id=A.lower(name);known[id]=true;tabs[#tabs+1]={id=id,label=name}
    end
    if A.scope then
        local discovered={}
        for owner,books in pairs(A.scope.recipes) do
            if A.member(owner) then
                for _,book in pairs(books) do
                    local name=A.clean(book.name,64);local id=A.lower(name)
                    if id~="" and not known[id] and (not discovered[id] or name<discovered[id]) then discovered[id]=name end
                end
            end
        end
        for id,name in pairs(discovered) do extra[#extra+1]={id=id,label=name} end
        table.sort(extra,function(x,y) return x.id<y.id end)
    end
    return tabs,extra
end
local function collectRecipeGroups(query,wanted,profession)
    local groups,rows={},{}
    if not A.scope then return rows end
    query=A.lower(query);profession=A.lower(profession)
    for owner,books in pairs(A.scope.recipes) do
        if A.member(owner) then
            for _,book in pairs(books) do
                if profession=="" or A.lower(A.clean(book.name,64))==profession then
                    for _,r in ipairs(book.recipes) do
                        local key=tostring(r.id)
                        if not wanted or key==wanted then
                            local group=groups[key]
                            if not group then
                                group={key=key,recipe=r,book=book,owners={},crafters={},matches=false,onlineCount=0,knownByYou=false}
                                groups[key]=group
                            end
                            if book.stamp>group.book.stamp or (book.stamp==group.book.stamp and r.name<group.recipe.name) then
                                group.recipe=r;group.book=book
                            end
                            -- Search matches any learner, recipe name or profession.
                            -- Keep ALL learners on a matched recipe, not just the matching one.
                            local hay=A.lower(r.name.." "..book.name.." "..A.display(owner))
                            if hay:find(query,1,true) then group.matches=true end
                            local old=group.owners[owner]
                            if not old or book.stamp>old.book.stamp or (book.stamp==old.book.stamp and book.skill>old.book.skill) then
                                group.owners[owner]={owner=owner,recipe=r,book=book,online=owner==A.me or (A.roster[owner] and A.roster[owner].online) or false}
                            end
                        end
                end
                end
            end
        end
    end
    for _,group in pairs(groups) do
        if group.matches then
            for owner,crafter in pairs(group.owners) do
                group.crafters[#group.crafters+1]=crafter
                if crafter.online then group.onlineCount=group.onlineCount+1 end
                if owner==A.me then group.knownByYou=true end
            end
            group.owners=nil
            table.sort(group.crafters,function(a,b)
                if a.online~=b.online then return a.online end
                local an,bn=A.lower(A.display(a.owner)),A.lower(A.display(b.owner))
                if an~=bn then return an<bn end
                return a.owner<b.owner
            end)
            rows[#rows+1]=group
        end
    end
    table.sort(rows,function(a,b)
        local an,bn=A.lower(a.recipe.name),A.lower(b.recipe.name)
        if an~=bn then return an<bn end
        return a.key<b.key
    end)
    return rows
end
function A.recipeGroups(query,profession)
    return collectRecipeGroups(query,nil,profession)
end
function A.recipeGroup(key)
    if not key then return end
    return collectRecipeGroups("",tostring(key))[1]
end
