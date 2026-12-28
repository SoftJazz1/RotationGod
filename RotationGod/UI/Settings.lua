-- The minimap button and the settings window it opens.
local _, RG = ...
local MEDIA = "Interface\\AddOns\\RotationGod\\Media\\"
local BOLD, PLAIN = MEDIA .. "Fonts\\Inter-SemiBold.ttf", MEDIA .. "Fonts\\Inter-Regular.ttf"
local C = { bg = { 0.067, 0.071, 0.094 }, surface = { 0.102, 0.114, 0.141 }, raised = { 0.141, 0.157, 0.196 }, border = { 0.188, 0.212, 0.255 }, text = { 0.945, 0.953, 0.969 },
    secondary = { 0.643, 0.675, 0.729 }, muted = { 0.443, 0.478, 0.537 }, accent = { 0.412, 0.655, 1 }, good = { 0.259, 0.788, 0.576 }, bad = { 0.937, 0.447, 0.447 }, dark = { 0.04, 0.05, 0.08 } }
local WIDTH, PAD, ROW = 340, 16, 31
local window, painters = nil, {}

local function tint(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or 1) end
-- A rounded box from one 64-pixel picture, corners kept sharp.
local function box(parent, art, corner, layer)
    local parts = {}
    for y = 0, 2 do for x = 0, 2 do
        local t = parent:CreateTexture(nil, layer)
        t:SetTexture(MEDIA .. art .. ".tga")
        local cut = { 0, 0.34, 0.66, 1 }
        t:SetTexCoord(cut[x + 1], cut[x + 2], cut[y + 1], cut[y + 2])
        t:SetPoint("TOPLEFT", parent, (y < 2 and "TOP" or "BOTTOM") .. (x < 2 and "LEFT" or "RIGHT"), ({ 0, corner, -corner })[x + 1], ({ 0, -corner, corner })[y + 1])
        t:SetPoint("BOTTOMRIGHT", parent, (y == 0 and "TOP" or "BOTTOM") .. (x == 0 and "LEFT" or "RIGHT"), ({ corner, -corner, 0 })[x + 1], ({ -corner, corner, 0 })[y + 1])
        parts[#parts + 1] = t
    end end
    return function(c, a) for _, t in ipairs(parts) do tint(t, c, a) end end
end
local function label(parent, text, size, color, font)
    local l = parent:CreateFontString(nil, "OVERLAY")
    l:SetFont(font or PLAIN, size, "")
    l:SetTextColor(color[1], color[2], color[3], 1)
    l:SetText(text)
    return l
end
local function button(parent, w, h, text, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.fill, b.edge = box(b, "small_fill", 5, "BACKGROUND"), box(b, "small_edge", 5, "BORDER")
    b.label = label(b, text or "", 11, C.text, BOLD)
    b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
    b.on = false
    function b:Paint(hot)
        self.fill(self.on and C.accent or hot and C.raised or C.surface)
        self.edge(self.on and C.accent or C.border)
        local c = self.on and C.dark or C.text
        self.label:SetTextColor(c[1], c[2], c[3], 1)
    end
    b:SetScript("OnEnter", function(self) self:Paint(true) end)
    b:SetScript("OnLeave", function(self) self:Paint(false) end)
    b:SetScript("OnClick", click)
    b:Paint(false)
    return b
end

local function rowAt(name, y, hint)
    local l = label(window, name, 12, C.text)
    l:SetPoint("LEFT", window, "TOPLEFT", PAD, y - (hint and 9 or 13))
    if hint then
        local h = label(window, hint, 10, C.muted)
        h:SetPoint("LEFT", window, "TOPLEFT", PAD, y - 23)
    end
end
local function stepper(name, key, low, high, step, show, y)
    rowAt(name, y)
    local more = button(window, 26, 24, "+", function() RG.Set(key, math.min(high, RG.db[key] + step)) end)
    local less = button(window, 26, 24, "-", function() RG.Set(key, math.max(low, RG.db[key] - step)) end)
    local value = label(window, "", 12, C.text, BOLD)
    more:SetPoint("RIGHT", window, "TOPRIGHT", -PAD, y - 13)
    value:SetPoint("CENTER", window, "TOPRIGHT", -PAD - 26 - 26, y - 13)
    less:SetPoint("RIGHT", window, "TOPRIGHT", -PAD - 26 - 52, y - 13)
    painters[#painters + 1] = function() value:SetText(show(RG.db[key])) end
    return more, less
end
local function choice(name, key, options, y)
    rowAt(name, y)
    local right = -PAD
    for i = #options, 1, -1 do
        local text, value = options[i][1], options[i][2]
        local b = button(window, 10, 24, text, function() RG.Set(key, value) end)
        -- By letter count: the game reports no text width until the font has loaded.
        local w = 20 + math.ceil(#text * 6.4)
        b:SetSize(w, 24)
        b:SetPoint("RIGHT", window, "TOPRIGHT", right, y - 13)
        right = right - w - 4
        painters[#painters + 1] = function() b.on = RG.db[key] == value b:Paint(false) end
    end
end
local function switch(name, hint, key, y)
    rowAt(name, y, hint)
    local b = CreateFrame("Button", nil, window)
    b:SetSize(20, 20)
    b:SetPoint("RIGHT", window, "TOPRIGHT", -PAD, y - (hint and 16 or 13))
    local fill, edge = box(b, "small_fill", 5, "BACKGROUND"), box(b, "small_edge", 5, "BORDER")
    local mark = b:CreateTexture(nil, "ARTWORK")
    mark:SetTexture(MEDIA .. "check.tga")
    mark:SetSize(16, 16)
    mark:SetPoint("CENTER", b, "CENTER", 0, 0)
    tint(mark, C.dark)
    b:SetScript("OnClick", function() RG.Set(key, not RG.db[key]) end)
    painters[#painters + 1] = function()
        fill(RG.db[key] and C.accent or C.surface) edge(RG.db[key] and C.accent or C.border)
        mark:SetShown(RG.db[key])
    end
end

-- Which talents you want: a spec, its builds, and how yours compare.
local function talentRows(y)
    rowAt("Spec", y)
    rowAt("Build", y - 30)
    local function row(options, at, on, click)
        local right, list = -PAD, {}
        for i = #options, 1, -1 do
            local b = button(window, 20 + math.ceil(#options[i][1] * 6.4), 24, options[i][1], function() click(options[i][2]) end)
            b:SetPoint("RIGHT", window, "TOPRIGHT", right, at - 13)
            right = right - 20 - math.ceil(#options[i][1] * 6.4) - 4
            list[#list + 1] = b
            painters[#painters + 1] = function() b.on = on(options[i][2]) b:Paint(false) end
        end
        return list
    end
    local specs, rows = { { "Auto", 0 } }, {}
    for i, tree in ipairs(RG.class.trees) do specs[#specs + 1] = { RG.class.short and RG.class.short[i] or tree, i } end
    row(specs, y, function(v) return RG.db.spec == v end, function(v)
        local first = RG.Talents.Builds(v)[1]
        RG.db.build = first and first.id or ""
        RG.Set("spec", v)
    end)
    for tree = 1, #RG.class.trees do
        local options = {}
        for _, b in ipairs(RG.Talents.Builds(tree)) do options[#options + 1] = { b.name, b.id } end
        rows[tree] = row(options, y - 30, function(v) return RG.db.build == v end, function(v) RG.Set("build", v) end)
    end
    local auto = label(window, "", 12, C.secondary)
    auto:SetPoint("RIGHT", window, "TOPRIGHT", -PAD, y - 43)
    local say = label(window, "", 11, C.secondary)
    say:SetPoint("LEFT", window, "TOPLEFT", PAD, y - 66)
    painters[#painters + 1] = function()
        for tree, list in ipairs(rows) do for _, b in ipairs(list) do b:SetShown(RG.db.spec == tree) end end
        local advice = RG.Talents.Advice()
        local text, kind = RG.Talents.Say(advice)
        auto:SetText(RG.db.spec == 0 and advice and advice.build and RG.Talents.Title(advice.build) or "")
        local c = kind == "bad" and C.bad or kind == "good" and C.good or kind == "todo" and C.accent or C.secondary
        say:SetText(text)
        say:SetTextColor(c[1], c[2], c[3], 1)
    end
end

---------------------------------------------------------------------------------- report window
local sheet
local function showReport()
    if not sheet then
        sheet = CreateFrame("Frame", "RotationGodReport", UIParent)
        sheet:SetSize(460, 130)
        sheet:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
        sheet:SetFrameStrata("DIALOG")
        sheet:EnableMouse(true)
        box(sheet, "panel_fill", 10, "BACKGROUND")(C.bg, 0.98)
        box(sheet, "panel_edge", 10, "BORDER")(C.border)
        local head = label(sheet, "Report", 14, C.text, BOLD)
        head:SetPoint("TOPLEFT", sheet, "TOPLEFT", PAD, -14)
        local how = label(sheet, "Press Ctrl+C to copy, then paste it where you want it. It holds no names.", 11, C.secondary)
        how:SetPoint("TOPLEFT", sheet, "TOPLEFT", PAD, -36)
        local edit = CreateFrame("EditBox", nil, sheet)
        edit:SetFont(PLAIN, 11, "")
        edit:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
        edit:SetPoint("TOPLEFT", sheet, "TOPLEFT", PAD, -58)
        edit:SetSize(460 - PAD * 2, 22)
        edit:SetMultiLine(false)
        edit:SetMaxLetters(0)
        edit:SetAutoFocus(false)
        edit:SetScript("OnEscapePressed", function() sheet:Hide() end)
        sheet.edit = edit
        local done = button(sheet, 80, 24, "Close", function() sheet:Hide() end)
        done:SetPoint("BOTTOMRIGHT", sheet, "BOTTOMRIGHT", -PAD, 12)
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
    window = CreateFrame("Frame", "RotationGodSettings", UIParent)
    window:SetPoint("CENTER", UIParent, "CENTER", 330, 0)
    window:SetFrameStrata("HIGH")
    window:EnableMouse(true)
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", function(self) self:StartMoving() end)
    window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    box(window, "panel_fill", 10, "BACKGROUND")(C.bg, 0.97)
    box(window, "panel_edge", 10, "BORDER")(C.border)
    local logo = window:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(MEDIA .. "logo.tga")
    logo:SetSize(26, 26)
    logo:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, -14)
    tint(logo, C.accent)
    label(window, "RotationGod", 15, C.text, BOLD):SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 36, -12)
    local about = label(window, "", 11, C.secondary)
    about:SetPoint("TOPLEFT", window, "TOPLEFT", PAD + 36, -31)
    painters[#painters + 1] = function()
        if not RG.class then about:SetText("No rotation for your class yet") return end
        local spec, points, sum = RG.Tracker.Spec()
        about:SetText(RG.class.name .. (spec and "  |  " .. spec .. " " .. points or sum == 0 and "  |  No talents yet" or ""))
    end
    local close = CreateFrame("Button", nil, window)
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -14)
    local x = close:CreateTexture(nil, "ARTWORK")
    x:SetTexture(MEDIA .. "close.tga")
    x:SetSize(18, 18)
    x:SetPoint("CENTER", close, "CENTER", 0, 0)
    tint(x, C.secondary)
    close:SetScript("OnEnter", function() tint(x, C.text) end)
    close:SetScript("OnLeave", function() tint(x, C.secondary) end)
    close:SetScript("OnClick", function() window:Hide() end)

    local y = -60
    local function down(n) y = y - (n or ROW) end
    stepper("Icons after the big one", "upcoming", 0, 6, 1, tostring, y) down()
    stepper("Size", "size", 32, 96, 4, tostring, y) down()
    stepper("Smaller icons", "small", 0.4, 1, 0.06, function(v) return ("%d%%"):format(v * 100 + 0.5) end, y) down()
    stepper("Opacity", "alpha", 0.3, 1, 0.1, function(v) return ("%d%%"):format(v * 100 + 0.5) end, y) down()
    choice("Direction", "grow", { { "Right", "RIGHT" }, { "Left", "LEFT" }, { "Up", "UP" }, { "Down", "DOWN" } }, y) down()
    choice("Show", "when", { { "With a target", "target" }, { "In fights", "combat" }, { "Always", "always" } }, y) down()
    choice("Big cooldowns", "cooldowns", { { "Bosses", "boss" }, { "Always", "always" }, { "Never", "never" } }, y) down()
    if RG.className == "ROGUE" then
        choice("Backstab", "backstab", { { "Auto", "auto" }, { "On", "on" }, { "Off", "off" } }, y) down(36)
        switch("Open from Stealth", "Suggests Stealth before the fight.", "stealth", y) down(36)
        switch("Vanish for a second Garrote", "With the big cooldowns, in a group only.", "vanish", y) down(36)
        switch("Thistle Tea", "When you carry some and run dry.", "items", y) down(36)
        switch("Poison and Flash Powder reminder", "A small window when you run out. Not while resting.", "poisons", y) down(36)
        switch("Combo points", nil, "points", y) down(28)
        switch("Energy bar", nil, "energy", y) down(28)
    elseif RG.className == "HUNTER" then
        choice("Fight", "style", { { "Auto", "auto" }, { "Ranged", "ranged" }, { "Weave", "weave" }, { "Melee", "melee" } }, y) down(36)
        switch("Hunter's Mark", "Off when another hunter keeps it up.", "mark", y) down(36)
        switch("Count enemies", "By nameplates. Two or more: Multi-Shot. Four: Volley.", "count", y) down(36)
        switch("Pet and ammo reminder", "When something is missing. Not while resting.", "poisons", y) down(36)
        switch("Mana bar", nil, "energy", y) down(28)
    end
    switch("Key bindings on the icons", nil, "keys", y) down(28)
    switch("Say when a new version is out", nil, "updates", y) down(RG.class and RG.class.builds and 34 or 42)
    if RG.class and RG.class.builds then talentRows(y) down(80) end
    local tip = label(window, "Drag the icons to move them while this is open.", 11, C.secondary)
    tip:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, y) down(24)
    local report = button(window, 92, 26, "Copy report", showReport)
    report:SetPoint("TOPLEFT", window, "TOPLEFT", PAD, y)
    local reset = button(window, 104, 26, "Reset position", function() RG.ResetPlace() end)
    reset:SetPoint("LEFT", report, "RIGHT", 6, 0)
    local hide = button(window, 96, 26, "", function() RG.Set("shown", not RG.db.shown) end)
    hide:SetPoint("LEFT", reset, "RIGHT", 6, 0)
    painters[#painters + 1] = function() hide.label:SetText(RG.db.shown and "Hide icons" or "Show icons") end
    down(40)
    window:SetSize(WIDTH, -y)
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
