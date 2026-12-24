local _, A = ...
-- Recommended play ranges, not server-enforced minimum entry levels.
A.dungeons = {
    {"rfc","Ragefire Chasm",13,20,{"rfc","ragefire chasm","ragefire"}},
    {"wc","Wailing Caverns",17,25,{"wc","wailing caverns"}},
    {"dm","Deadmines",18,26,{"deadmines","dead mines","vc"}},
    {"sfk","Shadowfang Keep",22,30,{"sfk","shadowfang keep","shadowfang"}},
    {"stocks","The Stockade",23,32,{"stockade","stockades","stocks"}},
    {"bfd","Blackfathom Deeps",23,32,{"bfd","blackfathom deeps","blackfathom"}},
    {"gnomer","Gnomeregan",28,38,{"gnomeregan","gnomer","gnomergan"}},
    {"rfk","Razorfen Kraul",29,38,{"rfk","razorfen kraul"}},
    {"smgy","Scarlet Monastery: Graveyard",28,37,{"sm gy","smgy","scarlet monastery graveyard","scarlet graveyard"}},
    {"smlib","Scarlet Monastery: Library",31,40,{"sm lib","smlib","sm library","scarlet monastery library"}},
    {"smarm","Scarlet Monastery: Armory",34,43,{"sm arm","smarm","sm arms","sm armory","scarlet monastery armory"}},
    {"smcath","Scarlet Monastery: Cathedral",36,45,{"sm cath","smcath","sm cathedral","scarlet monastery cathedral"}},
    {"sm","Scarlet Monastery",28,45,{"sm","scarlet monastery"}},
    {"rfd","Razorfen Downs",37,46,{"rfd","razorfen downs"}},
    {"ulda","Uldaman",40,49,{"ulda","uldaman"}},
    {"zf","Zul'Farrak",44,53,{"zf","zul farrak","zulfarrak"}},
    {"mara","Maraudon",45,55,{"mara","maraudon"}},
    {"st","Sunken Temple",50,60,{"sunken temple","temple of atal hakkar","atal hakkar","st"}},
    {"brd","Blackrock Depths",52,60,{"brd","blackrock depths"}},
    {"lbrs","Lower Blackrock Spire",55,60,{"lbrs","lower blackrock spire"}},
    {"ubrs","Upper Blackrock Spire",58,60,{"ubrs","upper blackrock spire"}},
    {"scholo","Scholomance",58,60,{"scholo","scholomance"}},
    {"stratud","Stratholme (Undead)",58,60,{"strat ud","strat undead","stratholme undead","dead side","strat dead"}},
    {"stratlive","Stratholme (Living)",58,60,{"strat live","strat living","strat scarlet","stratholme living","stratholme live"}},
    {"strat","Stratholme",58,60,{"strat","stratholme"}},
    {"dme","Dire Maul: East",55,60,{"dm east","dme","dire maul east"}},
    {"dmw","Dire Maul: West",57,60,{"dm west","dmw","dire maul west"}},
    {"dmn","Dire Maul: North",57,60,{"dm north","dmn","dire maul north","tribute run"}},
    {"dire","Dire Maul",55,60,{"dire maul"}}
}
A.dungeonByID = {}
for _,d in ipairs(A.dungeons) do A.dungeonByID[d[1]]=d end
function A.normal(s)
    return " " .. A.lower(A.clean(s,600)):gsub("[^%w]+"," "):gsub("%s+"," "):gsub("^ ",""):gsub(" $","") .. " "
end
function A.word(normal, phrase)
    return normal:find(" "..phrase.." ",1,true) ~= nil
end
function A.findDungeon(msg)
    local n = A.normal(msg)
    local found = {}
    for _,d in ipairs(A.dungeons) do
        for _,alias in ipairs(d[5]) do
            if A.word(n,alias) then found[d[1]]=d; break end
        end
    end
    if found.smgy or found.smlib or found.smarm or found.smcath then found.sm=nil end
    if found.dme or found.dmw or found.dmn then found.dire=nil end
    if found.stratud or found.stratlive then found.strat=nil end
    -- DM alone is ambiguous: distinguish by guild poster's level elsewhere or ask for full name.
    local result
    for _,d in pairs(found) do if result then return nil end; result=d end
    return result
end
