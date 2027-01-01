-- Rogue: one button for locked boxes in your bags. A click picks the lock, the next click opens the box.
-- With "Open boxes too" off it never opens anything: a click picks the next locked box, for other people's boxes.
-- The game does both, and only when you press the button. It's hidden in fights and while a shop, bank, mail or trade is open.
local _, RG = ...
local Ask, Plain = RG.Ask, RG.Plain
local FONT = "Interface\\AddOns\\RotationGod\\Media\\Fonts\\Inter-SemiBold.ttf"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local PICK, TOOLS = 1804, 5060                      -- Pick Lock, and the Thieves' Tools it needs
local LAST_BAG = 5
-- Weapons, armor, trade goods and the like never have a lock.
local NEVER = { [0] = true, [2] = true, [4] = true, [5] = true, [6] = true, [7] = true, [9] = true, [11] = true }
-- Using an item there would sell, store or send it. Trade, shops, banks, mail and auctions, by the game's numbers.
local BUSY = { 1, 5, 8, 10, 12, 17, 21, 26, 40, 68 }
local WINDOWS = { "MerchantFrame", "BankFrame", "GuildBankFrame", "TradeFrame", "MailFrame", "AuctionHouseFrame", "AuctionFrame" }
local TEXT, BLUE, GREEN, AMBER, MUTED = { 0.945, 0.953, 0.969 }, { 0.412, 0.655, 1 }, { 0.259, 0.788, 0.576 }, { 0.949, 0.722, 0.353 }, { 0.643, 0.675, 0.729 }
local button, box, count, due, picking, dragged, tries

local function locked() return Ask("InCombatLockdown") or false end
local function busy()
    for _, kind in ipairs(BUSY) do if Ask("C_PlayerInteractionManager.IsInteractingWithNpcOfType", kind) then return true end end
    for _, name in ipairs(WINDOWS) do local w = _G[name] if type(w) == "table" and w.IsShown and w:IsShown() then return true end end
    return false
end
local function knows() return Ask("C_SpellBook.IsSpellKnown", PICK) or Ask("IsPlayerSpell", PICK) or false end

-- What the tooltip says: "locked", "hard" when your skill is too low, or nothing.
local function lock(bag, slot)
    local data = Ask("C_TooltipInfo.GetBagItem", bag, slot)
    local shut, hard = false, false
    for _, line in ipairs(data and Plain(data.lines) or {}) do
        local text, c = Plain(line.leftText), Plain(line.leftColor)
        if text then
            if text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == (LOCKED or "Locked") then shut = true
            -- "Requires Lockpicking (225)" is red until you have it.
            elseif shut and text:find("%(%d+%)") and c and Plain(c.r) and Plain(c.g) and c.r > 0.8 and c.g < 0.4 then hard = true end
        end
    end
    return shut and (hard and "hard" or "locked") or nil
end

-- Boxes you can open now come first, so the next click opens what you just picked.
local function scan()
    local open, shut, n, missing = nil, nil, 0, false
    for bag = 0, LAST_BAG do
        for slot = 1, Ask("C_Container.GetContainerNumSlots", bag) or 0 do
            local id = Ask("C_Container.GetContainerItemID", bag, slot)
            local kind = id and C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(id))
            if id and not NEVER[kind or -1] then
                if Ask("C_Item.IsItemDataCachedByID", id) == false then missing = true end
                local state = lock(bag, slot)
                -- A box without its lock looks like any other item, so the kinds seen with one are remembered.
                if state then RG.db.boxes[id] = true end
                local one = { bag = bag, slot = slot, id = id, open = state == nil }
                if state == "locked" then n = n + 1 shut = shut or one
                elseif not state and RG.db.unbox and RG.db.boxes[id] then n = n + 1 open = open or one end
            end
        end
    end
    return open or shut, n, missing
end

local function place()
    button:ClearAllPoints()
    local at = RG.db.pickAt
    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then button:SetPoint("TOPLEFT", UIParent, "CENTER", at[1], at[2]) return end
    -- Next to the icons, on the side the reminders don't use. Never fastened to them: the game would lock them in fights too.
    local bar, k = RG.bar, RG.bar:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local mx, my = UIParent:GetCenter()
    local x, top, grow = bar:GetLeft() * k - mx, bar:GetTop() * k - my, RG.db.grow
    local y = grow == "UP" and top - bar:GetHeight() * k - 114 or grow == "DOWN" and top + 152 or top + 52
    button:SetPoint("TOPLEFT", UIParent, "CENTER", x, y)
end

local function aim(kind)
    button:SetAttribute("type", kind)
    button:SetAttribute("spell", kind == "spell" and PICK or nil)
    button:SetAttribute("target-bag", kind == "spell" and box.bag or nil)
    button:SetAttribute("target-slot", kind == "spell" and box.slot or nil)
    button:SetAttribute("item", kind == "item" and box.bag .. " " .. box.slot or nil)
end

