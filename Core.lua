local addonName, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Small wrappers so the addon works with both the modern C_ APIs and
-- the older global functions.
----------------------------------------------------------------------

function ns.GetSpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    elseif GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
end

function ns.GetSpellIcon(spellID)
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(spellID)
    elseif GetSpellTexture then
        return GetSpellTexture(spellID)
    end
end

-- Item names can be missing until the client has loaded them. In that
-- case we ask the server for the data and return nil; the window refreshes
-- when the data arrives (GET_ITEM_INFO_RECEIVED or ITEM_DATA_LOAD_RESULT,
-- depending on the client), and also retries by itself every second for a
-- while in case neither event comes.
local waiting, retries = false, 0

local function WaitForItems()
    if waiting or retries >= 30 then
        return
    end
    waiting = true
    C_Timer.After(1, function()
        waiting = false
        retries = retries + 1
        if ns.Refresh then
            ns.Refresh()
        end
    end)
end

function ns.OnItemDataReceived()
    retries = 0
end

function ns.GetItemName(itemID)
    local name
    if C_Item and C_Item.GetItemNameByID then
        name = C_Item.GetItemNameByID(itemID)
    end
    if not name and GetItemInfo then
        -- On older clients this call also asks the server for the item.
        name = GetItemInfo(itemID)
    end
    if not name then
        if C_Item and C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        end
        WaitForItems()
    end
    return name
end

function ns.GetItemIcon(itemID)
    if C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID)
    elseif GetItemIcon then
        return GetItemIcon(itemID)
    end
end

-- Count in bags and bank (the bank only counts once it has been opened).
function ns.GetItemCount(itemID)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID, true) or 0
    elseif GetItemCount then
        return GetItemCount(itemID, true) or 0
    end
    return 0
end

----------------------------------------------------------------------
-- Enchanting skill
----------------------------------------------------------------------

-- Returns skill, maxSkill, or nil if Enchanting is not learned.
-- GetProfessions may not list secondary skills on every client, so the
-- skill list is also read when it does not find Enchanting.
function ns.GetProfessionSkill()
    if GetProfessions and GetProfessionInfo then
        local list = { GetProfessions() }
        for i = 1, select("#", GetProfessions()) do
            local index = list[i]
            if index then
                local _, _, rank, maxRank, _, _, skillLine = GetProfessionInfo(index)
                if skillLine == ns.SKILL_LINE then
                    return rank, maxRank
                end
            end
        end
    end

    -- Skill list: match the localized name.
    if GetNumSkillLines and GetSkillLineInfo then
        local wanted = ns.GetSpellName(ns.PROFESSION_SPELL)
        for i = 1, GetNumSkillLines() do
            local name, isHeader, _, rank, _, _, maxRank = GetSkillLineInfo(i)
            if not isHeader and wanted and name == wanted then
                return rank, maxRank
            end
        end
    end
    return nil
end

----------------------------------------------------------------------
-- Route logic (no UI here, so it can be tested on its own)
----------------------------------------------------------------------

-- Index of the step to work on at this skill, or nil once at 300.
function ns.FindStepIndex(skill)
    for i, step in ipairs(ns.STEPS) do
        if skill < step.max then
            return i
        end
    end
    return nil
end

-- Crafts still needed to finish a step, assuming each craft gives
-- about the same number of points as the guide plans.
function ns.CraftsLeft(step, skill)
    local from = math.max(skill, step.min)
    if from >= step.max then
        return 0
    end
    local share = (step.max - from) / (step.max - step.min)
    return math.ceil(step.crafts * share)
end

