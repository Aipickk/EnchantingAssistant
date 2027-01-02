local addonName, ns = ...

----------------------------------------------------------------------
-- "What's new" window / Fenêtre « Nouveautés »
-- After an update, the changelog of the new version (and of up to 2
-- versions skipped before it) opens once at login. Nothing opens on a
-- fresh install, never during combat or the loading screen.
-- Shared queue for all Aipickk addons (_G.AipickkNews): with several
-- addons updated the same day, their windows open one after the other,
-- never stacked. Each addon keeps its own look (STYLE below).
-- This file is listed first in the .toc so that it sees, at
-- ADDON_LOADED, whether saved variables already existed.
----------------------------------------------------------------------

local DB_NAME = "EnchantingAssistantDB"
local FRAME_NAME = "EnchantingAssistantNewsFrame"
-- Version a player updating from an addon without this window had.
local PREVIOUS = "1.3.0"

local STYLE = {
    layout = "glow",
    bullet = "|cff9475ff•|r",
    logo = "Interface\\AddOns\\" .. addonName .. "\\Media\\Logo",
    titleFont = "Interface\\AddOns\\" .. addonName .. "\\Media\\Fonts\\CormorantSC-Bold.ttf",
    bodyFont = "Interface\\AddOns\\" .. addonName .. "\\Media\\Fonts\\QuattrocentoSans-Regular.ttf",
    bg = { 0.09, 0.06, 0.2, 0.98 },
    head = { 0.056, 0.037, 0.124, 1 },
    border = { 0.478, 0.361, 0.839, 1 },
    accent = { 0.58, 0.46, 1, 1 },
    title = { 0.91, 0.78, 0.47, 1 },
    text = { 0.94, 0.93, 1, 1 },
    muted = { 0.74, 0.71, 0.86, 1 },
    button = { 0.25, 0.17, 0.5, 1 },
    buttonHover = { 0.35, 0.238, 0.7, 1 },
}

local TEXT = {
    en = {
        title = "Enchanting Assistant",
        sub = "What's new in version %s",
        version = "Version %s",
        close = "Close",
        mute = "Don't show again after updates",
        hint = "Open it again: /ench news",
    },
    fr = {
        title = "Assistant Enchantement",
        sub = "Les nouveautés de la version %s",
        version = "Version %s",
        close = "Fermer",
        mute = "Ne plus afficher après les mises à jour",
        hint = "La rouvrir : /ench nouveautes",
    },
}

-- Same lines as the CurseForge changelog, newest first.
ns.NEWS = {
    {
        version = "1.4.1",
        en = {
            "Four new recipes (skill 300): Enchant Off-Hand - Superior Intellect (+9 Intellect) and Excellent Spirit (+12 Spirit), Enchant Shield - Excellent Stamina (+12 Stamina) and Critical Strike (+1% critical strike chance), with their materials. 219 recipes in all.",
            "Their source: the quest Dust to Dust, given by Aisarra Nightmeadow (Mount Hyjal, 71.0, 51.2) once you are Friendly with the Guardians of Hyjal with Enchanting 300. You choose only one of the four formulas.",
            "Camp tab: the Guardians of Hyjal are added to the reputations, with how to gain it.",
        },
        fr = {
            "Quatre nouvelles recettes (compétence 300) : main gauche, Intelligence excellente (+9 Intelligence) et Esprit remarquable (+12 Esprit) ; bouclier, Endurance excellente (+12 Endurance) et Coup critique (+1 % de chances de coup critique), avec leurs composants. 219 recettes en tout.",
            "Leur source : la quête Dust to Dust, donnée par Aisarra Noctepré (mont Hyjal, 71.0, 51.2) une fois Amical avec les Gardiens d'Hyjal et avec 300 en Enchantement. Tu choisis une seule des quatre formules.",
            "Onglet Camp : les Gardiens d'Hyjal sont ajoutés aux réputations, avec comment la gagner.",
        },
    },
    {
        version = "1.4.0",
        en = {
            "Formula: Enchant Bracer - Agility no longer binds when picked up since Blizzard's 17 December 2026 hotfixes, so you can now buy it at the Auction House. The addon says so next to where it drops, with the last Auction House price seen.",
            "What's new window: after each update, the changes open once at login (never in combat, nothing on a fresh install). \"Don't show again\" box, and /ench news opens it again.",
        },
        fr = {
            "La formule Enchant Bracer - Agility (brassards, Agilité) n'est plus liée quand on la ramasse depuis les correctifs de Blizzard du 17 décembre 2026 : tu peux donc l'acheter à l'hôtel des ventes. L'addon le dit à côté de l'endroit où elle tombe, avec le dernier prix vu à l'hôtel des ventes.",
            "Fenêtre des nouveautés : après chaque mise à jour, les changements s'ouvrent une fois à la connexion (jamais en combat, rien sur une installation neuve). Case « Ne plus afficher », et /ench nouveautes la rouvre.",
        },
    },
}

