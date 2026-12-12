local _, ns = ...
local L = ns.L

local QUALITY_HEX = { [0] = "ff9d9d9d", "ffffffff", "ff1eff00", "ff0070dd", "ffa335ee", "ffff8000" }

----------------------------------------------------------------------
-- Look and layout
----------------------------------------------------------------------

local WIDTH, HEIGHT = 380, 620
local PAD = 14
local INNER = WIDTH - PAD * 2
local ROW_HEIGHT = 34
local WHITE = "Interface\\Buttons\\WHITE8X8"
local LOGO = "Interface\\AddOns\\EnchantingAssistant\\Media\\Logo"
ns.OPTIONS = { logo = LOGO, angle = 335, checks = {
    { "AUTO_OPEN", function() return ns.db.autoOpen end, function(v) ns.db.autoOpen = v end },
    { "SHOW_PRICES", function() return ns.db.showPrices ~= false end,
        function(v) ns.db.showPrices = v; ns.QueueRefresh() end },
} }
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Default palette; Theme.lua replaces it with the "Atelier" colors.
local C = {
    bg         = { 0.055, 0.065, 0.075, 0.97 },
    border     = { 0.72, 0.20, 0.20, 1 },
    header     = { 0.100, 0.115, 0.130, 1 },
    card       = { 0.085, 0.100, 0.115, 0.92 },
    cardBorder = { 0.24, 0.28, 0.32, 1 },
    banner     = { 0.42, 0.10, 0.11, 0.95 },
    gold       = { 0.98, 0.90, 0.80 },
    text       = { 0.94, 0.95, 0.96 },
    muted      = { 0.62, 0.68, 0.72 },
    green      = { 0.42, 0.86, 0.48 },
    red        = { 0.95, 0.40, 0.38 },
    barBg      = { 0, 0, 0, 0.5 },
    skillBar   = { 0.85, 0.24, 0.24 },
    tabOn      = { 0.16, 0.19, 0.22, 1 },
    tabOff     = { 0.07, 0.085, 0.10, 1 },
}
for key, value in pairs(ns.THEME.colors) do
    C[key] = value
end

local frame
local ui = {}
local BuildRecipesPage, RefreshRecipesPage

----------------------------------------------------------------------
-- Building blocks
----------------------------------------------------------------------

local function Paint(f, bg, border)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(border or bg))
end

local function Box(parent, bg, border)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Paint(f, bg, border)
    return f
end

local function Text(parent, font, color, wrapWidth)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    ns.ThemeFont(t, font)
    t:SetJustifyH("LEFT")
    t:SetTextColor(unpack(color or C.text))
    if wrapWidth then
        t:SetWidth(wrapWidth)
        t:SetWordWrap(true)
    else
        t:SetWordWrap(false)
    end
    return t
end

local function Bar(parent, height, color)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetHeight(height)
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(unpack(color))
    bar:SetMinMaxValues(0, 1)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(unpack(C.barBg))
    return bar
end

-- An icon with a thin border, cropped like modern action buttons.
local function Icon(parent, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)
    local edge = holder:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(unpack(C.cardBorder))
    local tex = holder:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", -1, 1)
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    holder.texture = tex
    return holder
end

local function ShowTooltip(owner)
    if not owner.tipID then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if owner.tipKind == "item" then
        GameTooltip:SetItemByID(owner.tipID)
        if owner.isMaterial and ns.PriceTooltip then
            ns.PriceTooltip(GameTooltip, owner.tipID)
            GameTooltip:Show()
        end
    else
        GameTooltip:SetSpellByID(owner.tipID)
    end
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end

-- Material row: icon, name, have / need, and a thin progress bar.
local function MaterialRow(parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, ROW_HEIGHT)
    row:EnableMouse(true)

    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.05)
    hover:Hide()

    row.icon = Icon(row, 26)
    row.icon:SetPoint("LEFT", 4, 0)

    row.count = Text(row, "GameFontHighlight")
    row.count:SetPoint("TOPRIGHT", -6, -5)
    row.count:SetJustifyH("RIGHT")

    row.price = Text(row, "GameFontHighlightSmall", C.muted)
    row.price:SetPoint("RIGHT", row.count, "LEFT", -10, 0)
    row.price:SetJustifyH("RIGHT")

    row.name = Text(row, "GameFontHighlight")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 1)
    row.name:SetPoint("RIGHT", row.price, "LEFT", -8, 0)

    row.bar = Bar(row, 4, C.green)
    row.bar:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 8, 1)
    row.bar:SetPoint("RIGHT", row, "RIGHT", -6, 0)

    row:SetScript("OnEnter", function(self)
        hover:Show()
        ShowTooltip(self)
    end)
    row:SetScript("OnLeave", function()
        hover:Hide()
        HideTooltip()
    end)
    return row
