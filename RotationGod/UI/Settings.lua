-- The minimap button and the settings window it opens.
local _, RG = ...
local MEDIA = "Interface\\AddOns\\RotationGod\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BOLD, PLAIN = MEDIA .. "Fonts\\Inter-SemiBold.ttf", MEDIA .. "Fonts\\Inter-Regular.ttf"
local C = { bg = { 0.067, 0.071, 0.094 }, surface = { 0.102, 0.114, 0.141 }, raised = { 0.141, 0.157, 0.196 }, border = { 0.188, 0.212, 0.255 }, text = { 0.945, 0.953, 0.969 },
    secondary = { 0.643, 0.675, 0.729 }, muted = { 0.443, 0.478, 0.537 }, accent = { 0.412, 0.655, 1 }, good = { 0.259, 0.788, 0.576 }, bad = { 0.937, 0.447, 0.447 }, dark = { 0.04, 0.05, 0.08 } }
local WIDTH, PAD, ROW, INNER = 400, 16, 36, 368
local window, painters, pages, tab, height = nil, {}, {}, nil, nil

local function tint(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or 1) end

---------------------------------------------------------------------------------- sharp edges
-- The window has its own scale, so that one unit is 1, 1.5, 2 or 3 pixels of your screen and never something in between.
-- The shapes are drawn for each of these. Everything sits on even units, which are whole pixels at every one of them.
local SCALES = { 1, 1.5, 2, 3 }
local unit, high, tall                              -- pixels a unit, the screen's height in units at scale 1 and in pixels
local function measure()
    local _, pixels = RG.Ask("GetPhysicalScreenSize")
    high = UIParent:GetHeight() * UIParent:GetEffectiveScale()
    tall = pixels and pixels > 0 and pixels or high
    if unit then return end
    -- Close to the size the rest of your interface has, and no taller than the screen.
    local want = UIParent:GetEffectiveScale() * tall / high
    unit = 1
    for _, s in ipairs(SCALES) do if math.abs(s - want) <= math.abs(unit - want) and s * 440 < tall * 0.92 then unit = s end end
end
local function sharp(frame)
    frame:SetIgnoreParentScale(true)
    frame:SetScale(unit * high / tall)
end
-- Puts a window's corner on a whole pixel: x from the left, y from the top, in units.
local function put(frame, x, y)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 2 * math.floor(x / 2 + 0.5), -2 * math.floor(y / 2 + 0.5))
end
local function drag(frame)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        put(self, self:GetLeft(), tall / unit - self:GetTop())
    end)
end

local function art(t, name, size)
    local n = 16
    while n < size do n = n * 2 end
    t:SetTexture(MEDIA .. "ui_" .. name .. "_" .. math.floor(unit * 10 + 0.5) .. ".tga")
    return n