local MAX_VERSIONS = 3
local LANG = (GetLocale and GetLocale() == "frFR") and "fr" or "en"
local T = TEXT[LANG]
-- Follows the addon's own language setting when it has one.
local function PickLang()
    local l = ns.LANG
    if l == nil and ns.isFR ~= nil then
        l = ns.isFR and "fr" or "en"
    end
    if l == "fr" or l == "en" then
        LANG = l
        T = TEXT[LANG]
    end
end
local VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version"))
    or (GetAddOnMetadata and GetAddOnMetadata(addonName, "Version")) or "?"

-- "1.10.2" > "1.9.0"
local function Newer(a, b)
    local pa, pb = {}, {}
    for n in tostring(a):gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
    for n in tostring(b):gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then
            return x > y
        end
    end
    return false
end

----------------------------------------------------------------------
-- Shared queue (same code in every Aipickk addon; the newest copy wins)
----------------------------------------------------------------------

local QUEUE_VERSION = 1
local Q = _G.AipickkNews
if type(Q) ~= "table" then
    Q = { list = {}, busy = false }
    _G.AipickkNews = Q
end
Q.list = Q.list or {}

if (Q.v or 0) < QUEUE_VERSION then
    Q.v = QUEUE_VERSION
    -- Open the next window when nothing is shown, out of combat.
    function Q.Next()
        if Q.busy or #Q.list == 0 then
            return
        end
        if InCombatLockdown and InCombatLockdown() then
            if not Q.waiter then
                Q.waiter = CreateFrame("Frame")
                Q.waiter:SetScript("OnEvent", function(self)
                    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                    C_Timer.After(1, Q.Next)
                end)
            end
            Q.waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        local item = table.remove(Q.list, 1)
        Q.busy = true
        local done = false
        local ok = pcall(item.open, function()
            if not done then
                done = true
                Q.busy = false
                C_Timer.After(0.5, Q.Next)
            end
        end)
        if not ok and not done then
            done = true
            Q.busy = false
            C_Timer.After(0.5, Q.Next)
        end
    end
    function Q.Add(name, open)
        for _, e in ipairs(Q.list) do
            if e.name == name then
                return
            end
        end
        table.insert(Q.list, { name = name, open = open })
        -- Give every addon time to join before the first window opens.
        C_Timer.After(4, function()
            Q.Next()
        end)
    end
end