end

local function FillMaterialRow(row, itemID, need, kind)
    local have = ns.GetItemCount(itemID)
    row.icon.texture:SetTexture(ns.GetItemIcon(itemID) or QUESTION)
    row.name:SetText(ns.GetItemName(itemID) or L["LOADING"])
    row.tipKind, row.tipID = "item", itemID
    row.isMaterial = kind ~= "craft"
    row.price:SetText("")
    row:Show()
    if kind ~= "craft" and have < need and ns.AuctionPrice then
        -- Cost of the missing units at the auction house, when known.
        local price = ns.AuctionPrice(itemID)
        if price then
            row.price:SetText("~" .. ns.Money(price * (need - have)))
        end
    end
    if kind == "craft" then
        -- Extra parts to make: "need" already takes the bags into account.
        row.count:SetText(string.format(L["CRAFT_EXTRA"], need))
        row.count:SetTextColor(unpack(C.gold))
        row.bar:SetStatusBarColor(unpack(C.skillBar))
        row.bar:SetValue(0)
        return false
    end
    row.count:SetText(string.format("%d / %d", have, need))
    local done = have >= need
    local color = done and C.green or C.red
    row.count:SetTextColor(unpack(color))
    row.bar:SetStatusBarColor(unpack(done and C.green or C.skillBar))
    row.bar:SetValue(need > 0 and math.min(have / need, 1) or 1)
    return done
end

-- Flat button with a hover highlight.
local function FlatButton(parent, width, height, label)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height)
    Paint(b, C.tabOff, C.cardBorder)
    b.label = Text(b, "GameFontNormal", C.gold)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(C.tabOn)) end)
    b:SetScript("OnLeave", function(self)
        if not self.selected then
            self:SetBackdropColor(unpack(C.tabOff))
        end
    end)
    return b
end

----------------------------------------------------------------------
-- Window shell: header, skill bar, rank banner, tabs
----------------------------------------------------------------------

-- Saved from the window's screen position, so it is right even when the
-- window was glued to the profession window before being moved.
local function SavePosition()
    local left, top = frame:GetLeft(), frame:GetTop()
    if left and top then
        ns.db.position = { "TOPLEFT", "BOTTOMLEFT", left, top }
    else
        local point, _, relativePoint, x, y = frame:GetPoint()
        ns.db.position = { point, relativePoint, x, y }
    end
end

local function RestorePosition()
    frame:ClearAllPoints()
    local pos = ns.db.position
    if pos then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
    end
end

function ns.ResetPosition()
    ns.db.position = nil
    if frame then
        RestorePosition()
    end
end