-- Materials still needed for the rest of a step: { { itemID, need }, ... }
function ns.MaterialsLeft(step, skill)
    local crafts = ns.CraftsLeft(step, skill)
    local result = {}
    for _, mat in ipairs(step.mats) do
        local perCraft = mat[2] / step.crafts
        result[#result + 1] = { mat[1], math.ceil(perCraft * crafts) }
    end
    return result, crafts
end

-- Shopping list from the current skill to 300.
-- Parts the route makes itself (bolts, blasting powder, tubes...) are not
-- bought: their materials are already counted in the step that makes them.
-- When the route uses more of a part than it makes, the list adds a
-- "craft" entry for the extra parts and counts their materials too.
-- Returns { { itemID, need, kind }, ... } with kind "craft" or "buy",
-- extra crafts first, then materials in route order.
function ns.ShoppingList(skill)
    local list = {}
    local first = ns.FindStepIndex(skill)
    if not first then
        return list
    end

    local needs, order, made = {}, {}, {}
    local function Add(itemID, count)
        if count <= 0 then
            return
        end
        if not needs[itemID] then
            needs[itemID] = 0
            order[#order + 1] = itemID
        end
        needs[itemID] = needs[itemID] + count
    end

    for i = first, #ns.STEPS do
        local step = ns.STEPS[i]
        local mats, crafts = ns.MaterialsLeft(step, skill)
        for _, mat in ipairs(mats) do
            Add(mat[1], mat[2])
        end
        if step.product then
            made[step.product] = (made[step.product] or 0) + crafts
        end
    end

    local isPart = {}
    for _, part in ipairs(ns.PARTS or {}) do
        isPart[part.item] = true
        local missing = (needs[part.item] or 0) - (made[part.item] or 0) - ns.GetItemCount(part.item)
        if missing > 0 then
            -- "makes": parts made by one craft (Dust to Motes gives 3 motes)
            local crafts = math.ceil(missing / (part.makes or 1))
            list[#list + 1] = { part.item, crafts * (part.makes or 1), "craft" }
            for _, mat in ipairs(part.mats) do
                Add(mat[1], mat[2] * crafts)
            end
        end
    end

    -- Extra crafts in the order the route first uses each part.
    local position = {}
    for i, itemID in ipairs(order) do
        position[itemID] = i
    end
    table.sort(list, function(a, b)
        return (position[a[1]] or 0) < (position[b[1]] or 0)
    end)

    for _, itemID in ipairs(order) do
        if not isPart[itemID] then
            list[#list + 1] = { itemID, needs[itemID], "buy" }
        end
    end
    return list
end

-- The rod an enchant needs, and whether the player carries it. A better
-- rod does not replace another one: each enchant asks for its own rod.
-- Returns itemID, owned (or nil when the step needs no rod).
function ns.ToolForStep(step)
    if not step.tool then
        return nil
    end
    return step.tool, ns.GetItemCount(step.tool) > 0
end

local function SideOK(side)
    if not side or side == "AH" then
        return true
    end
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if not faction then
        return true
    end
    return (side == "A" and faction == "Alliance") or (side == "H" and faction == "Horde")
end

-- One line saying where to get a material, or nil.
function ns.MaterialSourceText(itemID)
    local src = ns.SOURCES and ns.SOURCES[itemID]
    if not src then
        return nil
    end
    local L = ns.L
    local parts = {}
    if src.drops then
        parts[#parts + 1] = string.format(L["MAT_DROPPED"], ns.DropText(src, 2))
    end
    local vendors = ns.VendorText(src.vendors, 2)
    if vendors ~= "" then
        parts[#parts + 1] = string.format(L["SOLD_BY_SHORT"], vendors)
    elseif src.vendors and #parts == 0 then
        parts[#parts + 1] = L["NO_VENDOR_FACTION"]
    end
    if src.note then
        parts[#parts + 1] = L[src.note]
    end
    return #parts > 0 and table.concat(parts, " ; ") or nil
end

-- The rank cap a trainer must teach for a skill: Apprentice trainers teach
-- up to 75, Journeyman trainers up to 150, and so on.
function ns.RankCapFor(skill)
    for _, rank in ipairs(ns.RANKS) do
        if (skill or 0) < rank.max then
            return rank.max
        end
    end
    return ns.MAX_SKILL
end

-- The trainers to name for a recipe needing "skill". Recipes from 150 up
-- are taught by the Artisan Enchanters (Kitta Firewind, Hgarth), who teach
-- Expert; Annora, who teaches Artisan in Uldaman, is named after them.
function ns.RecipeTrainerCap(skill)
    return math.min(ns.RankCapFor(skill), 225)
end

-- Skill needed to learn a recipe, from ns.RECIPES (nil if not listed).
local recipeSkill
function ns.RecipeSkill(spellID)
    if not recipeSkill then
        recipeSkill = {}
        for _, r in ipairs(ns.RECIPES) do
            recipeSkill[r.spell] = r.skill
        end
    end
    return recipeSkill[spellID]
end

-- "Name (Zone)" for up to "max" Enchanting trainers of the player's faction.
-- In WoW Forever an Enchanting trainer teaches every rank below its own
-- (t[4] is the highest skill cap it teaches): with "cap", only the trainers
-- who teach that rank are listed, the closest rank first.
-- With "rankOnly", trainers who do not teach that rank (t[6]: lowest rank
-- cap they teach) are left out: Annora teaches only Artisan, the Artisan
-- Enchanters only Expert.
function ns.TrainerText(max, cap, rankOnly)
    local list = {}
    for i, t in ipairs(ns.TRAINERS) do
        if SideOK(t[3]) and (not cap or t[4] >= cap) and not (rankOnly and cap and t[6] and cap < t[6]) then
            list[#list + 1] = { t = t, i = i }
        end
    end
    table.sort(list, function(a, b)
        if a.t[4] ~= b.t[4] then
            return a.t[4] < b.t[4]
        end
        return a.i < b.i
    end)
    local parts = {}
    for _, entry in ipairs(list) do
        if #parts >= (max or 3) then
            break
        end
        local t = entry.t
        local zone = ns.ZoneName(t[2])
        local name = ns.LocName(t[1])
        if zone and t[5] and ns.L[t[5]] then
            -- e.g. Annora: inside Uldaman, once the scorpions are cleared
            zone = zone .. ns.L[t[5]]
        end
        parts[#parts + 1] = zone and string.format("%s (%s)", name, zone) or name
    end
    return table.concat(parts, ns.L["OR"])
end

-- Lines saying where to learn a recipe from ns.RECIPES.
function ns.RecipeHowText(recipe, maxLines)
    if recipe.source == "known" then
        return ns.L["SOURCE_KNOWN_START"]
    elseif recipe.source == "trainer" then
        local trainers = ns.TrainerText(2, ns.RecipeTrainerCap(recipe.skill))
        return trainers ~= "" and string.format(ns.L["SOURCE_TRAINER_AT"], trainers) or ns.L["SOURCE_TRAINER"]
    elseif recipe.source == "quest" then
        local quest = ns.QuestText(recipe)
        return quest and string.format(ns.L["FROM_QUEST"], quest) or ns.L["SOURCE_UNKNOWN"]
    elseif recipe.source == "unknown" then
        return ns.L["SOURCE_UNKNOWN"]
    end
    local name = ns.GetItemName(recipe.item) or ns.L["LOADING"]
    local where = ns.RecipeSourceText(recipe.item, maxLines)
    return where and (name .. "\n" .. where) or name
end

-- Materials of a recipe, then one line per material saying where to get
-- it. Empty when the recipe has no materials in ns.RECIPES.
function ns.RecipeMatsText(recipe)
    if not recipe.mats then
        return nil
    end
    local L = ns.L
    local names, lines = {}, {}
    for _, mat in ipairs(recipe.mats) do
        local name = ns.GetItemName(mat[1]) or L["LOADING"]
        names[#names + 1] = string.format(L["MAT_COUNT"], mat[2], name)
        local where = ns.MaterialSourceText(mat[1])
        if where then
            lines[#lines + 1] = string.format(L["MAT_WHERE"], name, where)
        end
    end
    local head = string.format(L["MATS"], table.concat(names, ", "))
    if recipe.makes and recipe.makes > 1 then
        head = head .. " " .. string.format(L["MAKES"], recipe.makes)
    end
    table.insert(lines, 1, head)
    return table.concat(lines, "\n")
end

-- Some recipes exist once per faction (the Faction Banner): skip the other
-- faction's copy.
function ns.RecipeForPlayer(recipe)
    return SideOK(recipe.side)
end

function ns.KnowsRecipe(spellID)
    if IsPlayerSpell and IsPlayerSpell(spellID) then
        return true
    end
    if IsSpellKnown and IsSpellKnown(spellID) then
        return true
    end
    -- Names seen in the Enchanting window (saved per character).
    local known = ns.charDB and ns.charDB.known
    if known and next(known) then
        local name = ns.GetSpellName(spellID)
        return name ~= nil and known[name] == true
    end
    return false
end

-- Reads the recipes listed in the open Enchanting window and remembers
-- their names, so known recipes show as known even on clients where
-- IsPlayerSpell does not report profession spells.
function ns.ScanKnownRecipes()
    if not ns.charDB then
        return
    end
    local found = {}
    local count = 0
    if GetNumCrafts and GetCraftInfo and _G.CraftFrame and _G.CraftFrame:IsShown() then
        local line = GetCraftDisplaySkillLine and GetCraftDisplaySkillLine()
        if line and line == ns.GetSpellName(ns.PROFESSION_SPELL) then
            for i = 1, GetNumCrafts() do
                local name, _, kind = GetCraftInfo(i)
                if name and kind ~= "header" then
                    found[name] = true
                    count = count + 1
                end
            end
        end
    elseif GetNumTradeSkills and GetTradeSkillInfo and GetTradeSkillLine then
        local line = GetTradeSkillLine()
        if line and line == ns.GetSpellName(ns.PROFESSION_SPELL) then
            for i = 1, GetNumTradeSkills() do
                local name, kind = GetTradeSkillInfo(i)
                if name and kind ~= "header" then
                    found[name] = true
                    count = count + 1
                end
            end
        end
    end
    if count > 0 then
        ns.charDB.known = found
    end
end

----------------------------------------------------------------------
-- Open next to the profession window
----------------------------------------------------------------------

-- Enchanting opens the Craft window on Classic clients and the trade skill
-- window on others: use whichever is on screen.
local function ProfessionFrame()
    local craft = _G.CraftFrame
    if craft and craft:IsShown() then
        return craft
    end
    return _G.ProfessionsFrame or _G.TradeSkillFrame or craft
end

local function CraftOpen()
    return _G.CraftFrame ~= nil and _G.CraftFrame:IsShown()
end

local function IsOurProfessionOpen()
    if CraftOpen() and GetCraftDisplaySkillLine then
        local name = GetCraftDisplaySkillLine()
        return name ~= nil and name == ns.GetSpellName(ns.PROFESSION_SPELL)
    end
    if C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo then
        local info = C_TradeSkillUI.GetBaseProfessionInfo()
        if info then
            if info.professionID == ns.SKILL_LINE or info.skillLineID == ns.SKILL_LINE then
                return true
            end
            local name = ns.GetSpellName(ns.PROFESSION_SPELL)
            if name and info.professionName == name then
                return true
            end
            return false
        end
    end
    if GetTradeSkillLine then
        local name = GetTradeSkillLine()
        return name ~= nil and name == ns.GetSpellName(ns.PROFESSION_SPELL)
    end
    return false
end

local autoOpened = false
local watcher, seenOpen, lastKey, suspended

-- Which profession the profession window shows (nil while it loads).
local function CurrentProfessionKey()
    if CraftOpen() and GetCraftDisplaySkillLine then
        local name = GetCraftDisplaySkillLine()
        return name and ("craft:" .. name) or nil
    end
    if C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo then
        local info = C_TradeSkillUI.GetBaseProfessionInfo()
        if info then
            return info.professionID or info.skillLineID or info.professionName
        end
    end
    if GetTradeSkillLine then
        return GetTradeSkillLine()
    end
    return nil
end

local function StopWatching()
    if watcher then
        watcher:Cancel()
        watcher = nil
    end
    seenOpen, lastKey = false, nil
end

local function OnProfessionClosed()
    if autoOpened and ns.HideAutoOpened then
        ns.HideAutoOpened()
    end
    autoOpened = false
    -- Closing the profession window closes the assistants with it. A
    -- window hidden for another profession stays closed, unless something
    -- else still wants it open (Fishing: the pole is still equipped).
    if suspended and ns.KeepAfterProfession and ns.KeepAfterProfession() and ns.ResumeWindow then
        ns.ResumeWindow()
    end
    suspended = false
    StopWatching()
end

-- A window already on screen for our profession (opened by hand, or
-- shown again on its tab) now follows the profession window and closes
-- with it.
local function Adopt()
    if not (ns.KeepAfterProfession and ns.KeepAfterProfession()) then
        autoOpened = true
    end
end

-- The profession window can switch from one profession to another with
-- its own tabs without closing. So while it is open, only the assistant of
-- the profession it shows stays on screen: ours opens next to it (or where
-- the player moved it) on our tab, and for any other tab the copy we
-- opened closes, while a window the player opened himself (minimap
-- button, command) is hidden until our tab comes back. Closing the
-- profession window closes the assistants with it. This runs only when the
-- shown profession changes, so the player can still open our window by
-- hand on another tab.
local function SyncWithProfession()
    local anchor = ProfessionFrame()
    local shown = anchor and anchor:IsShown()
    if not shown then
        if seenOpen then
            OnProfessionClosed()
        end
        return
    end
    seenOpen = true
    local key = CurrentProfessionKey()
    if key == nil or key == lastKey then
        return
    end
    lastKey = key
    if IsOurProfessionOpen() then
        if suspended then
            if ns.ResumeWindow then
                ns.ResumeWindow()
            end
            suspended = false
            Adopt()
        elseif ns.db.autoOpen and not autoOpened then
            if ns.IsWindowShown and ns.IsWindowShown() then
                Adopt()
            elseif ns.ShowNextTo then
                autoOpened = ns.ShowNextTo(anchor)
            end
        end
    elseif autoOpened then
        if ns.HideAutoOpened then
            ns.HideAutoOpened()
        end
        autoOpened = false
    elseif ns.SuspendWindow and ns.SuspendWindow() then
        suspended = true
    end
end

local function OnProfessionShown()
    SyncWithProfession()
    if not watcher and C_Timer and C_Timer.NewTicker then
        watcher = C_Timer.NewTicker(0.25, SyncWithProfession)
    end
end

ns.OnProfessionShown, ns.OnProfessionClosed = OnProfessionShown, OnProfessionClosed

----------------------------------------------------------------------
-- Gear to craft and wear
----------------------------------------------------------------------

local WEAPON, ARMOR = 2, 4
local STAFF, WAND = 10, 19
local LIBRAM, IDOL, TOTEM = 7, 8, 9
local WAND_CLASSES = { MAGE = true, PRIEST = true, WARLOCK = true }
local STAFF_CLASSES = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, SHAMAN = true }
local HOLDABLE_CLASSES = { MAGE = true, PRIEST = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true }
local RELIC_CLASSES = { [LIBRAM] = "PALADIN", [IDOL] = "DRUID", [TOTEM] = "SHAMAN" }

-- Can this class make good use of the item? Wands for the wand users,
-- staves and off-hand items for the spellcasters, each relic for its class,
-- trinkets for everyone.
local function Suits(class, classID, subClassID, equipLoc)
    if classID == WEAPON then
        if subClassID == WAND then
            return WAND_CLASSES[class] or false
        end
        if subClassID == STAFF then
            return STAFF_CLASSES[class] or false
        end
        return false
    end
    if classID ~= ARMOR then
        return false
    end
    if equipLoc == "INVTYPE_TRINKET" then
        return true
    end
    if equipLoc == "INVTYPE_HOLDABLE" then
        return HOLDABLE_CLASSES[class] or false
    end
    if RELIC_CLASSES[subClassID] then
        return RELIC_CLASSES[subClassID] == class
    end
    return false
end

local function ItemInfoInstant(itemID)
    local getter = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if not getter then
        return nil
    end
    local _, _, _, equipLoc, _, classID, subClassID = getter(itemID)
    return classID, subClassID, equipLoc
end

local SLOT_IDS = {
    INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_RELIC = { 18 }, INVTYPE_2HWEAPON = { 16 },
    INVTYPE_HOLDABLE = { 17 }, INVTYPE_TRINKET = { 13, 14 },
}

local function RequiredLevel(itemID)
    local getter = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not getter then
        return nil
    end
    local _, _, _, _, minLevel = getter(itemID)
    return minLevel
end

local function IsEquipped(itemID)
    local check = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
    return check and check(itemID) and true or false
end

-- True when the player already has this piece (worn, in the bags or the
-- bank), or already wears something of the same or higher level in that slot.
local function AlreadyCovered(itemID, equipLoc, reqLevel)
    if IsEquipped(itemID) or ns.GetItemCount(itemID) > 0 then
        return true
    end
    local slots = SLOT_IDS[equipLoc] or {}
    local covered = 0
    for _, slot in ipairs(slots) do
        local worn = GetInventoryItemID and GetInventoryItemID("player", slot)
        local level = worn and RequiredLevel(worn)
        if level and level >= reqLevel then
            covered = covered + 1
        end
    end
    return #slots > 0 and covered == #slots
end

local recipeBySpell
local function RecipeOf(spell)
    if not recipeBySpell then
        recipeBySpell = {}
        for _, recipe in ipairs(ns.RECIPES) do
            recipeBySpell[recipe.spell] = recipe
        end
    end
    return recipeBySpell[spell]
end

-- Up to "count" pieces the player can craft now and wear soon, one per slot.
-- Pieces the player already has, or slots already filled with gear of the
-- same or higher level, are left out. Pieces whose recipe is known, that
-- still give skill points, and of better quality come first.
-- Returns { { spell, item, level, quality, recipe, known }, ... }
function ns.GearSuggestions(skill, count)
    if not ns.GEAR or not UnitClass then
        return {}
    end
    local _, class = UnitClass("player")
    local level = UnitLevel and UnitLevel("player") or 1
    local best = {}
    for _, g in ipairs(ns.GEAR) do
        local spell, item, green, reqLevel, quality = g[1], g[2], g[3], g[4], g[5]
        local recipe = RecipeOf(spell)
        if recipe and ns.RecipeForPlayer(recipe) and recipe.skill <= skill
            and reqLevel <= level + 3 and reqLevel >= level - 4 then
            local classID, subClassID, equipLoc = ItemInfoInstant(item)
            if classID and Suits(class, classID, subClassID, equipLoc)
                and not AlreadyCovered(item, equipLoc, reqLevel) then
                local known = ns.KnowsRecipe(spell)
                local score = (known and 1000 or 0) + ((green == 0 or skill < green) and 100 or 0)
                    + quality * 10 + reqLevel
                local slot = equipLoc or tostring(classID)
                if not best[slot] or best[slot].score < score then
                    best[slot] = { spell = spell, item = item, level = reqLevel, quality = quality,
                        recipe = recipe, known = known, score = score }
                end
            end
        end
    end
    local list = {}
    for _, entry in pairs(best) do
        list[#list + 1] = entry
    end
    table.sort(list, function(a, b) return a.score > b.score end)
    while #list > (count or 3) do
        table.remove(list)
    end
    return list
end

-- The rank to train next, if the player is close to their current cap
-- and allowed to train it. Returns the rank table or nil.
function ns.NextRankHint(skill, maxSkill)
    if maxSkill >= ns.MAX_SKILL then
        return nil
    end
    for _, rank in ipairs(ns.RANKS) do
        if rank.max > maxSkill then
            if skill >= rank.learnAt then
                return rank
            end
            return nil
        end
    end
    return nil
end

----------------------------------------------------------------------
-- Saved settings
----------------------------------------------------------------------

local defaults = {
    shown = true,
    tab = "step",
    hideDone = false,
    hideKnown = false,
    autoOpen = true,
    showPrices = true,
}

local function InitDB()
    EnchantingAssistantDB = EnchantingAssistantDB or {}
    for key, value in pairs(defaults) do
        if EnchantingAssistantDB[key] == nil then
            EnchantingAssistantDB[key] = value
        end
    end
    ns.db = EnchantingAssistantDB
    EnchantingAssistantCharDB = EnchantingAssistantCharDB or {}
    ns.charDB = EnchantingAssistantCharDB
end

----------------------------------------------------------------------
-- Chat output
----------------------------------------------------------------------

function ns.Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffa98bff" .. L["TITLE"] .. "|r: " .. text)
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local refreshQueued = false

-- Many events can fire at once (looting, crafting); refresh once.
function ns.QueueRefresh()
    if refreshQueued then
        return
    end
    refreshQueued = true
    C_Timer.After(0.2, function()
        refreshQueued = false
        if ns.Refresh then
            ns.Refresh()
        end
    end)
end

-- Some events do not exist in every client; skip those quietly.
local function SafeRegister(event)
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
        ns.OnItemDataReceived()
        ns.QueueRefresh()
        return
    end
    if event == "TRADE_SKILL_SHOW" or event == "CRAFT_SHOW" then
        C_Timer.After(0, OnProfessionShown)
        C_Timer.After(0.3, ns.ScanKnownRecipes)
        ns.QueueRefresh()
        return
    elseif event == "TRADE_SKILL_CLOSE" or event == "CRAFT_CLOSE" then
        -- With two windows (Craft and trade skill), only close when none
        -- is left on screen.
        C_Timer.After(0, function()
            local f = _G.CraftFrame
            local t = _G.ProfessionsFrame or _G.TradeSkillFrame
            if not ((f and f:IsShown()) or (t and t:IsShown())) then
                OnProfessionClosed()
            end
        end)
        return
    elseif event == "CRAFT_UPDATE" or event == "TRADE_SKILL_UPDATE" or event == "TRADE_SKILL_LIST_UPDATE" then
        ns.ScanKnownRecipes()
        ns.QueueRefresh()
        return
    end
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitDB()
    elseif event == "PLAYER_LOGIN" then
        ns.CreateUI()
        if ns.db.shown then
            ns.ShowWindow()
        end
    else
        ns.QueueRefresh()
    end
end)

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
SafeRegister("SKILL_LINES_CHANGED")
SafeRegister("CHAT_MSG_SKILL")
SafeRegister("BAG_UPDATE_DELAYED")
SafeRegister("BANKFRAME_OPENED")
SafeRegister("GET_ITEM_INFO_RECEIVED")
SafeRegister("ITEM_DATA_LOAD_RESULT")
SafeRegister("TRADE_SKILL_LIST_UPDATE")
SafeRegister("PLAYER_LEVEL_UP")
SafeRegister("TRADE_SKILL_SHOW")
SafeRegister("TRADE_SKILL_CLOSE")
SafeRegister("TRADE_SKILL_UPDATE")
SafeRegister("CRAFT_SHOW")
SafeRegister("CRAFT_CLOSE")
SafeRegister("CRAFT_UPDATE")
SafeRegister("LEARNED_SPELL_IN_TAB")

----------------------------------------------------------------------
-- Slash commands and addon compartment
----------------------------------------------------------------------

SLASH_ENCHANTINGASSISTANT1 = "/ench"
SLASH_ENCHANTINGASSISTANT2 = "/enchantement"
SLASH_ENCHANTINGASSISTANT3 = "/enchanting"
SlashCmdList["ENCHANTINGASSISTANT"] = function(msg)
    msg = strlower(strtrim(msg or ""))
    if msg == "list" or msg == "courses" or msg == "shop" or msg == "liste" then
        ns.ShowWindow("shop")
    elseif msg == "recipes" or msg == "recettes" then
        ns.ShowWindow("recipes")
    elseif msg == "reset" then
        ns.ResetPosition()
        if ns.ResetNewsPosition then
            ns.ResetNewsPosition()
        end
        ns.Print(L["RESET_DONE"])
    elseif msg == "minimap" or msg == "minicarte" then
        local m = ns.db.minimap or {}
        ns.SetMinimapButtonShown(m.hide == true)
    elseif msg == "news" or msg == "nouveautes" or msg == "nouveautés" then
        ns.ToggleNews()
    elseif msg == "help" or msg == "aide" or msg == "?" then
        ns.Print(L["HELP"])
    else
        ns.ToggleWindow()
    end
end

function EnchantingAssistant_OnAddonCompartmentClick()
    ns.ToggleWindow()
end