----------------------------------------------------------------------
-- Saved settings (kept inside the addon's own saved variables)
----------------------------------------------------------------------

local wasInstalled = false

local function DB()
    local db = _G[DB_NAME]
    if type(db) ~= "table" then
        db = {}
        _G[DB_NAME] = db
    end
    return db
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------

local WHITE = "Interface\\Buttons\\WHITE8X8"
local frame, scroll, child, mute, onClosed
local texts = {}
local pool = { head = {}, line = {} }

local function Paint(tex, c)
    tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
end

local function SetFontSafe(fs, path, size, flags)
    if not (path and pcall(fs.SetFont, fs, path, size, flags or "")) or not fs:GetFont() then
        fs:SetFont(STANDARD_TEXT_FONT, size, flags or "")
    end
end

local function NewText(parent, size, color, title)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs.lbPath = title and STYLE.titleFont or STYLE.bodyFont
    fs.lbSize = size
    SetFontSafe(fs, fs.lbPath, size)
    fs:SetJustifyH("LEFT")
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    texts[#texts + 1] = fs
    return fs
end

-- Addon fonts are loaded in the background the first time: redraw the
-- texts a few times so they never stay empty.
local function Redraw()
    for _, fs in ipairs(texts) do
        local t = fs:GetText()
        SetFontSafe(fs, fs.lbPath, fs.lbSize)
        if t then
            fs:SetText("")
            fs:SetText(t)
        end
    end
end

local function Border(f, c, size)
    size = size or 1
    local function Edge(p1, p2, w, h)
        local t = f:CreateTexture(nil, "BORDER")
        Paint(t, c)
        t:SetPoint(p1)
        t:SetPoint(p2)
        if w then t:SetWidth(w) end
        if h then t:SetHeight(h) end
    end
    Edge("TOPLEFT", "TOPRIGHT", nil, size)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, size)
    Edge("TOPLEFT", "BOTTOMLEFT", size, nil)
    Edge("TOPRIGHT", "BOTTOMRIGHT", size, nil)
end

local function SavePos()
    local p, _, rp, x, y = frame:GetPoint()
    DB().newsPos = { p, rp, x, y }
end

local function Place()
    frame:ClearAllPoints()
    local pos = DB().newsPos
    if pos and pos[1] then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    end
end

function ns.ResetNewsPosition()
    DB().newsPos = nil
    if frame then
        Place()
    end
end

local function Create()
    -- Faction colors when the addon has them (Talent Path).
    if STYLE.horde and UnitFactionGroup and UnitFactionGroup("player") == "Horde" then
        for k, v in pairs(STYLE.horde) do
            STYLE[k] = v
        end
    end
    local C = STYLE
    frame = CreateFrame("Frame", FRAME_NAME, UIParent)
    frame:SetSize(520, 440)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePos()
    end)
    tinsert(UISpecialFrames, FRAME_NAME)

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    Paint(bg, C.bg)
    Border(frame, C.border, C.borderSize or 1)

    -- Header: band across the top, or a stripe on the left side.
    local head = CreateFrame("Frame", nil, frame)
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(58)
    local hbg = head:CreateTexture(nil, "BACKGROUND", nil, 1)
    hbg:SetAllPoints()
    Paint(hbg, C.head)
    local rule = head:CreateTexture(nil, "ARTWORK")
    Paint(rule, C.accent)
    if C.layout == "side" then
        rule:SetPoint("TOPLEFT")
        rule:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
        rule:SetWidth(4)
    elseif C.layout == "glow" then
        rule:SetPoint("BOTTOMLEFT", 40, 0)
        rule:SetPoint("BOTTOMRIGHT", -40, 0)
        rule:SetHeight(1)
        local glow = head:CreateTexture(nil, "ARTWORK")
        glow:SetTexture(WHITE)
        glow:SetGradient("VERTICAL", CreateColor(C.accent[1], C.accent[2], C.accent[3], 0.18),
            CreateColor(C.accent[1], C.accent[2], C.accent[3], 0))
        glow:SetPoint("TOPLEFT", rule, "BOTTOMLEFT")
        glow:SetPoint("TOPRIGHT", rule, "BOTTOMRIGHT")
        glow:SetHeight(18)
    else
        rule:SetPoint("BOTTOMLEFT")
        rule:SetPoint("BOTTOMRIGHT")
        rule:SetHeight(2)
    end
    local logo = head:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(C.logo)
    logo:SetSize(40, 40)
    logo:SetPoint("LEFT", C.layout == "side" and 16 or 12, 0)
    local title = NewText(head, 20, C.title, true)
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -2)
    title:SetText(T.title)
    local sub = NewText(head, 11, C.muted)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    frame.sub = sub

    local close = CreateFrame("Button", nil, head)
    close:SetSize(26, 26)
    close:SetPoint("TOPRIGHT", -8, -6)
    local x = NewText(close, 20, C.muted, true)
    x:SetPoint("CENTER", 0, 1)
    x:SetText("×")
    close:SetScript("OnEnter", function() x:SetTextColor(C.accent[1], C.accent[2], C.accent[3]) end)
    close:SetScript("OnLeave", function() x:SetTextColor(C.muted[1], C.muted[2], C.muted[3]) end)
    close:SetScript("OnClick", function() frame:Hide() end)

    scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", 20, -72)
    scroll:SetPoint("BOTTOMRIGHT", -18, 56)
    scroll:EnableMouseWheel(true)
    child = CreateFrame("Frame", nil, scroll)
    child:SetSize(480, 10)
    scroll:SetScrollChild(child)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, child:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 40)))
    end)

    -- "Don't show again" box and Close button.
    mute = CreateFrame("Button", nil, frame)
    mute:SetSize(18, 18)
    mute:SetPoint("BOTTOMLEFT", 20, 24)
    mute.bg = mute:CreateTexture(nil, "BACKGROUND")
    mute.bg:SetAllPoints()
    Border(mute, C.border)
    mute.mark = mute:CreateTexture(nil, "OVERLAY")
    mute.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    mute.mark:SetSize(20, 20)
    mute.mark:SetPoint("CENTER")
    local muteText = NewText(frame, 11, C.text)
    muteText:SetPoint("LEFT", mute, "RIGHT", 8, 0)
    muteText:SetText(T.mute)
    local hint = NewText(frame, 10, C.muted)
    hint:SetPoint("TOPLEFT", mute, "BOTTOMLEFT", 0, -5)
    hint:SetText(T.hint)
    local function PaintMute()
        local off = DB().newsOff == true
        Paint(mute.bg, off and C.button or C.head)
        mute.mark:SetShown(off)
    end
    mute:SetScript("OnShow", PaintMute)
    mute:SetScript("OnClick", function()
        local db = DB()
        db.newsOff = not db.newsOff
        PaintMute()
    end)

    local ok = CreateFrame("Button", nil, frame)
    ok:SetSize(110, 26)
    ok:SetPoint("BOTTOMRIGHT", -18, 20)
    local okBg = ok:CreateTexture(nil, "BACKGROUND")
    okBg:SetAllPoints()
    Paint(okBg, C.button)
    Border(ok, C.accent)
    local okText = NewText(ok, 12, C.buttonText or C.title, true)
    okText:SetPoint("CENTER")
    okText:SetText(T.close)
    ok:SetScript("OnEnter", function() Paint(okBg, C.buttonHover) end)
    ok:SetScript("OnLeave", function() Paint(okBg, C.button) end)
    ok:SetScript("OnClick", function() frame:Hide() end)

    frame:SetScript("OnHide", function()
        local cb = onClosed
        onClosed = nil
        if cb then
            cb()
        end
    end)
    frame:Hide()
