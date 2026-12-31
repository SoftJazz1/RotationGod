-- A thin strip with what you made since you last pressed reset, how much that is an hour, and for how long. Off unless you switch it on.
-- It's the change in your purse, so what you spend counts against it, and the skins you looted (Skins.lua). A reload or a logout goes on with the
-- same session, without the time you were away. Every character has its own.
local _, RG = ...
local MEDIA = "Interface\\AddOns\\RotationGod\\Media\\"
local BOLD, PLAIN = MEDIA .. "Fonts\\Inter-SemiBold.ttf", MEDIA .. "Fonts\\Inter-Regular.ttf"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TEXT, MUTED, BAD = { 0.945, 0.953, 0.969 }, { 0.643, 0.675, 0.729 }, { 0.937, 0.447, 0.447 }
local COINS = { { "g", { 0.93, 0.80, 0.33 } }, { "s", { 0.76, 0.79, 0.84 } }, { "c", { 0.80, 0.54, 0.36 } } }
local HEIGHT = 24
local AMBER = { 0.949, 0.722, 0.353 }
local strip, groups, clock, reset, pause, last

local function purse() return RG.Ask("GetMoney") end
local function me() return RG.Ask("UnitGUID", "player") end
local function begin()
    local money = purse()
    RG.db.session = money and { money = money, from = time(), who = me() } or nil
    if groups then for _, g in ipairs(groups) do g.wide = 0 end strip.skins.wide, clock.wide = 0, 0 end
end

-- While paused neither the time nor the gold counts. Both go on from where they were.
local function toggle()
    local s, money = RG.db.session, purse()
    if not s or not money then return end
    if s.held then s.from, s.money, s.held = s.from + time() - s.held.at, s.money + money - s.held.money, nil
    else s.held = { at = time(), money = money } end
end

local function sound(s) return type(s) == "table" and tonumber(s.money) and tonumber(s.from) and s.from <= time() end
-- Goes on with this character's session, or starts one. The other characters' wait in db.sessions.
local function resume(login)
    local db, who = RG.db, me()
    if type(db.sessions) ~= "table" then db.sessions = {} end
    local s = db.session
    if login and s and s.who ~= who then
        if s.who then db.sessions[s.who] = s end
        s = who and db.sessions[who]
        db.session = sound(s) and s or nil
        s = db.session
        if s then RG.Skins.Check(s) end
    end
    if who then db.sessions[who] = nil end
    if not s or login and not db.gold then return begin() end
    s.who = s.who or who
    if tonumber(s.left) and not s.held then s.from = s.from + math.max(0, time() - s.left) end
    s.left = nil
end

-- "11g 66s 35c". Leaves out what's zero in front, and copper where it says nothing.
local function split(copper, short)
    local all = math.floor(math.abs(copper) + 0.5)
    local g, s, c = math.floor(all / 10000), math.floor(all / 100) % 100, all % 100
    return { g > 0 and g .. "g" or "", (g > 0 or s > 0) and s .. "s" or "", not (short and g > 0) and c .. "c" or "" }
end
local function lasted(seconds)
    if seconds >= 3600 then return ("%dh %02dm"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60) end
    return ("%dm %02ds"):format(math.floor(seconds / 60), seconds % 60)
end
RG.GoldText = { split = split, lasted = lasted }

local function text(font, size, color)
    local t = strip:CreateFontString(nil, "OVERLAY")
    t:SetFont(font, size, "")
    t:SetTextColor(color[1], color[2], color[3], 1)
    return t
end
-- By letter count when the font hasn't loaded yet: the game says 0 then.
local function width(t) local w = t:GetStringWidth() return w > 0 and w or #(t:GetText() or "") * 7 end

local function place()
    strip:ClearAllPoints()
    local at = RG.db.goldAt
    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then strip:SetPoint("TOP", UIParent, "TOP", at[1], at[2]) else strip:SetPoint("TOP", UIParent, "TOP", 0, -2) end
end

