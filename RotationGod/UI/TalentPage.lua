-- Marks on the game's own talents page: +2 where your free points go, -2 on points outside the build you picked.
-- It only draws. You click the talents yourself.
local _, RG = ...
local MEDIA = "Interface\\AddOns\\RotationGod\\Media\\"
local BOLD = MEDIA .. "Fonts\\Inter-SemiBold.ttf"
local COLORS = { bad = { 0.937, 0.447, 0.447 }, todo = { 0.259, 0.788, 0.576 }, good = { 0.259, 0.788, 0.576 }, none = { 0.643, 0.675, 0.729 } }
local page, layer, line, marks, dirty, shownConfig = nil, nil, nil, {}, true, nil

local function mark(i)
    if marks[i] then return marks[i] end
    local f = CreateFrame("Frame", nil, layer)
    f:SetSize(24, 16)
    f:SetFrameLevel(layer:GetFrameLevel() + 2)
    f.edge = f:CreateTexture(nil, "BACKGROUND")
    f.edge:SetColorTexture(0.04, 0.05, 0.08, 1)
    f.edge:SetPoint("TOPLEFT", f, "TOPLEFT", -1, 1)
    f.edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 1, -1)
    f.fill = f:CreateTexture(nil, "BORDER")
    f.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    f.fill:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    f.fill:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    f.text = f:CreateFontString(nil, "OVERLAY")
    f.text:SetFont(BOLD, 12, "")
    f.text:SetTextColor(0.04, 0.05, 0.08, 1)
    f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
    marks[i] = f
    return f
end

local function paint()
    local used, a = 0, nil
    local looking = page.IsInspecting and page:IsInspecting()
    if not looking then a = RG.Talents.Advice(page.GetConfigID and page:GetConfigID() or nil) end
    local function put(id, text, color)
        local button = page.GetTalentButtonByNodeID and page:GetTalentButtonByNodeID(a.nodes[id])
        if not button then return end
        used = used + 1
        local f = mark(used)
        f:ClearAllPoints()
        f:SetPoint("CENTER", button, "TOPLEFT", 2, -2)
        f.fill:SetVertexColor(color[1], color[2], color[3], 1)
        f.text:SetText(text)
        f:Show()
    end
    if a then
        for id, n in pairs(a.add) do put(id, "+" .. n, COLORS.todo) end
        if a.respec then for id, n in pairs(a.over) do put(id, "-" .. n, COLORS.bad) end end
        local text, kind = RG.Talents.Say(a)
        line.text:SetText((a.build and RG.Talents.Title(a.build) .. ": " or "") .. text)
        local c = COLORS[kind]
        line.text:SetTextColor(c[1], c[2], c[3], 1)
    end
    line:SetShown(a ~= nil)
    for i = used + 1, #marks do marks[i]:Hide() end
end

local function build()
    page = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
    if not page or layer or not RG.class or not RG.class.builds then return end
    layer = CreateFrame("Frame", "RotationGodTalentMarks", page)
    layer:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    layer:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    -- Above the talents, below the game's own search list and dialogs.
    layer:SetFrameLevel(page:GetFrameLevel() + 1200)
    -- The strip left of the game's Apply button is empty.
    line = CreateFrame("Button", nil, layer)
    line:SetSize(480, 26)
    line:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 22, 6)
    line.logo = line:CreateTexture(nil, "ARTWORK")
    line.logo:SetTexture(MEDIA .. "logo.tga")
    line.logo:SetSize(18, 18)
    line.logo:SetPoint("LEFT", line, "LEFT", 0, 0)
    line.logo:SetVertexColor(0.412, 0.655, 1, 1)
    line.text = line:CreateFontString(nil, "OVERLAY")
    line.text:SetFont(BOLD, 12, "")
    line.text:SetPoint("LEFT", line, "LEFT", 25, 0)
    line:SetScript("OnClick", function() RG.ToggleSettings() end)
    line:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("RotationGod")
        GameTooltip:AddLine("Click to pick a spec.", 0.64, 0.68, 0.73)
        GameTooltip:Show()
    end)
    line:SetScript("OnLeave", function() GameTooltip:Hide() end)
    for _, event in ipairs({ "TRAIT_NODE_CHANGED", "TRAIT_CONFIG_UPDATED", "TRAIT_TREE_CURRENCY_INFO_UPDATED", "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_TALENT_UPDATE" }) do pcall(layer.RegisterEvent, layer, event) end
    layer:SetScript("OnEvent", function() dirty = true end)
    layer:SetScript("OnShow", function() dirty = true end)
    local since, full = 0, 0
    layer:SetScript("OnUpdate", function(_, passed)
        since, full = since + (passed or 0), full + (passed or 0)
        if since < 0.15 then return end
        since = 0
        local config = page.GetConfigID and page:GetConfigID() or nil
        if dirty or config ~= shownConfig or full > 2 then dirty, shownConfig, full = false, config, 0 paint() end
    end)
end

function RG.RefreshTalentPage() dirty = true end
RG.OnStart(function()
    -- The page is only loaded when you first open it.
    local wait = CreateFrame("Frame")
    wait:RegisterEvent("ADDON_LOADED")
    wait:SetScript("OnEvent", function(_, _, name) if name == "Blizzard_PlayerSpells" then build() end end)
    build()
end)