local function BuildShell()
    frame = CreateFrame("Frame", "EnchantingAssistantFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    Paint(frame, C.bg, C.border)
    ns.ThemeDecorate(frame)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    frame:Hide()

    -- Header
    local header = Box(frame, C.header, C.header)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(58)
    local line = header:CreateTexture(nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    line:SetColorTexture(unpack(C.border))

    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetSize(42, 42)
    logo:SetPoint("LEFT", 10, 0)
    logo:SetTexture(LOGO)

    ui.title = Text(header, "GameFontNormalLarge", C.gold)
    ui.title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -4)
    ui.title:SetText(L["TITLE"])

    ui.subtitle = Text(header, "GameFontHighlightSmall", C.muted)
    ui.subtitle:SetPoint("TOPLEFT", ui.title, "BOTTOMLEFT", 0, -4)
    ui.subtitle:SetText(L["SUBTITLE"])

    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetScript("OnClick", function()
        ns.HideWindow()
    end)

    -- Skill bar
    ui.skillBar = Bar(frame, 18, C.skillBar)
    ui.skillBar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", PAD - 1, -12)
    ui.skillBar:SetWidth(INNER)
    ui.skillText = Text(ui.skillBar, "GameFontHighlightSmall", C.text)
    ui.skillText:SetPoint("CENTER")
    -- A dark shadow keeps it readable over the filled part of the bar.
    ui.skillText:SetShadowColor(0, 0, 0, 1)
    ui.skillText:SetShadowOffset(1, -1)

    -- Rank banner (shown only when a new rank can be trained)
    ui.banner = Box(frame, C.banner, C.skillBar)
    ui.banner:SetWidth(INNER)
    ui.bannerText = Text(ui.banner, "GameFontNormal", C.gold, INNER - 16)
    ui.bannerText:SetPoint("TOPLEFT", 8, -7)

    -- Tabs
    ui.tabs = {}
    local order = { "step", "shop", "recipes", "camp" }
    local labels = { step = L["TAB_STEP"], shop = L["TAB_SHOP"], recipes = L["TAB_RECIPES"], camp = ns.CAMP_TEXT and ns.CAMP_TEXT.TAB or "Camp" }
    local tabWidth = (INNER - 6 * (#order - 1)) / #order
    for i, key in ipairs(order) do
        local tab = FlatButton(frame, tabWidth, 26, labels[key])
        tab.key = key
        tab.underline = tab:CreateTexture(nil, "OVERLAY")
        tab.underline:SetPoint("BOTTOMLEFT", 1, 1)
        tab.underline:SetPoint("BOTTOMRIGHT", -1, 1)
        tab.underline:SetHeight(2)
        tab.underline:SetColorTexture(unpack(C.gold))
        tab:SetScript("OnClick", function(self)
            ns.SelectTab(self.key)
        end)
        ui.tabs[key] = tab
        if i > 1 then
            tab:SetPoint("LEFT", ui.tabs[order[i - 1]], "RIGHT", 6, 0)
        end
    end

    -- Pages share the space under the tabs.
    ui.pages = {}
    for _, key in ipairs(order) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", ui.tabs.step, "BOTTOMLEFT", 0, -10)
        page:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)
        ui.pages[key] = page
    end
end

-- Place the tabs under the skill bar, or under the banner when it shows.
local function PlaceTabs(showBanner)
    ui.tabs.step:ClearAllPoints()
    if showBanner then
        ui.banner:ClearAllPoints()
        ui.banner:SetPoint("TOPLEFT", ui.skillBar, "BOTTOMLEFT", 0, -10)
        ui.banner:SetHeight(ui.bannerText:GetStringHeight() + 14)
        ui.banner:Show()
        ui.tabs.step:SetPoint("TOPLEFT", ui.banner, "BOTTOMLEFT", 0, -10)
    else
        ui.banner:Hide()
        ui.tabs.step:SetPoint("TOPLEFT", ui.skillBar, "BOTTOMLEFT", 0, -12)
    end
end

----------------------------------------------------------------------
-- Step page
----------------------------------------------------------------------

local function BuildStepPage()
    local page = ui.pages.step
    local width = INNER

    ui.message = Text(page, "GameFontHighlight", C.text, width)
    ui.message:SetPoint("TOPLEFT", 4, -4)

    -- Card: current step
    local card = Box(page, C.card, C.cardBorder)
    card:SetPoint("TOPLEFT")
    card:SetWidth(width)
    ui.stepCard = card

    ui.stepLabel = Text(card, "GameFontNormalSmall", C.gold)
    ui.stepLabel:SetPoint("TOPLEFT", 10, -9)

    local recipe = CreateFrame("Frame", nil, card)
    recipe:SetPoint("TOPLEFT", 10, -26)
    recipe:SetSize(width - 20, 40)
    recipe:EnableMouse(true)
    recipe:SetScript("OnEnter", ShowTooltip)
    recipe:SetScript("OnLeave", HideTooltip)
    ui.recipe = recipe

    ui.recipeIcon = Icon(recipe, 40)
    ui.recipeIcon:SetPoint("LEFT")
    ui.recipeName = Text(recipe, "GameFontHighlightLarge", C.text)
    ui.recipeName:SetPoint("TOPLEFT", ui.recipeIcon, "TOPRIGHT", 10, -2)
    ui.recipeName:SetPoint("RIGHT", recipe, "RIGHT")
    ui.craftsLeft = Text(recipe, "GameFontHighlightSmall", C.muted)
    ui.craftsLeft:SetPoint("BOTTOMLEFT", ui.recipeIcon, "BOTTOMRIGHT", 10, 2)

    ui.stepBar = Bar(card, 6, C.skillBar)
    ui.stepBar:SetPoint("TOPLEFT", recipe, "BOTTOMLEFT", 0, -10)
    ui.stepBar:SetWidth(width - 20)

    ui.source = Text(card, "GameFontHighlightSmall", C.muted, width - 20)
    ui.source:SetPoint("TOPLEFT", ui.stepBar, "BOTTOMLEFT", 0, -8)

    ui.tools = Text(card, "GameFontHighlightSmall", C.muted, width - 20)
    ui.tools:SetPoint("TOPLEFT", ui.source, "BOTTOMLEFT", 0, -6)

    -- Card: materials
    local mats = Box(page, C.card, C.cardBorder)
    mats:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -10)
    mats:SetWidth(width)
    ui.matsCard = mats

    ui.matsLabel = Text(mats, "GameFontNormalSmall", C.gold)
    ui.matsLabel:SetPoint("TOPLEFT", 10, -9)
    ui.matsLabel:SetText(L["MATERIALS"])

    ui.matRows = {}
    for i = 1, 6 do
        local row = MaterialRow(mats, width - 12)
        row:SetPoint("TOPLEFT", 6, -26 - (i - 1) * ROW_HEIGHT)
        ui.matRows[i] = row
    end

    ui.costNote = Text(mats, "GameFontHighlightSmall", C.gold, width - 20)
    ui.whereNote = Text(mats, "GameFontHighlightSmall", C.text, width - 20)
    ui.gearNote = Text(mats, "GameFontHighlightSmall", C.text, width - 20)

    ui.nextStep = Text(page, "GameFontHighlightSmall", C.muted, width)
    ui.nextStep:SetPoint("TOPLEFT", mats, "BOTTOMLEFT", 2, -10)

    ui.credit = Text(page, "GameFontDisableSmall", C.muted, width)
    ui.credit:SetPoint("BOTTOMLEFT", 2, 0)
    ui.credit:SetText(L["ROUTE_CREDIT"])
end

local function ShowOnlyMessage(text)
    ui.stepCard:Hide()
    ui.matsCard:Hide()
    ui.nextStep:Hide()
    ui.message:SetText(text)
    ui.message:Show()
end

local function RefreshStepPage(skill)
    if not skill then
        local trainers = ns.TrainerText(3, 75, true)
        local hint = trainers ~= "" and string.format(L["NOT_LEARNED_TRAINERS"], trainers) or L["NOT_LEARNED_HINT"]
        ShowOnlyMessage(L["NOT_LEARNED"] .. "\n\n" .. hint)
        return
    end
    local index = ns.FindStepIndex(skill)
    if not index then
        ShowOnlyMessage(L["DONE"])
        return
    end
    ui.message:Hide()

    local step = ns.STEPS[index]
    ui.stepLabel:SetText(string.format(L["CURRENT_STEP"], step.min, step.max))
    ui.recipeIcon.texture:SetTexture((step.product and ns.GetItemIcon(step.product)) or ns.GetSpellIcon(step.spell) or QUESTION)
    ui.recipeName:SetText(ns.GetSpellName(step.spell) or L["LOADING"])
    ui.recipe.tipKind, ui.recipe.tipID = "spell", step.spell

    local mats, crafts = ns.MaterialsLeft(step, skill)
    local leftKey = step.kind == "disenchant" and "DISENCHANT_LEFT" or "CRAFTS_LEFT"
    if crafts == 1 then
        ui.craftsLeft:SetText(L[leftKey .. "_ONE"])
    else
        ui.craftsLeft:SetText(string.format(L[leftKey], crafts))
    end
    ui.stepBar:SetValue((math.max(skill, step.min) - step.min) / (step.max - step.min))

    local lines = {}
    if ns.KnowsRecipe(step.spell) or step.source == "known" then
        lines[1] = L["SOURCE_KNOWN"]
    elseif step.source == "trainer" then
        local trainers = ns.TrainerText(2, ns.RecipeTrainerCap(ns.RecipeSkill(step.spell) or step.min))
        lines[1] = trainers ~= "" and string.format(L["SOURCE_TRAINER_AT"], trainers) or L["SOURCE_TRAINER"]
    else
        local recipe = step.recipeItem and (ns.GetItemName(step.recipeItem) or L["LOADING"]) or ""
        lines[1] = string.format(L["SOURCE_RECIPE"], recipe)
        local where = step.recipeItem and ns.RecipeSourceText(step.recipeItem)
        if where then
            lines[2] = where
        end
    end
    if step.note and L[step.note] then
        lines[#lines + 1] = L[step.note]
    end
    ui.source:SetText(table.concat(lines, "\n"))
    ns.RedrawText(ui.source)

    -- The rod this enchant needs (each enchant asks for its own rod).
    local toolsHeight = 0
    local tool, owned = ns.ToolForStep(step)
    if tool then
        local name = ns.GetItemName(tool) or L["LOADING"]
        local color = owned and C.green or C.red
        ui.tools:SetText(string.format(owned and L["TOOL_OK"] or L["TOOL_MISSING"], name))
        ui.tools:SetTextColor(unpack(color))
        ui.tools:Show()
        ns.RedrawText(ui.tools)
        toolsHeight = ui.tools:GetStringHeight() + 6
    else
        ui.tools:Hide()
    end
    ui.stepCard:SetHeight(26 + 40 + 10 + 6 + 8 + ui.source:GetStringHeight() + toolsHeight + 12)
    ui.stepCard:Show()

    for i, row in ipairs(ui.matRows) do
        local mat = mats[i]
        if mat then
            FillMaterialRow(row, mat[1], mat[2])
        else
            row:Hide()
        end
    end
    local y = 26 + #mats * ROW_HEIGHT + 6
    -- Cost of what is still missing for this step, at the auction house.
    local cost, _, unknown = ns.MissingCost(mats)
    if cost > 0 then
        local text = string.format(L["MATERIALS_COST"], ns.Money(cost))
        if unknown > 0 then
            text = text .. " " .. string.format(L["COST_UNKNOWN"], unknown)
        end
        ui.costNote:ClearAllPoints()
        ui.costNote:SetPoint("TOPLEFT", 10, -y)
        ui.costNote:SetText(text)
        ui.costNote:Show()
        ns.RedrawText(ui.costNote)
        y = y + ui.costNote:GetStringHeight() + 8
    else
        ui.costNote:Hide()
    end
    local where = {}
    for _, mat in ipairs(mats) do
        local text = ns.MaterialSourceText(mat[1])
        if text then
            where[#where + 1] = string.format("- %s : %s", ns.GetItemName(mat[1]) or L["LOADING"], text)
        end
    end
    if step.kind == "disenchant" then
        -- No materials: say which items to disenchant instead.
        ui.whereNote:ClearAllPoints()
        ui.whereNote:SetPoint("TOPLEFT", 10, -y)
        ui.whereNote:SetText(L["DISENCHANT_HINT"])
        ui.whereNote:Show()
        y = y + ui.whereNote:GetStringHeight() + 8
    elseif #where > 0 then
        ui.whereNote:ClearAllPoints()
        ui.whereNote:SetPoint("TOPLEFT", 10, -y)
        ui.whereNote:SetText(L["WHERE_TITLE"] .. "\n" .. table.concat(where, "\n"))
        ui.whereNote:Show()
        y = y + ui.whereNote:GetStringHeight() + 8
    else
        ui.whereNote:Hide()
    end
    local gear = ns.GearSuggestions(skill, 3)
    if #gear > 0 then
        local lines = { L["GEAR_TITLE"] }
        for _, g in ipairs(gear) do
            local name = ns.GetItemName(g.item) or L["LOADING"]
            local color = QUALITY_HEX[g.quality] or "ffffffff"
            local where
            if g.known then
                where = L["GEAR_KNOWN"]
            elseif g.recipe.source == "trainer" then
                where = L["GEAR_SOURCE_trainer"]
            elseif g.recipe.source == "quest" then
                local quest = ns.QuestText(g.recipe)
                where = quest and string.format(L["GEAR_PATTERN_AT"], quest) or L["GEAR_SOURCE_other"]
            elseif g.recipe.item then
                local text = ns.RecipeSourceText(g.recipe.item, 1)
                if text then
                    where = string.format(L["GEAR_PATTERN_AT"], (text:gsub("^%u", string.lower)))
                end
            end
            lines[#lines + 1] = string.format(L["GEAR_LINE"], color, name, g.level, where or L["GEAR_SOURCE_other"])
        end
        ui.gearNote:ClearAllPoints()
        ui.gearNote:SetPoint("TOPLEFT", 10, -y)
        ui.gearNote:SetText(table.concat(lines, "\n"))
        ui.gearNote:Show()
        y = y + ui.gearNote:GetStringHeight() + 8
    else
        ui.gearNote:Hide()
    end

    ui.matsCard:SetHeight(y + 2)
    ui.matsCard:Show()

    local nextStep = ns.STEPS[index + 1]
    if nextStep then
        local name = ns.GetSpellName(nextStep.spell) or L["LOADING"]
        ui.nextStep:SetText(string.format(L["NEXT_STEP"], nextStep.min, nextStep.max, name))
        ui.nextStep:Show()
        ns.RedrawText(ui.nextStep)
        ns.RedrawText(ui.credit)
    else
        ui.nextStep:Hide()
    end
end

----------------------------------------------------------------------
-- Shopping list page
----------------------------------------------------------------------

local function UpdateScrollThumb()
    local scroll, child = ui.scroll, ui.scrollChild
    local visible = scroll:GetHeight()
    local total = child:GetHeight()
    if total <= visible then
        ui.thumb:Hide()
        return
    end
    local trackHeight = visible
    local thumbHeight = math.max(24, trackHeight * visible / total)
    local maxScroll = total - visible
    local offset = (trackHeight - thumbHeight) * (scroll:GetVerticalScroll() / maxScroll)
    ui.thumb:SetHeight(thumbHeight)
    ui.thumb:ClearAllPoints()
    ui.thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 6, -offset)
    ui.thumb:Show()
end

local function ScrollBy(delta)
    local scroll = ui.scroll
    local maxScroll = math.max(0, ui.scrollChild:GetHeight() - scroll:GetHeight())
    local value = scroll:GetVerticalScroll() - delta * ROW_HEIGHT * 2
    scroll:SetVerticalScroll(math.max(0, math.min(value, maxScroll)))
    UpdateScrollThumb()
end

local function BuildShopPage()
    local page = ui.pages.shop
    local width = INNER

    ui.shopSummary = Text(page, "GameFontHighlight", C.text, width - 130)
    ui.shopSummary:SetPoint("TOPLEFT", 2, -4)

    ui.hideDone = FlatButton(page, 122, 22, "")
    ui.hideDone:SetPoint("TOPRIGHT", 0, 0)
    ui.hideDone:SetScript("OnClick", function()
        ns.db.hideDone = not ns.db.hideDone
        ns.Refresh()
    end)

    local list = Box(page, C.card, C.cardBorder)
    list:SetPoint("TOPLEFT", 0, -32)
    list:SetPoint("BOTTOMRIGHT", 0, 40)

    local scroll = CreateFrame("ScrollFrame", nil, list)
    scroll:SetPoint("TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -10, 4)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        ScrollBy(delta)
    end)
    ui.scroll = scroll

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 18, 1)
    scroll:SetScrollChild(child)
    ui.scrollChild = child

    ui.thumb = list:CreateTexture(nil, "OVERLAY")
    ui.thumb:SetWidth(3)
    ui.thumb:SetColorTexture(unpack(C.skillBar))

    ui.shopRows = {}

    ui.shopEmpty = Text(child, "GameFontHighlight", C.muted, width - 30)
    ui.shopEmpty:SetPoint("TOPLEFT", 8, -10)

    ui.shopCost = Text(page, "GameFontHighlightSmall", C.text, width)
    ui.shopCost:SetPoint("BOTTOMLEFT", 2, 20)

    ui.bankNote = Text(page, "GameFontDisableSmall", C.muted, width)
    ui.bankNote:SetPoint("BOTTOMLEFT", 2, 2)
    ui.bankNote:SetText(L["BANK_NOTE"])
end

local function RefreshShopPage(skill)
    ui.hideDone.label:SetText(ns.db.hideDone and L["SHOW_ALL"] or L["HIDE_DONE"])

    local list = skill and ns.ShoppingList(skill) or {}
    local shown, doneCount = 0, 0

    local buyCount = 0
    for _, entry in ipairs(list) do
        local itemID, need, kind = entry[1], entry[2], entry[3]
        local done = kind ~= "craft" and ns.GetItemCount(itemID) >= need
        if kind ~= "craft" then
            buyCount = buyCount + 1
        end
        if done then
            doneCount = doneCount + 1
        end
        if not (done and ns.db.hideDone) then
            shown = shown + 1
            local row = ui.shopRows[shown]
            if not row then
                row = MaterialRow(ui.scrollChild, INNER - 18)
                row:SetPoint("TOPLEFT", 0, -(shown - 1) * ROW_HEIGHT)
                ui.shopRows[shown] = row
            end
            FillMaterialRow(row, itemID, need, kind)
        end
    end
    for i = shown + 1, #ui.shopRows do
        ui.shopRows[i]:Hide()
    end

    -- Nothing to hide while the profession isn't learned.
    ui.hideDone:SetShown(skill ~= nil)
    if not skill then
        ui.shopSummary:SetText(L["NOT_LEARNED"])
    elseif #list == 0 then
        ui.shopSummary:SetText(L["DONE"])
    else
        ui.shopSummary:SetText(string.format(L["SHOP_SUMMARY"], skill, doneCount, buyCount))
    end

    local cost, priced, unknown = ns.MissingCost(list)
    if not skill or #list == 0 or ns.db.showPrices == false then
        ui.shopCost:SetText("")
    elseif priced == 0 and unknown == 0 then
        ui.shopCost:SetText(L["SHOP_COST_NONE"])
    elseif priced == 0 then
        ui.shopCost:SetText(L["SHOP_COST_NO_PRICE"])
    else
        local text = string.format(L["SHOP_COST"], ns.Money(cost))
        if unknown > 0 then
            text = text .. " " .. string.format(L["COST_UNKNOWN"], unknown)
        end
        ui.shopCost:SetText(text)
    end
    ns.RedrawText(ui.shopCost)

    if shown == 0 then
        ui.shopEmpty:SetText(skill and L["SHOPPING_NOTHING"] or L["NOT_LEARNED_HINT"])
        ui.shopEmpty:Show()
    else
        ui.shopEmpty:Hide()
    end

    ui.scrollChild:SetHeight(math.max(1, shown * ROW_HEIGHT))
    ScrollBy(0)
end

----------------------------------------------------------------------
-- Recipes page: every Enchanting recipe and where to learn it
----------------------------------------------------------------------

local RECIPE_GAP = 4

local function RecipeRow(parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetWidth(width)
    row:EnableMouse(true)

    local hover = row:CreateTexture(nil, "BACKGROUND")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.05)
    hover:Hide()

    row.icon = Icon(row, 26)
    row.icon:SetPoint("TOPLEFT", 4, -4)

    row.skill = Text(row, "GameFontHighlightSmall")
    row.skill:SetPoint("TOPRIGHT", -6, -5)
    row.skill:SetJustifyH("RIGHT")

    row.name = Text(row, "GameFontHighlight")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 8, 1)
    row.name:SetPoint("RIGHT", row.skill, "LEFT", -8, 0)

    row.how = Text(row, "GameFontHighlightSmall", C.muted, width - 46)
    row.how:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -3)

    row:SetScript("OnEnter", function(self)
        hover:Show()
        ShowTooltip(self)
    end)
    row:SetScript("OnLeave", function()
        hover:Hide()
        HideTooltip()
    end)
    return row
