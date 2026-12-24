local _, A = ...
-- Curated help objectives for Forever, not an automatic quest-completion tracker.
-- Entries: stable ID, menu label, location, optional dungeon ID, optional hint.
-- Equivalent farming routes can share a canonical match key while retaining separate locations.
local function item(id,label,place,dungeon,hint,match,title)
    return {id=id,label=label,place=place or "",dungeon=dungeon or "",hint=hint or "",match=match or id,title=title or label}
end
A.endgameDungeonIDs={"brd","lbrs","ubrs","stratlive","stratud","strat","scholo","dme","dmw","dmn","dire","st"}
A.endgameDungeons={}
for _,id in ipairs(A.endgameDungeonIDs) do A.endgameDungeons[id]=true end
function A.faction()
    local faction=A.str(A.safe(UnitFactionGroup,"player"))
    if faction=="Horde" or faction=="Alliance" then return faction end
    return "Horde"
end
function A.classFile()
    local _,file=A.safe(UnitClass,"player")
    return A.str(file)
end
local onyxia={
    Horde={
        item("onyh_start","Blood and Thunder / Warlord's Command","Badlands","", "Start the quest chain in Kargath."),
        item("onyh_lbrs","Warlord's Command","Lower Blackrock Spire","lbrs","Three bosses and the Blackrock documents."),
        item("onyh_rend","For The Horde!","Upper Blackrock Spire","ubrs","Rend Blackhand."),
        item("onyh_rexxar","Rexxar / Testament of Rexxar","Desolace / Western Plaguelands"),
        item("onyh_eyes","Oculus Illusions","Upper Blackrock Spire","ubrs","Collect dragonspawn eyes."),
        item("onyh_ember","Emberstrife","Dustwallow Marsh"),
        item("onyh_chronalis","Test of Skulls: Chronalis","Tanaris"),
        item("onyh_scryer","Test of Skulls: Scryer","Winterspring"),
        item("onyh_somnus","Test of Skulls: Somnus","Swamp of Sorrows"),
        item("onyh_axtroz","Test of Skulls: Axtroz","Wetlands"),
        item("onyh_blood","Blood of the Black Dragon Champion","Upper Blackrock Spire","ubrs","General Drakkisath.")
    },
    Alliance={
        item("onya_dragonkin","Dragonkin Menace","Burning Steppes"),
        item("onya_masters","The True Masters","Burning Steppes / Redridge / Stormwind"),
        item("onya_windsor","Marshal Windsor / Abandoned Hope","Blackrock Depths","brd"),
        item("onya_note","A Crumpled Up Note","Blackrock Depths","brd"),
        item("onya_shred","A Shred of Hope","Blackrock Depths","brd"),
        item("onya_jail","Jail Break!","Blackrock Depths","brd","Windsor escort."),
        item("onya_masq","The Great Masquerade","Stormwind"),
        item("onya_eye","The Dragon's Eye","Winterspring"),
        item("onya_amulet","Drakefire Amulet","Upper Blackrock Spire","ubrs","General Drakkisath.")
    }
}
local access={
    seal={
        item("seal_gems","Seal of Ascension: gemstones and seal","Lower Blackrock Spire","lbrs"),
        item("seal_ember","Seal of Ascension: Emberstrife","Dustwallow Marsh")
    },
    shadow={
        item("shadow_start","Dark Iron Legacy: start","Blackrock Mountain"),
        item("shadow_key","Dark Iron Legacy: Ironfel / key","Blackrock Depths","brd")
    },
    crescent={item("crescent_pusillin","Pusillin / Crescent Key","Dire Maul East","dme")}
}
A.attunementGroups={
    {id="onyxia",label="Onyxia's Lair"},
    {id="seal",label="UBRS access — Seal of Ascension"},
    {id="shadow",label="BRD access — Shadowforge Key"},
    {id="crescent",label="Dire Maul access — Crescent Key"}
}
A.tierGroups={
    {id="t1",label="Bracers"},
    {id="t2",label="Belt & gloves"},
    {id="t3",label="Boots, legs & shoulders"},
    {id="t4",label="Helm & chest"}
}
local tier={
    t1={
        item("t1_samples_h","An Earnest Proposition: venom samples","Silithus"),
        item("t1_samples_a","An Earnest Proposition: blood samples","Winterspring"),
        item("t1_wrists","Tier 0 bracers / hand-in","Capital city")
    },
    t2={
        item("t2_device","A Supernatural Device","Gadgetzan"),
        item("t2_distiller","The Ectoplasmic Distiller: crafting materials","Gadgetzan"),
        item("t2_ash","The Ectoplasmic Distiller: volcanic ash","Burning Steppes"),
        item("t2_scorched","Hunting for Ectoplasm: scorched","Silithus"),
        item("t2_frozen","Hunting for Ectoplasm: frozen","Winterspring"),
        item("t2_stable","Hunting for Ectoplasm: stable","Eastern Plaguelands"),
        item("t2_magma","A Portable Power Source","Burning Steppes"),
        item("t2_rod","A Shifty Merchant: Fel Elemental Rod","Winterspring"),
        item("t2_handin","Just Compensation: tier 0 belt & gloves","Capital city")
    },
    t3={
        item("t3_plea","Dead Man's Plea — 45-minute run","Stratholme (Undead)","stratud"),
        item("t3_materials","Anthion's Strange Request: materials","Eastern Plaguelands"),
        item("t3_library","Anthion's Old Friend: library","Dire Maul North / West","dire"),
        item("t3_ogres_dm","Falrin's Vendetta: 25 Ogre Warbeads (DM North)","Dire Maul North","dmn","Collect 25 Ogre Warbeads per questholder.","falrin_warbeads","Falrin's Vendetta: 25 Ogre Warbeads"),
        item("t3_ogres_lbrs","Falrin's Vendetta: 25 Ogre Warbeads (LBRS)","Lower Blackrock Spire","lbrs","Collect 25 Ogre Warbeads per questholder.","falrin_warbeads","Falrin's Vendetta: 25 Ogre Warbeads"),
        item("t3_ogres_outdoor","Falrin's Vendetta: 25 Ogre Warbeads (outdoor)","Dire Maul outskirts, Feralas","","Collect 25 Ogre Warbeads per questholder.","falrin_warbeads","Falrin's Vendetta: 25 Ogre Warbeads"),
        item("t3_spectre","The Instigator's Enchantment: Jeering Spectre's Essence","Dire Maul West","dmw","Collect one essence from the ghosts."),
        item("t3_enchant","The Instigator's Enchantment: materials","Dire Maul"),
        item("t3_arena","The Challenge: Theldren / arena","Blackrock Depths","brd"),
        item("t3_handin","Anthion's Parting Words: set pieces","Capital city")
    },
    t4={
        item("t4_bodley","Bodley's Unfortunate Fate","Blackrock Mountain"),
        item("t4_incendius","Three Kings of Flame: Incendius","Blackrock Depths","brd"),
        item("t4_emberseer","Three Kings of Flame: Emberseer","Upper Blackrock Spire","ubrs"),
        item("t4_asharell","Three Kings of Flame: Asharell","Burning Steppes"),
        item("t4_brazier","Three Kings of Flame: Hallowed Brazier","Argent Dawn quartermaster"),
        item("t4_alcaz","I See Alcaz Island In Your Future...","Alcaz Island"),
        item("t4_bracers_lbrs","Final Preparations: Blackrock bracers (LBRS)","Lower Blackrock Spire","lbrs","","final_blackrock_bracers","Final Preparations: Blackrock bracers"),
        item("t4_bracers_ubrs","Final Preparations: Blackrock bracers (UBRS)","Upper Blackrock Spire","ubrs","","final_blackrock_bracers","Final Preparations: Blackrock bracers"),
        item("t4_flask","Final Preparations: Flask of Supreme Power","Alchemy"),
        item("t4_valthalak","Mea Culpa, Lord Valthalak","Upper Blackrock Spire","ubrs"),
        item("t4_handin","Saving the Best for Last: helm & chest","Capital city")
    }
}
local relics={
    sword={name="Brilliant Sword of Zealotry",place="Tyr's Hand",boss="Jarien and Sothos",bossPlace="Stratholme (Living)",dungeon="stratlive"},
    village={name="Starbreeze Village Relic",place="Winterspring",boss="Isalien",bossPlace="Dire Maul East",dungeon="dme"},
    druid={name="Druidical Remains",place="Silithus",boss="Mor Grayhoof",bossPlace="Lower Blackrock Spire",dungeon="lbrs"},
    ashes={name="Soul Ashes of the Banished",place="Purgation Isle",boss="Kormok",bossPlace="Scholomance",dungeon="scholo"}
}
local classOrder={
    DRUID={"village","druid"},HUNTER={"sword","ashes"},MAGE={"druid","sword"},PALADIN={"ashes","druid"},
    PRIEST={"ashes","sword"},ROGUE={"sword","village"},SHAMAN={"ashes","druid"},
    WARLOCK={"village","ashes"},WARRIOR={"druid","village"}
}
local classObjectives={}
for key,r in pairs(relics) do
    classObjectives[key]={
        item("t4_relic1_"..key,"Components of Importance: "..r.name,r.place),
        item("t4_boss1_"..key,"Left amulet piece: "..r.boss,r.bossPlace,r.dungeon),
        item("t4_relic2_"..key,"More Components: "..r.name,r.place),
        item("t4_boss2_"..key,"Right amulet piece: "..r.boss,r.bossPlace,r.dungeon)
    }