end

local function Take(kind, size, color, title)
    pool[kind].n = (pool[kind].n or 0) + 1
    local fs = pool[kind][pool[kind].n]
    if not fs then
        fs = NewText(child, size, color, title)
        fs:SetWidth(474)
        fs:SetWordWrap(true)
        pool[kind][pool[kind].n] = fs
    end
    fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    fs:ClearAllPoints()
    fs:Show()
    return fs
end

-- Fills the window with the versions after "since" (or the latest).
local function Fill(since)
    for _, kind in pairs(pool) do
        for _, fs in ipairs(kind) do
            fs:Hide()
        end
        kind.n = 0
    end
    local y, shown = 0, 0
    for _, v in ipairs(ns.NEWS) do
        if shown >= MAX_VERSIONS or (since and not Newer(v.version, since)) then
            break
        end
        shown = shown + 1
        local head = Take("head", 16, STYLE.title, true)
        head:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
        head:SetText(string.format(T.version, v.version))
        y = y + head:GetStringHeight() + 6
        for _, line in ipairs(v[LANG] or v.en) do
            local fs = Take("line", 12, STYLE.text)
            fs:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
            fs:SetText(STYLE.bullet .. "  " .. line)
            y = y + fs:GetStringHeight() + 5
        end
        y = y + 12
    end
    child:SetHeight(math.max(10, y))
    scroll:SetVerticalScroll(0)
end

-- Opens the window. "since": last version seen (nil = latest only).
function ns.ShowNews(since, closed)
    PickLang()
    if not frame then
        Create()
    end
    if frame:IsShown() then
        frame:Hide()
    end
    onClosed = closed
    frame.sub:SetText(string.format(T.sub, VERSION))
    Fill(since)
    Place()
    frame:Show()
    for _, d in ipairs({ 0.1, 0.6, 2 }) do
        C_Timer.After(d, function()
            if frame:IsShown() then
                Redraw()
                Fill(frame.since)
            end
        end)
    end
    frame.since = since
end

function ns.ToggleNews()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        ns.ShowNews(nil)
    end
end

-- At login: queue the window if this version was not seen yet.
local function CheckNews()
    if VERSION == "?" then
        return
    end
    local db = DB()
    local seen = db.newsSeen
    if not seen then
        -- Fresh install: nothing to show. A player coming from a version
        -- without this window gets the news of this one.
        seen = wasInstalled and PREVIOUS or VERSION
        db.newsSeen = seen
    end
    if not Newer(VERSION, seen) then
        return
    end
    db.newsSeen = VERSION
    if db.newsOff then
        return
    end
    Q.Add(addonName, function(done)
        ns.ShowNews(seen, done)
    end)
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == addonName then
            wasInstalled = type(_G[DB_NAME]) == "table"
            self:UnregisterEvent("ADDON_LOADED")
        end
    else
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(2, CheckNews)
    end
end)