end

local function UpdateRecipeThumb()
    local scroll, child = ui.rScroll, ui.rChild
    local visible = scroll:GetHeight()
    local total = child:GetHeight()
    if total <= visible then
        ui.rThumb:Hide()
        return
    end
    local thumbHeight = math.max(24, visible * visible / total)
    local offset = (visible - thumbHeight) * (scroll:GetVerticalScroll() / (total - visible))
    ui.rThumb:SetHeight(thumbHeight)
    ui.rThumb:ClearAllPoints()
    ui.rThumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 6, -offset)
    ui.rThumb:Show()
end

local function RecipeScrollBy(delta)
    local scroll = ui.rScroll
    local maxScroll = math.max(0, ui.rChild:GetHeight() - scroll:GetHeight())
    local value = scroll:GetVerticalScroll() - delta * ROW_HEIGHT * 2
    scroll:SetVerticalScroll(math.max(0, math.min(value, maxScroll)))
    UpdateRecipeThumb()
end

BuildRecipesPage = function()
    local page = ui.pages.recipes
    local width = INNER

    ui.recipeSummary = Text(page, "GameFontHighlight", C.text, width - 130)
    ui.recipeSummary:SetPoint("TOPLEFT", 2, -4)

    ui.hideKnown = FlatButton(page, 122, 22, "")
    ui.hideKnown:SetPoint("TOPRIGHT", 0, 0)
    ui.hideKnown:SetScript("OnClick", function()
        ns.db.hideKnown = not ns.db.hideKnown
        ns.Refresh()
    end)

    local list = Box(page, C.card, C.cardBorder)
    list:SetPoint("TOPLEFT", 0, -32)
    list:SetPoint("BOTTOMRIGHT", 0, 40)

    local scroll = CreateFrame("ScrollFrame", nil, list)
    scroll:SetPoint("TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -10, 4)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        RecipeScrollBy(delta)
    end)
    ui.rScroll = scroll

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width - 18, 1)
    scroll:SetScrollChild(child)
    ui.rChild = child

    ui.rThumb = list:CreateTexture(nil, "OVERLAY")
    ui.rThumb:SetWidth(3)
    ui.rThumb:SetColorTexture(unpack(C.skillBar))

    ui.recipeRows = {}

    ui.recipeEmpty = Text(child, "GameFontHighlight", C.muted, width - 30)
    ui.recipeEmpty:SetPoint("TOPLEFT", 8, -10)

    ui.recipeNote = Text(page, "GameFontDisableSmall", C.muted, width)
    ui.recipeNote:SetPoint("BOTTOMLEFT", 2, 2)
    ui.recipeNote:SetText(L["RECIPES_CREDIT"])