end
A.objectiveIndex={}
local function index(group,items,kind)
    for _,v in ipairs(items) do v.group=group;v.kind=kind;A.objectiveIndex[v.id]=v end
end
for _,list in pairs(onyxia) do index("onyxia",list,"Attunement") end
for key,list in pairs(access) do index(key,list,"Attunement") end
for key,list in pairs(tier) do index(key,list,"Tier 0.5") end
for _,list in pairs(classObjectives) do index("t4",list,"Tier 0.5") end
function A.objectives(kind,group,faction,classFile)
    if kind=="Attunement" then
        if group=="onyxia" then return onyxia[faction] or {} end
        return access[group] or {}
    end
    if kind~="Tier 0.5" then return {} end
    if group=="t1" then
        local rows={}
        if faction~="Alliance" then rows[#rows+1]=tier.t1[1] end
        if faction~="Horde" then rows[#rows+1]=tier.t1[2] end
        rows[#rows+1]=tier.t1[3]
        return rows
    end
    if group~="t4" then return tier[group] or {} end
    local list={}
    for i=1,5 do list[#list+1]=tier.t4[i] end
    local order=classOrder[classFile]
    if order then
        local first,second=classObjectives[order[1]],classObjectives[order[2]]
        list[#list+1]=first[1];list[#list+1]=first[2];list[#list+1]=tier.t4[6]
        list[#list+1]=second[3];list[#list+1]=second[4]
    else
        for _,r in pairs(classObjectives) do list[#list+1]=r[1];list[#list+1]=r[2];list[#list+1]=r[3];list[#list+1]=r[4] end
        list[#list+1]=tier.t4[6]
    end
    for i=7,#tier.t4 do list[#list+1]=tier.t4[i] end
    return list
end
function A.groupOptions(kind)
    if kind=="Attunement" then return A.attunementGroups end
    if kind=="Tier 0.5" then return A.tierGroups end
    if kind=="Dungeon" then
        local choices={}
        for _,id in ipairs(A.endgameDungeonIDs) do
            local d=A.dungeonByID[id]
            choices[#choices+1]={id=id,label=d[2]}
        end
        return choices
    end
    return {}
end
function A.groupLabel(kind,id)
    for _,g in ipairs(A.groupOptions(kind)) do if g.id==id then return g.label end end
    return ""
end
function A.requestContext(kind,group,objective,custom)
    if kind=="Attunement" or kind=="Tier 0.5" then
        local o=A.objectiveIndex[objective]
        if not o or o.kind~=kind or o.group~=group then return nil end
        return o.title,o.place,o.dungeon
    elseif kind=="Dungeon" then
        local d=A.dungeonByID[group]
        if not d or not A.endgameDungeons[group] then return nil end
        return d[2],d[2],group
    end
    custom=A.clean(custom,100)
    if custom=="" then return nil end
    return custom,"",""
end

-- Only explicitly identical objectives are grouped; same dungeon alone is not enough.
function A.objectiveKey(id)
    local o=id and A.objectiveIndex[id]
    return o and o.match or nil
end