end
local RADIUS = { round = 10, soft = 6 }
-- A rounded box in nine pieces. shape: "round" or "soft". kind: "fill" or "edge".
local function box(parent, shape, kind, layer)
    local corner, parts = RADIUS[shape], {}
    local c = corner * unit
    for y = 0, 2 do for x = 0, 2 do
        local t = parent:CreateTexture(nil, layer)
        local n = art(t, shape .. "_" .. kind, 2 * c + 2)
        local cut = { 0, c / n, (c + 2) / n, (2 * c + 2) / n }
        t:SetTexCoord(cut[x + 1], cut[x + 2], cut[y + 1], cut[y + 2])
        t:SetPoint("TOPLEFT", parent, (y < 2 and "TOP" or "BOTTOM") .. (x < 2 and "LEFT" or "RIGHT"), ({ 0, corner, -corner })[x + 1], ({ 0, -corner, corner })[y + 1])
        t:SetPoint("BOTTOMRIGHT", parent, (y == 0 and "TOP" or "BOTTOM") .. (x == 0 and "LEFT" or "RIGHT"), ({ corner, -corner, 0 })[x + 1], ({ -corner, corner, 0 })[y + 1])
        parts[#parts + 1] = t
    end end
    return function(color, a) for _, t in ipairs(parts) do tint(t, color, a) end end
end
local function picture(parent, name, size, layer)
    local t = parent:CreateTexture(nil, layer)
    local n = art(t, name, size * unit)
    t:SetTexCoord(0, size * unit / n, 0, size * unit / n)
    t:SetSize(size, size)
    return t
end
local function label(parent, text, size, color, font)
    local l = parent:CreateFontString(nil, "OVERLAY")
    l:SetFont(font or PLAIN, size, "")
    l:SetTextColor(color[1], color[2], color[3], 1)
    l:SetText(text)
    return l
end

---------------------------------------------------------------------------------- parts
local function button(parent, w, text, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 28)
    local fill, edge = box(b, "soft", "fill", "BACKGROUND"), box(b, "soft", "edge", "BORDER")
    b.label = label(b, text or "", 12, C.text, BOLD)
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    local function paint(hot) fill(hot and C.raised or C.surface) edge(hot and C.muted or C.border) end
    b:SetScript("OnEnter", function() paint(true) end)
    b:SetScript("OnLeave", function() paint(false) end)
    b:SetScript("OnClick", click)
    paint(false)
    return b
end
-- One box with the options side by side. The picked one is filled.
local function choices(parent, options, tallness, quiet, on, click)
    local f = CreateFrame("Frame", nil, parent)
    box(f, "soft", "fill", "BACKGROUND")(C.bg)
    box(f, "soft", "edge", "BORDER")(C.border)
    local x = 2
    for _, option in ipairs(options) do
        -- By letter count: the game reports no text width until the font has loaded.
        local w = option[3] or 2 * math.ceil((18 + #option[1] * 6.4) / 2)
        local b = CreateFrame("Button", nil, f)
        b:SetSize(w, tallness - 4)
        b:SetPoint("LEFT", f, "LEFT", x, 0)
        x = x + w
        local fill = box(b, "soft", "fill", "ARTWORK")
        local l = label(b, option[1], 12, C.secondary, BOLD)
        b.label = l
        l:SetPoint("CENTER", b, "CENTER", 0, 0)
        local function paint(hot)
            local picked = on(option[2])
            if picked then fill(quiet and C.raised or C.accent) else fill(C.bg, 0) end
            local c = picked and (quiet and C.text or C.dark) or hot and C.text or C.secondary
            l:SetTextColor(c[1], c[2], c[3], 1)
        end
        b:SetScript("OnEnter", function() paint(true) end)
        b:SetScript("OnLeave", function() paint(false) end)
        b:SetScript("OnClick", function() click(option[2]) end)
        painters[#painters + 1] = function() paint(false) end
    end
    f:SetSize(x + 2, tallness)
    return f
end

-- A page is a column of cards, a card a column of rows.
local function newPage(id, name)
    local p = CreateFrame("Frame", nil, window)
    p:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -106)
    p:SetSize(INNER, 10)
    p.id, p.name, p.y = id, name, 0
    pages[#pages + 1] = p
    return p
end
local function card(page)
    local f = CreateFrame("Frame", nil, page)
    f:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.y)
    box(f, "round", "fill", "BACKGROUND")(C.surface)
    box(f, "round", "edge", "BORDER")(C.border)
    f.y, f.page = 0, page
    f:SetSize(INNER, 10)
    return f
end
local function close(f, gap)
    f:SetHeight(f.y)
    f.page.y = f.page.y + f.y + (gap or 10)
end
-- The hint shows when you point at the row.
local function row(f, name, hint)
    local r = CreateFrame("Frame", nil, f)
    r:SetSize(INNER, ROW)
    r:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -f.y)
    if f.y > 0 then
        local line = r:CreateTexture(nil, "ARTWORK")
        line:SetTexture(WHITE)
        line:SetSize(INNER - 28, math.floor(unit) / unit)
        line:SetPoint("TOPLEFT", r, "TOPLEFT", 14, 0)
        tint(line, C.border, 0.6)
    end
    label(r, name, 12, C.text):SetPoint("LEFT", r, "LEFT", 14, 0)
    if hint then
        r:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(name)
            GameTooltip:AddLine(hint, 0.64, 0.68, 0.73, true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    f.y = f.y + ROW
    return r
end
local function choice(f, name, key, options, hint)
    local r = row(f, name, hint)
    choices(r, options, 28, false, function(v) return RG.db[key] == v end, function(v) RG.Set(key, v) end):SetPoint("RIGHT", r, "RIGHT", -12, 0)
end
local function stepper(f, name, key, low, most, step, show)
    local r = row(f, name)
    local b = CreateFrame("Frame", nil, r)
    b:SetSize(112, 28)
    b:SetPoint("RIGHT", r, "RIGHT", -12, 0)
    box(b, "soft", "fill", "BACKGROUND")(C.bg)
    box(b, "soft", "edge", "BORDER")(C.border)
    local value = label(b, "", 12, C.text, BOLD)
    value:SetPoint("CENTER", b, "CENTER", 0, 0)
    for _, way in ipairs({ -1, 1 }) do
        local p = CreateFrame("Button", nil, b)
        p:SetSize(28, 28)
        p:SetPoint(way < 0 and "LEFT" or "RIGHT", b, way < 0 and "LEFT" or "RIGHT", 0, 0)
        local sign = picture(p, way < 0 and "minus" or "plus", 12, "ARTWORK")
        sign:SetPoint("CENTER", p, "CENTER", 0, 0)
        local function paint(hot)
            local stop = way < 0 and RG.db[key] <= low + 0.001 or way > 0 and RG.db[key] >= most - 0.001
            tint(sign, stop and C.border or hot and C.text or C.secondary)
        end
        p:SetScript("OnEnter", function() paint(true) end)
        p:SetScript("OnLeave", function() paint(false) end)
        p:SetScript("OnClick", function() RG.Set(key, math.max(low, math.min(most, RG.db[key] + way * step))) end)
        painters[#painters + 1] = function() paint(false) end
    end
    painters[#painters + 1] = function() value:SetText(show(RG.db[key])) end
end
local function switch(f, name, key, hint, also)
    local r = row(f, name, hint)
    local b = CreateFrame("Button", nil, r)
    b:SetSize(36, 20)
    b:SetPoint("RIGHT", r, "RIGHT", -14, 0)
    local fill, edge = box(b, "round", "fill", "BACKGROUND"), box(b, "round", "edge", "BORDER")
    local knob = picture(b, "knob", 12, "ARTWORK")
    b:SetScript("OnClick", function()
        RG.Set(key, not RG.db[key])
        if also then also(RG.db[key]) end
    end)
    painters[#painters + 1] = function()
        local on = RG.db[key]
        fill(on and C.accent or C.bg)
        edge(on and C.accent or C.border)
        tint(knob, on and C.dark or C.muted)
        knob:ClearAllPoints()
        knob:SetPoint("LEFT", b, "LEFT", on and 20 or 4, 0)
    end
end

---------------------------------------------------------------------------------- the pages
local function percent(v) return ("%d%%"):format(v * 100 + 0.5) end
local function fightPage()
    local p = newPage("fight", "Rotation")
    local f = card(p)
    choice(f, "Show", "when", { { "With a target", "target" }, { "In fights", "combat" }, { "Always", "always" } })
    choice(f, "Big cooldowns", "cooldowns", { { "Bosses", "boss" }, { "Always", "always" }, { "Never", "never" } })
    if RG.className == "ROGUE" then
        choice(f, "Backstab", "backstab", { { "Auto", "auto" }, { "On", "on" }, { "Off", "off" } }, "Auto goes by your talents and your dagger.")
        close(f)
        f = card(p)
        switch(f, "Open from Stealth", "stealth", "Suggests Stealth before the fight.")
        switch(f, "Vanish for a second Garrote", "vanish", "With the big cooldowns, in a group only.")
        switch(f, "Thistle Tea", "items", "When you carry some and run dry.")
        switch(f, "Several enemies", "count", "Two or more: Blade Flurry. With Death Mark, three or more: Rupture each, Eviscerate the dying.")
    elseif RG.className == "MAGE" then
        choice(f, "School", "school", { { "Auto", "auto" }, { "Arcane", "arcane" }, { "Fire", "fire" }, { "Frost", "frost" } }, "Auto goes by your talents.")
        close(f)
        f = card(p)
        switch(f, "Step in for Cone of Cold", "cone", "Frost only. Off: you stay at range, for less damage.")
        switch(f, "Mana gems", "items", "When you carry one and nothing of it is wasted.")
        switch(f, "Count enemies", "count", "By their nameplates. Three or more: Blizzard. Four or more: Flamestrike.")
    elseif RG.className == "SHAMAN" then
        choice(f, "Fight", "form", { { "Auto", "auto" }, { "Ranged", "ranged" }, { "Melee", "melee" } }, "Auto goes by your talents.")
        close(f)
        f = card(p)
        switch(f, "Totems", "totems", "Against elites and bosses. Magma Totem for several enemies too.")
        switch(f, "Count enemies", "count", "By their nameplates. Two or more: Chain Lightning, or Fire Nova up close.")
    elseif RG.className == "PALADIN" then
        choice(f, "Fight", "duty", { { "Auto", "auto" }, { "Ret", "ret" }, { "Prot", "prot" } }, "Auto: Prot with those talents and a shield, otherwise Ret.")
        close(f)
        f = card(p)
        switch(f, "Judge the Crusader", "crusader", "On bosses, and when a tank pulls. Switch it off when another paladin does it.")
        switch(f, "Count enemies", "count", "By their nameplates. Two or more: Consecration sooner, Holy Wrath on undead and demons.")
    else
        choice(f, "Fight", "style", { { "Auto", "auto" }, { "Ranged", "ranged" }, { "Weave", "weave" }, { "Melee", "melee" } }, "Auto goes by your talents.")
        close(f)
        f = card(p)
        switch(f, "Hunter's Mark", "mark", "Switch it off when another hunter keeps it up.")
        switch(f, "Count enemies", "count", "By their nameplates. Two or more: Multi-Shot. Four or more: Volley.")
    end
    close(f)
end
local function lookPage()
    local p = newPage("look", "Look")
    local f = card(p)
    stepper(f, "Icons after the big one", "upcoming", 0, 6, 1, tostring)
    stepper(f, "Size", "size", 32, 96, 4, tostring)
    stepper(f, "Smaller icons", "small", 0.4, 1, 0.06, percent)
    stepper(f, "Opacity", "alpha", 0.3, 1, 0.1, percent)
    choice(f, "Direction", "grow", { { "Right", "RIGHT" }, { "Left", "LEFT" }, { "Up", "UP" }, { "Down", "DOWN" } })
    close(f)
    f = card(p)
    if RG.className == "ROGUE" then switch(f, "Combo points", "points") end
    if RG.class then switch(f, RG.class.energy == 0 and "Mana bar" or "Energy bar", "energy") end
    switch(f, "Key bindings on the icons", "keys")
    close(f)
end
local function alertPage()
    local p = newPage("alerts", "Extras")
    local f = card(p)
    if RG.className == "ROGUE" then
        switch(f, "Poisons and Flash Powder", "poisons", "A small window when you run out. Not while resting.")
        switch(f, "Flash Powder flashes", "flash", "In capital cities only. Red when you have none left, amber when you run low.", function(on) if RG.FlashNow then RG.FlashNow(on) end end)
        switch(f, "Pick Lock button", "locks", "Shows when a box in your bags can be picked. One click picks one lock. Not in fights or at shops.")
        switch(f, "Open boxes too", "unbox", "The next click opens the box you picked. Off: it only picks, one box after another, and never opens them. For other people's boxes.")
    elseif RG.className == "HUNTER" then
        switch(f, "Pet and ammo", "poisons", "A small window when something is missing. Not while resting.")
    elseif RG.className == "MAGE" then
        switch(f, "Mana gem", "poisons", "A small window when you carry none. Not while resting.")
    elseif RG.className == "SHAMAN" then
        switch(f, "Weapon buff", "poisons", "A small window when it's missing or about to run out. Not while resting.")
    elseif RG.className == "PALADIN" then
        switch(f, "Blessing, aura and Righteous Fury", "poisons", "A small window when one is missing. Not while resting.")
    end
    switch(f, "Gold tracker", "gold", "A thin strip with the gold you made, how much that is an hour, and for how long. Goes on after a logout, until you press reset. Drag it anywhere.", function() RG.Gold() end)
    switch(f, "Skins in the gold tracker", "skins", "Leather, hides and scales you loot, at the auction or vendor price, whichever is higher. Auction prices need Forever Profiteer or Auctionator.", function() if RG.GoldNow then RG.GoldNow() end end)
    switch(f, "New version", "updates", "One line in chat when someone in your guild or group has a newer one. They see your version number, nothing else.")
    close(f)
end
-- Which talents you want: a spec, its builds, and how yours compare.
local function talentPage()
    local p = newPage("talents", "Talents")
    local f = card(p)
    local specs, rows = { { "Auto", 0 } }, {}
    for i, tree in ipairs(RG.class.trees) do specs[#specs + 1] = { RG.class.short and RG.class.short[i] or tree, i } end
    local r = row(f, "Spec")
    choices(r, specs, 28, false, function(v) return RG.db.spec == v end, function(v)
        local first = RG.Talents.Builds(v)[1]
        RG.db.build = first and first.id or ""
        RG.Set("spec", v)
    end):SetPoint("RIGHT", r, "RIGHT", -12, 0)
    r = row(f, "Build")
    for tree = 1, #RG.class.trees do
        local options = {}
        for _, b in ipairs(RG.Talents.Builds(tree)) do options[#options + 1] = { b.name, b.id } end
        rows[tree] = choices(r, options, 28, false, function(v) return RG.db.build == v end, function(v) RG.Set("build", v) end)
        rows[tree]:SetPoint("RIGHT", r, "RIGHT", -12, 0)
    end
    local auto = label(r, "", 12, C.secondary)
    auto:SetPoint("RIGHT", r, "RIGHT", -14, 0)
    close(f)
    f = card(p)
    f.y = 44
    local dot = picture(f, "dot", 8, "ARTWORK")
    dot:SetPoint("LEFT", f, "LEFT", 14, 0)
    local say = label(f, "", 12, C.secondary)
    say:SetPoint("LEFT", f, "LEFT", 30, 0)
    say:SetWidth(INNER - 44)
    say:SetJustifyH("LEFT")
    close(f)
    painters[#painters + 1] = function()
        for tree, one in ipairs(rows) do one:SetShown(RG.db.spec == tree) end
        local advice = RG.Talents.Advice()
        local text, kind = RG.Talents.Say(advice)
        auto:SetText(RG.db.spec == 0 and advice and advice.build and RG.Talents.Title(advice.build) or "")
        tint(dot, kind == "bad" and C.bad or kind == "good" and C.good or kind == "todo" and C.accent or C.muted)
        say:SetText(text)
    end
end

---------------------------------------------------------------------------------- report window
local sheet
local function showReport()
    if not sheet then
        sheet = CreateFrame("Frame", "RotationGodReport", UIParent)
        sharp(sheet)
        sheet:SetSize(460, 140)
        put(sheet, (UIParent:GetWidth() * UIParent:GetEffectiveScale() / sheet:GetScale() - 460) / 2, (tall / unit - 140) / 2 - 60)
        sheet:SetFrameStrata("DIALOG")
        drag(sheet)
        box(sheet, "round", "fill", "BACKGROUND")(C.bg)
        box(sheet, "round", "edge", "BORDER")(C.border)
        label(sheet, "Report", 14, C.text, BOLD):SetPoint("TOPLEFT", sheet, "TOPLEFT", PAD, -14)
        label(sheet, "Press Ctrl+C to copy, then paste it where you want it. It holds no names.", 11, C.secondary):SetPoint("TOPLEFT", sheet, "TOPLEFT", PAD, -36)
        local field = CreateFrame("Frame", nil, sheet)
        field:SetSize(460 - PAD * 2, 28)
        field:SetPoint("TOPLEFT", sheet, "TOPLEFT", PAD, -58)
        box(field, "soft", "fill", "BACKGROUND")(C.surface)
        box(field, "soft", "edge", "BORDER")(C.border)
        local edit = CreateFrame("EditBox", nil, field)
        edit:SetFont(PLAIN, 11, "")
        edit:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
        edit:SetPoint("LEFT", field, "LEFT", 10, 0)
        edit:SetSize(460 - PAD * 2 - 20, 22)
        edit:SetMultiLine(false)
        edit:SetMaxLetters(0)
        edit:SetAutoFocus(false)
        edit:SetScript("OnEscapePressed", function() sheet:Hide() end)
        sheet.edit = edit
        button(sheet, 80, "Close", function() sheet:Hide() end):SetPoint("BOTTOMRIGHT", sheet, "BOTTOMRIGHT", -PAD, 14)
        tinsert(UISpecialFrames, "RotationGodReport")
    end
    sheet:Show()
    -- One line, so the box stays small. The line breaks come back as " | " when pasted.
    sheet.edit:SetText((RG.Report.Text():gsub("\n+", " | ")))
    sheet.edit:SetFocus()
    sheet.edit:HighlightText()
end

---------------------------------------------------------------------------------- the window
local function build()
    measure()
    window = CreateFrame("Frame", "RotationGodSettings", UIParent)
    sharp(window)
    window:SetFrameStrata("HIGH")
    drag(window)
    box(window, "round", "fill", "BACKGROUND")(C.bg)
    box(window, "round", "edge", "BORDER")(C.border)
    local logo = picture(window, "logo", 24, "ARTWORK")
    logo:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -16)
    tint(logo, C.accent)
    label(window, "RotationGod", 15, C.text, BOLD):SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 36, -12)
    local about = label(window, "", 11, C.secondary)
    about:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 36, -30)
    painters[#painters + 1] = function()
        if not RG.class then about:SetText("No rotation for your class yet") return end
        local spec, points, sum = RG.Tracker.Spec()
        about:SetText(RG.class.name .. (spec and "  |  " .. spec .. " " .. points or sum == 0 and "  |  No talents yet" or ""))
    end
    local quit = CreateFrame("Button", nil, window)
    quit:SetSize(28, 28)
    quit:SetPoint("TOPRIGHT", window, "TOPRIGHT", -10, -12)
    local x = picture(quit, "close", 12, "ARTWORK")
    x:SetPoint("CENTER", quit, "CENTER", 0, 0)
    tint(x, C.secondary)
    quit:SetScript("OnEnter", function() tint(x, C.text) end)
    quit:SetScript("OnLeave", function() tint(x, C.secondary) end)
    quit:SetScript("OnClick", function() window:Hide() end)

    if RG.class then fightPage() end
    lookPage()
    alertPage()
    if RG.class and RG.class.builds then talentPage() end
    tab = pages[1].id
    local names, most = {}, 0
    for i, p in ipairs(pages) do
        names[i] = { p.name, p.id, 2 * math.floor((INNER - 4) / #pages / 2) }
        most = math.max(most, p.y)
    end
    local bar = choices(window, names, 32, true, function(v) return tab == v end, function(v) tab = v RG.RefreshSettings() end)
    bar:SetWidth(INNER)
    bar:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -62)
    window.pages = pages
    painters[#painters + 1] = function() for _, p in ipairs(pages) do p:SetShown(tab == p.id) end end

    -- The same height for every tab, so nothing jumps.
    height = 106 + most + 14 + 28 + PAD + 12
    label(window, "Drag the icons to move them while this is open.", 11, C.muted):SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, PAD + 28 + 10)
    local report = button(window, 116, "Copy report", showReport)
    report:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD, PAD)
    local reset = button(window, 120, "Reset position", function() RG.ResetPlace() end)
    reset:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD + 124, PAD)
    local hide = button(window, 116, "", function() RG.Set("shown", not RG.db.shown) end)
    hide:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", PAD + 252, PAD)
    painters[#painters + 1] = function() hide.label:SetText(RG.db.shown and "Hide icons" or "Show icons") end
    window:SetSize(WIDTH, height)
    local wide = UIParent:GetWidth() * UIParent:GetEffectiveScale() / window:GetScale()
    put(window, math.min(wide - WIDTH - 20, wide * 0.6), (tall / unit - height) / 2)
    window:SetScript("OnHide", function() RG.Layout() RG.Update(true) end)
    tinsert(UISpecialFrames, "RotationGodSettings")
    window:Hide()
end

function RG.SettingsShown() return window ~= nil and window:IsShown() end
function RG.RefreshSettings()
    if not RG.SettingsShown() then return end
    for _, paint in ipairs(painters) do paint() end
end
function RG.ToggleSettings()
    if not RG.db then return end
    if not window then build() end
    if window:IsShown() then window:Hide() return end
    -- In case the resolution changed since.
    measure()
    window:SetScale(unit * high / tall)
    window:Show()
    RG.RefreshSettings()
    RG.Layout()
    RG.Update(true)
end

---------------------------------------------------------------------------------- minimap
RG.OnStart(function()
    if not Minimap then return end
    local b = CreateFrame("Button", "RotationGodMinimapButton", Minimap)
    b:SetSize(30, 30)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    local function disc(size, layer, color)
        local t = b:CreateTexture(nil, layer)
        t:SetTexture(MEDIA .. "circle.tga")
        t:SetSize(size, size)
        t:SetPoint("CENTER", b, "CENTER", 0, 0)
        tint(t, color)
        return t
    end
    local rim = disc(30, "BACKGROUND", C.border)
    disc(26, "BORDER", C.bg)
    local logo = b:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(MEDIA .. "logo.tga")
    logo:SetSize(19, 19)
    logo:SetPoint("CENTER", b, "CENTER", 0, 0)
    tint(logo, C.accent)
    local function put()
        local a, r = math.rad(RG.db.minimap), Minimap:GetWidth() / 2 + 8
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
    end
    local function follow()
        local x, y = GetCursorPosition()
        local scale, mx, my = Minimap:GetEffectiveScale(), Minimap:GetCenter()
        RG.db.minimap = math.deg(math.atan2(y / scale - my, x / scale - mx))
        put()
    end
    b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", follow) end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function() RG.ToggleSettings() end)
    b:SetScript("OnEnter", function(self)
        tint(rim, C.accent)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("RotationGod")
        GameTooltip:AddLine("Click for settings. Drag to move.", 0.64, 0.68, 0.73)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() tint(rim, C.border) GameTooltip:Hide() end)
    put()
    RG.minimapButton = b
end)