end

RefreshRecipesPage = function(skill)
    ui.hideKnown.label:SetText(ns.db.hideKnown and L["SHOW_ALL"] or L["HIDE_KNOWN"])
    local shown, known, y = 0, 0, 0
    local total = 0
    for _, recipe in ipairs(ns.RECIPES) do
        local mine = ns.RecipeForPlayer(recipe)
        local isKnown = mine and ns.KnowsRecipe(recipe.spell)
        if mine then
            total = total + 1
        end
        if isKnown then
            known = known + 1
        end
        if mine and not (isKnown and ns.db.hideKnown) then
            shown = shown + 1
            local row = ui.recipeRows[shown]
            if not row then
                row = RecipeRow(ui.rChild, INNER - 18)
                ui.recipeRows[shown] = row
            end
            row.icon.texture:SetTexture((recipe.product and ns.GetItemIcon(recipe.product)) or ns.GetSpellIcon(recipe.spell) or QUESTION)
            row.name:SetText(ns.GetSpellName(recipe.spell) or L["LOADING"])
            row.tipKind, row.tipID = "spell", recipe.spell
            row.skill:SetText(string.format(L["SKILL_SHORT"], recipe.skill))
            local how
            if isKnown then
                row.name:SetTextColor(unpack(C.green))
                row.skill:SetTextColor(unpack(C.green))
                how = L["RECIPE_KNOWN"]
            else
                local ready = skill and skill >= recipe.skill
                row.name:SetTextColor(unpack(C.text))
                row.skill:SetTextColor(unpack(ready and C.gold or C.muted))
                how = ns.RecipeHowText(recipe, 2)
            end
            local mats = ns.RecipeMatsText(recipe)
            if mats then
                how = how .. "\n" .. mats
            end
            row.how:SetText(how)
            local height = math.max(ROW_HEIGHT, 8 + 14 + 3 + row.how:GetStringHeight() + 6)
            row:SetHeight(height)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -y)
            row:Show()
            y = y + height + RECIPE_GAP
        end
    end
    for i = shown + 1, #ui.recipeRows do
        ui.recipeRows[i]:Hide()
    end
    ui.recipeSummary:SetText(string.format(L["RECIPES_SUMMARY"], known, total))
    if shown == 0 then
        ui.recipeEmpty:SetText(L["RECIPES_ALL_KNOWN"])
        ui.recipeEmpty:Show()
    else
        ui.recipeEmpty:Hide()
    end
    ui.rChild:SetHeight(math.max(1, y))
    RecipeScrollBy(0)