local function refresh()
    if not button or locked() then return end
    if picking and GetTime() > picking then picking = nil end
    local moving = RG.SettingsShown and RG.SettingsShown() or false
    local on, missing = RG.db.locks and knows(), false
    box, count = nil, 0
    if on and not busy() then box, count, missing = scan() end
    -- Right after logging in the game may not have the items' texts yet.
    tries = missing and (tries or 0) + 1 or 0
    if missing and tries < 6 then due = GetTime() + 1 end
    if not on or not box and not moving then aim(nil) button:Hide() return end
    local title, say, color, act = "Pick Lock", "Nothing locked", MUTED, nil
    if box then
        say = count > 1 and count .. " boxes" or "1 box"
        if picking then title, color = "Picking...", BLUE
        elseif box.open then title, color, act = "Open", GREEN, "item"
        elseif Ask("C_Item.GetItemCount", TOOLS) == 0 then say, color = "No Thieves' Tools", AMBER
        else color, act = BLUE, "spell" end
    end
    aim(not dragged and act or nil)
    button.title:SetText(title)
    button.say:SetText(say)
    local c = color == AMBER and AMBER or MUTED
    button.say:SetTextColor(c[1], c[2], c[3], 1)
    button.mark:SetVertexColor(color[1], color[2], color[3], 1)
    local icon = box and select(5, C_Item.GetItemInfoInstant(box.id)) or Ask("C_Spell.GetSpellTexture", PICK)
    if icon then button.pic:SetTexture(icon) end
    place()
    button:Show()
end

local function paint(hot)
    local c = hot and { 0.141, 0.157, 0.196 } or { 0.067, 0.071, 0.094 }
    button.back:SetVertexColor(c[1], c[2], c[3], 0.95)
    local e = hot and { 0.443, 0.478, 0.537 } or { 0.188, 0.212, 0.255 }
    button.edge:SetVertexColor(e[1], e[2], e[3], 1)
end

local function build()
    local b = CreateFrame("Button", "RotationGodPickLock", UIParent, "SecureActionButtonTemplate")
    button = b
    b:SetSize(194, 34)
    b:SetFrameStrata("MEDIUM")
    b:RegisterForClicks("LeftButtonUp")
    -- On release, whatever "cast on key down" says.
    b:SetAttribute("useOnKeyDown", false)
    b.edge, b.back, b.mark, b.pic = b:CreateTexture(nil, "BACKGROUND"), b:CreateTexture(nil, "BORDER"), b:CreateTexture(nil, "ARTWORK"), b:CreateTexture(nil, "ARTWORK")
    for _, t in ipairs({ b.edge, b.back, b.mark }) do t:SetTexture(WHITE) end
    b.edge:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    b.edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
    b.back:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.back:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
    b.mark:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
    b.mark:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", 4, 1)
    b.pic:SetSize(24, 24)
    b.pic:SetPoint("LEFT", b, "LEFT", 9, 0)
    b.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.title, b.say = b:CreateFontString(nil, "OVERLAY"), b:CreateFontString(nil, "OVERLAY")
    b.title:SetFont(FONT, 12, "")
    b.title:SetTextColor(TEXT[1], TEXT[2], TEXT[3], 1)
    b.title:SetPoint("LEFT", b, "LEFT", 40, 0)
    b.say:SetFont(FONT, 11, "")
    b.say:SetPoint("RIGHT", b, "RIGHT", -10, 0)
    b:SetMovable(true)
    b:SetClampedToScreen(true)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function(self)
        if locked() then return end
        dragged = true
        self:StartMoving()
    end)
    b:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if locked() then return end
        local mx, my = UIParent:GetCenter()
        RG.db.pickAt = { self:GetLeft() - mx, self:GetTop() - my }
        -- Letting go of it isn't a click.
        due = GetTime() + 0.2
    end)
    b:SetScript("OnEnter", function(self)
        paint(true)
        if not box or locked() then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetBagItem(box.bag, box.slot)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() paint(false) GameTooltip:Hide() end)
    -- Looks again right before the click counts: the box may have moved, or a shop may have opened.
    b:SetScript("PreClick", refresh)
    paint(false)
    b:Hide()
end

function RG.PickLock() refresh() end

RG.OnStart(function()
    if RG.className ~= "ROGUE" then return end
    if type(RG.db.boxes) ~= "table" then RG.db.boxes = {} end
    local f = CreateFrame("Frame")
    for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "SKILL_LINES_CHANGED", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" }) do f:RegisterEvent(event) end
    for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED" }) do f:RegisterUnitEvent(event, "player") end
    f:SetScript("OnEvent", function(_, event, _, _, spell)
        if event:find("^UNIT") then
            if Plain(spell) ~= PICK then return end
            picking = event == "UNIT_SPELLCAST_START" and GetTime() + 8 or nil
            if picking then refresh() else due = GetTime() + 0.3 end
        elseif event == "PLAYER_REGEN_DISABLED" then
            -- The last moment before the game locks its buttons.
            if button and not locked() then aim(nil) button:Hide() end
        elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then refresh() due = GetTime() + 0.1
        else due = GetTime() + 0.1 end
    end)
    f:SetScript("OnUpdate", function()
        if not due or GetTime() < due or locked() then return end
        due, dragged = nil, nil
        if not button then build() end
        refresh()
    end)
    due = GetTime() + 0.5
end)