local function draw()
    local s = RG.db.session
    if not s then begin() s = RG.db.session end
    local held = s and s.held
    local money, seconds = held and held.money or purse(), s and math.max(0, (held and held.at or time()) - s.from) or 0
    if not s or not money then return end
    local hides, cashed = RG.Skins.Worth(s)
    local made = money - s.money + hides - cashed
    -- In the first minute the hourly number would only jump around.
    local shown = { split(made), seconds >= 60 and split(made / seconds * 3600, true) or { "-", "", "" } }
    local x, list = 14, { groups[1], groups[2] }
    if hides > 0 then list[3], shown[3] = strip.skins, split(hides, true) end
    for _, t in ipairs({ strip.skins.label, strip.skins.line, unpack(strip.skins.parts) }) do t:SetShown(hides > 0) end
    for i, g in ipairs(list) do
        g.label:ClearAllPoints()
        g.label:SetPoint("LEFT", strip, "LEFT", x, 0)
        x = x + math.ceil(width(g.label)) + 8
        local from = x
        local red = made < 0 and i < 3
        local minus = red and shown[i][1] ~= "-"
        for n, t in ipairs(g.parts) do
            local say = shown[i][n]
            if minus and say ~= "" then say, minus = "-" .. say, false end
            t:SetText(say)
            local c = red and BAD or say == "-" and MUTED or COINS[n][2]
            t:SetTextColor(c[1], c[2], c[3], 1)
            t:ClearAllPoints()
            t:SetPoint("LEFT", strip, "LEFT", x, 0)
            if say ~= "" then x = x + math.ceil(width(t)) + 4 end
        end
        -- Grows in steps and doesn't shrink, so the strip doesn't twitch as the numbers change.
        g.wide = math.max(g.wide, math.ceil((x - 4 - from) / 8) * 8)
        x = from + g.wide + 11
        g.line:ClearAllPoints()
        g.line:SetPoint("LEFT", strip, "LEFT", x, 0)
        x = x + 12
    end
    clock:SetText(lasted(seconds))
    local c = held and AMBER or TEXT
    clock:SetTextColor(c[1], c[2], c[3], 1)
    pause.play:SetShown(held ~= nil)
    for _, t in ipairs(pause.bars) do t:SetShown(held == nil) end
    clock:SetPoint("LEFT", strip, "LEFT", x, 0)
    clock.wide = math.max(clock.wide, math.ceil(width(clock) / 8) * 8)
    strip:SetWidth(2 * math.ceil((x + clock.wide + 54) / 2))
end