end

----------------------------------------------------------------------
-- Public functions
----------------------------------------------------------------------

function ns.CreateUI()
    if frame then
        return
    end
    BuildShell()
    BuildStepPage()
    BuildShopPage()
    BuildRecipesPage()
    ns.BuildCampPage(ui.pages.camp, INNER)
    RestorePosition()
end

function ns.SelectTab(key)
    ns.db.tab = key
    for tabKey, tab in pairs(ui.tabs) do
        local on = tabKey == key
        tab.selected = on
        tab:SetBackdropColor(unpack(on and C.tabOn or C.tabOff))
        tab.label:SetTextColor(unpack(on and C.gold or C.muted))
        if on then
            tab.underline:Show()
            ui.pages[tabKey]:Show()
        else
            tab.underline:Hide()
            ui.pages[tabKey]:Hide()
        end
    end
    ns.Refresh()
end

function ns.ShowWindow(tab)
    ns.CreateUI()
    ns.db.shown = true
    frame:Show()
    ns.SelectTab(tab or ns.db.tab or "step")
    if ns.RedrawFonts then
        ns.RedrawFonts()
    end
end

-- Opens the window glued to the right of another frame (the profession
-- window), or where the player last moved it. Returns true if this call
-- opened it.
function ns.ShowNextTo(anchor)
    ns.CreateUI()
    if frame:IsShown() or not anchor then
        return false
    end
    frame:ClearAllPoints()
    if ns.db.position then
        -- The player has moved the window: open it where they left it.
        RestorePosition()
    else
        frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 6, 0)
    end
    frame:Show()
    ns.SelectTab(ns.db.tab or "step")
    if ns.RedrawFonts then
        ns.RedrawFonts()
    end
    return true