local function build()
    strip = CreateFrame("Frame", "RotationGodGold", UIParent)
    strip:SetSize(320, HEIGHT)
    strip:SetFrameStrata("MEDIUM")
    local edge, back, mark = strip:CreateTexture(nil, "BACKGROUND"), strip:CreateTexture(nil, "BORDER"), strip:CreateTexture(nil, "ARTWORK")
    for _, t in ipairs({ edge, back, mark }) do t:SetTexture(WHITE) end
    edge:SetVertexColor(0.188, 0.212, 0.255, 1)
    edge:SetPoint("TOPLEFT", strip, "TOPLEFT", 0, 0)
    edge:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 0)
    back:SetVertexColor(0.067, 0.071, 0.094, 0.95)
    back:SetPoint("TOPLEFT", strip, "TOPLEFT", 1, -1)
    back:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", -1, 1)
    mark:SetVertexColor(0.93, 0.80, 0.33, 1)
    mark:SetPoint("TOPLEFT", strip, "TOPLEFT", 1, -1)
    mark:SetPoint("BOTTOMRIGHT", strip, "BOTTOMLEFT", 4, 1)
    groups = {}
    for i, name in ipairs({ "Session", "Per hour", "Skins" }) do
        local g = { label = text(PLAIN, 11, MUTED), parts = {}, wide = 0, line = strip:CreateTexture(nil, "ARTWORK") }
        g.label:SetText(name)
        for n = 1, 3 do g.parts[n] = text(BOLD, 12, TEXT) end
        g.line:SetTexture(WHITE)
        g.line:SetSize(1, 12)
        g.line:SetVertexColor(0.188, 0.212, 0.255, 1)
        groups[i] = g
    end
    strip.skins = table.remove(groups)
    strip.groups = groups
    clock = text(BOLD, 12, TEXT)
    clock.wide = 0
    strip.clock = clock
    reset = CreateFrame("Button", "RotationGodGoldReset", strip)
    reset:SetSize(24, HEIGHT)
    reset:SetPoint("RIGHT", strip, "RIGHT", -26, 0)
    local icon = reset:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(MEDIA .. "reset.tga")
    icon:SetSize(14, 14)
    icon:SetPoint("CENTER", reset, "CENTER", 0, 0)
    local function paint(c) icon:SetVertexColor(c[1], c[2], c[3], 1) end
    paint(MUTED)
    reset:SetScript("OnEnter", function(self)
        paint(TEXT)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Reset")
        GameTooltip:Show()
    end)
    reset:SetScript("OnLeave", function() paint(MUTED) GameTooltip:Hide() end)
    reset:SetScript("OnClick", function() begin() draw() end)
    pause = CreateFrame("Button", "RotationGodGoldPause", strip)
    pause:SetSize(22, HEIGHT)
    pause:SetPoint("RIGHT", strip, "RIGHT", -3, 0)
    pause.play, pause.bars = pause:CreateTexture(nil, "ARTWORK"), {}
    pause.play:SetTexture(MEDIA .. "play.tga")
    pause.play:SetSize(12, 12)
    pause.play:SetPoint("CENTER", pause, "CENTER", 0, 0)
    for i = 1, 2 do
        pause.bars[i] = pause:CreateTexture(nil, "ARTWORK")
        pause.bars[i]:SetTexture(WHITE)
        pause.bars[i]:SetSize(3, 10)
        pause.bars[i]:SetPoint("CENTER", pause, "CENTER", i == 1 and -3 or 3, 0)
    end
    local function shade(c)
        for _, t in ipairs({ pause.play, pause.bars[1], pause.bars[2] }) do t:SetVertexColor(c[1], c[2], c[3], 1) end
    end
    shade(MUTED)
    local function tip()
        GameTooltip:SetOwner(pause, "ANCHOR_BOTTOM")
        GameTooltip:SetText(RG.db.session and RG.db.session.held and "Start" or "Pause")
        GameTooltip:Show()
    end
    pause:SetScript("OnEnter", function() shade(TEXT) tip() end)
    pause:SetScript("OnLeave", function() shade(MUTED) GameTooltip:Hide() end)
    pause:SetScript("OnClick", function() toggle() draw() tip() end)
    strip:EnableMouse(true)
    strip:SetMovable(true)
    strip:SetClampedToScreen(true)
    strip:RegisterForDrag("LeftButton")
    strip:SetScript("OnDragStart", function(self) self:StartMoving() end)
    strip:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x = self:GetCenter()
        local mx = UIParent:GetCenter()
        RG.db.goldAt = { math.floor(x - mx + 0.5), math.min(0, math.floor(self:GetTop() - UIParent:GetTop() + 0.5)) }
        place()
    end)
    -- What the skins are and where the price is from.
    strip:SetScript("OnEnter", function(self)
        local list = RG.Skins.List(RG.db.session)
        if #list == 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText("Skins this session")
        for _, one in ipairs(list) do
            local coins = {}
            for _, part in ipairs(split(one.copper, true)) do if part ~= "" then coins[#coins + 1] = part end end
            GameTooltip:AddDoubleLine(one.count .. " " .. one.name, table.concat(coins, " ") .. (one.auction and "  auction" or "  vendor"), 0.945, 0.953, 0.969, 0.643, 0.675, 0.729)
        end
        GameTooltip:Show()
    end)
    strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    strip:SetScript("OnUpdate", function()
        local now = time()
        if now ~= last then last = now draw() end
    end)
end

function RG.GoldNow() if RG.db.gold and strip then draw() end end

-- Shows or hides it, and puts it where it belongs.
function RG.Gold()
    if not RG.db.gold then if strip then strip:Hide() end return end
    if not strip then build() end
    place()
    draw()
    strip:Show()
end

RG.OnStart(function()
    local s = RG.db.session
    if not sound(s) then RG.db.session = nil
    elseif type(s.held) ~= "table" or not tonumber(s.held.at) or not tonumber(s.held.money) then s.held = nil end
    if RG.db.session then RG.Skins.Check(RG.db.session) end
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_MONEY")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:SetScript("OnEvent", function(_, event, login)
        if event == "PLAYER_ENTERING_WORLD" then
            resume(login == true)
            RG.Gold()
        elseif event == "PLAYER_LOGOUT" then
            if RG.db.session then RG.db.session.left = time() end
        elseif RG.db.gold and strip then draw() end
    end)
end)