end

function ns.HideAutoOpened()
    if frame then
        frame:Hide()
        RestorePosition()
    end
end

function ns.IsWindowShown()
    return frame ~= nil and frame:IsShown()
end

-- Hidden for a while because the profession window shows another
-- profession. Returns true if the window was on screen.
function ns.SuspendWindow()
    if frame and frame:IsShown() then
        frame:Hide()
        return true
    end
    return false
end

-- Shown again where it was, after SuspendWindow.
function ns.ResumeWindow()
    if frame then
        frame:Show()
        ns.Refresh()
    end
end

function ns.HideWindow()
    if frame then
        frame:Hide()
    end
    ns.db.shown = false
end

function ns.ToggleWindow()
    if frame and frame:IsShown() then
        ns.HideWindow()
    else
        ns.ShowWindow()
    end
end

function ns.Refresh()
    if not frame or not frame:IsShown() then
        return
    end

    local skill, maxSkill = ns.GetProfessionSkill()

    if skill then
        ui.skillBar:SetMinMaxValues(0, math.max(maxSkill, 1))
        ui.skillBar:SetValue(skill)
        ui.skillText:SetText(string.format(L["SKILL"], skill, maxSkill))
    else
        ui.skillBar:SetMinMaxValues(0, 1)
        ui.skillBar:SetValue(0)
        ui.skillText:SetText(L["NOT_LEARNED"])
    end

    local rank = skill and ns.NextRankHint(skill, maxSkill)
    if rank then
        local trainers = ns.TrainerText(2, rank.max, true)
        if trainers ~= "" then
            ui.bannerText:SetText(string.format(L["RANK_HINT_AT"], L[rank.key], trainers, rank.level))
        else
            ui.bannerText:SetText(string.format(L["RANK_HINT"], L[rank.key], rank.level))
        end
    end
    PlaceTabs(rank ~= nil)

    if ns.db.tab == "camp" then
        ns.RefreshCampPage(skill)
    elseif ns.db.tab == "shop" then
        RefreshShopPage(skill)
    elseif ns.db.tab == "recipes" then
        RefreshRecipesPage(skill)
    else
        RefreshStepPage(skill)
    end
end
