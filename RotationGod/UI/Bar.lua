-- The icons: one big one for now, smaller ones for what comes after. Drag them while the settings are open.
local _, RG = ...
local Ask = RG.Ask
local FONT = "Interface\\AddOns\\RotationGod\\Media\\Fonts\\Inter-SemiBold.ttf"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GAP, MOST = 6, 6
local bar, icons = nil, {}
local place

local function newIcon(i)
    local f = CreateFrame("Frame", nil, bar)
    f.edge = f:CreateTexture(nil, "BACKGROUND")
    f.edge:SetTexture(WHITE)
    f.edge:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    f.edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    f.back = f:CreateTexture(nil, "BORDER")
    f.back:SetTexture(WHITE)
    f.back:SetVertexColor(0.067, 0.071, 0.094, 1)
    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local edge = i == 1 and 2 or 1
    f.back:SetPoint("TOPLEFT", f, "TOPLEFT", edge, -edge)
    f.back:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -edge, edge)
    f.icon:SetPoint("TOPLEFT", f, "TOPLEFT", edge + 1, -edge - 1)
    f.icon:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -edge - 1, edge + 1)
    if i == 1 then f.edge:SetVertexColor(0.412, 0.655, 1, 1) else f.edge:SetVertexColor(0.188, 0.212, 0.255, 1) end
    f.key = f:CreateFontString(nil, "OVERLAY")
    f.key:SetPoint("TOPRIGHT", f, "TOPRIGHT", -edge - 2, -edge - 2)
    f.wait = f:CreateFontString(nil, "OVERLAY")
    f.wait:SetPoint("BOTTOM", f, "BOTTOM", 0, edge + 2)
    for _, text in ipairs({ f.key, f.wait }) do text:SetFont(FONT, 12, "OUTLINE") text:SetTextColor(0.945, 0.953, 0.969, 1) end
    return f
end

-- Combo points: five pieces of an arc that hugs the big icon, filled from the bottom. All five turn orange.
local MOON = "Interface\\AddOns\\RotationGod\\Media\\moon"
local moon, pieces
local function buildMoon()
    moon = CreateFrame("Frame", nil, bar)
    moon.back = moon:CreateTexture(nil, "BACKGROUND")
    moon.back:SetTexture(MOON .. "_back.tga")
    moon.back:SetVertexColor(0.067, 0.071, 0.094, 0.9)
    pieces = {}
    for i = 1, 5 do
        pieces[i] = moon:CreateTexture(nil, "ARTWORK")
        pieces[i]:SetTexture(MOON .. i .. ".tga")
    end
    moon.pieces = pieces
end
local function moonOn() return RG.class and RG.class.points and RG.db.points or false end
local function placeMoon()
    if not moon then buildMoon() end
    -- The pictures run from 1.95 to 0.45 left of the icon's middle and 1.5 up and down, in half icons. On the other side when the icons go left.
    local half, left = RG.db.size / 2, RG.db.grow == "LEFT"
    moon:SetSize(1.5 * half, 3 * half)
    moon:ClearAllPoints()
    if left then moon:SetPoint("RIGHT", icons[1], "CENTER", 1.95 * half, 0) else moon:SetPoint("LEFT", icons[1], "CENTER", -1.95 * half, 0) end
    for i = 1, 6 do
        local t = pieces[i] or moon.back
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", moon, "TOPLEFT", 0, 0)
        t:SetPoint("BOTTOMRIGHT", moon, "BOTTOMRIGHT", 0, 0)
        t:SetTexCoord(left and 1 or 0, left and 0 or 1, 0, 1)
    end
    moon.shown = nil
    moon:SetShown(moonOn())
end
local function drawMoon(cp)
    if moon.shown == cp then return end
    moon.shown = cp
    for i = 1, 5 do
        if i > cp then pieces[i]:SetVertexColor(0.188, 0.212, 0.255, 1)
        elseif cp >= 5 then pieces[i]:SetVertexColor(0.96, 0.52, 0.20, 1)
        else pieces[i]:SetVertexColor(0.93, 0.80, 0.33, 1) end
    end
end

-- Energy under the icons. In dungeon fights addons can't read it, so it goes straight from the game into the game's own bar and text.
local power
local function energyOn() return RG.class and RG.class.energy and RG.db.energy and UnitPower and UnitPowerMax and true or false end
local function energyHeight() return math.max(8, math.floor(RG.db.size * 0.2 + 0.5)) end
local function buildEnergy()
    power = CreateFrame("Frame", nil, bar)
    power.edge = power:CreateTexture(nil, "BACKGROUND")
    power.edge:SetTexture(WHITE)
    power.edge:SetVertexColor(0.188, 0.212, 0.255, 1)
    power.edge:SetPoint("TOPLEFT", power, "TOPLEFT", 0, 0)
    power.edge:SetPoint("BOTTOMRIGHT", power, "BOTTOMRIGHT", 0, 0)
    power.back = power:CreateTexture(nil, "BORDER")
    power.back:SetTexture(WHITE)
    power.back:SetVertexColor(0.067, 0.071, 0.094, 1)
    power.back:SetPoint("TOPLEFT", power, "TOPLEFT", 1, -1)
    power.back:SetPoint("BOTTOMRIGHT", power, "BOTTOMRIGHT", -1, 1)
    power.fill = CreateFrame("StatusBar", nil, power)
    power.fill:SetPoint("TOPLEFT", power, "TOPLEFT", 1, -1)
    power.fill:SetPoint("BOTTOMRIGHT", power, "BOTTOMRIGHT", -1, 1)
    power.fill:SetStatusBarTexture(WHITE)
    -- Mana is blue.
    local r, g, b = 0.93, 0.80, 0.33
    local mana = RG.class and RG.class.energy == 0
    if mana then r, g, b = 0.31, 0.55, 0.94 end
    power.fill:SetStatusBarColor(r, g, b, 1)
    power.text = power.fill:CreateFontString(nil, "OVERLAY")
    if mana then r, g, b = 0.55, 0.74, 1 end
    power.text:SetTextColor(r, g, b, 1)
    -- Where the big icon's ability has enough. Sticks out a little and has a dark rim, to show on the fill and beside it.
    power.rim = power.fill:CreateTexture(nil, "OVERLAY", nil, 1)
    power.rim:SetTexture(WHITE)
    power.rim:SetVertexColor(0.067, 0.071, 0.094, 1)
    power.mark = power.fill:CreateTexture(nil, "OVERLAY", nil, 2)
    power.mark:SetTexture(WHITE)
    power.mark:SetVertexColor(0.945, 0.953, 0.969, 1)
    power.rim:SetPoint("CENTER", power.mark, "CENTER", 0, 0)
    power.rim:Hide()
    power.mark:Hide()
    local smooth = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
    power:SetScript("OnUpdate", function()
        -- Never looked at here: both may be hidden.
        local kind = RG.class.energy
        power.fill:SetMinMaxValues(0, UnitPowerMax("player", kind))
        if smooth then power.fill:SetValue(UnitPower("player", kind), smooth) else power.fill:SetValue(UnitPower("player", kind)) end
        power.text:SetText(UnitPower("player", kind))
    end)
end
-- From the ability's cost and the last maximum the game told, never from the energy itself.
local function drawMark(step)
    if not power then return end
    local model = RG.Tracker.model
    local cost, most = step and step.cost or 0, model.maxEnergy
    -- What the game asks for it right now, where that follows discounts.
    local live, full = step and RG.db.livePrices and model.live and model.live[step.key], step and model.cost[step.key]
    if live and live > 0 then cost = live end
    -- With mana you wait for the cooldown, not for the bar.
    local on = cost > 0 and cost <= most and RG.class.energy ~= 0
    power.mark:SetShown(on)
    power.rim:SetShown(on)
    if not on then return end
    -- Green: cheaper than usual, by Boot Knife or Poised.
    if full and cost < full then power.mark:SetVertexColor(0.259, 0.788, 0.576, 1) else power.mark:SetVertexColor(0.945, 0.953, 0.969, 1) end
    power.mark:ClearAllPoints()
    power.mark:SetPoint("CENTER", power, "LEFT", 1 + (power:GetWidth() - 2) * cost / most, 0)
end
local function placeEnergy()
    if not power then buildEnergy() end
    local db, tall = RG.db, energyHeight()
    -- Beside the icons it starts where the arc ends.
    local inset = moonOn() and db.grow ~= "DOWN" and math.floor(db.size * 0.15 + 4) or 0
    local wide = (db.grow == "RIGHT" or db.grow == "LEFT") and bar:GetWidth() or 0
    -- The number stands beside the bar, on the far end from the big icon.
    local number = RG.class and RG.class.energy == 0 and 38 or 26
    power:SetSize(math.max(wide, db.size * 1.9) - inset - number, tall)
    power.mark:SetSize(2, tall + 4)
    power.rim:SetSize(4, tall + 6)
    power:ClearAllPoints()
    if db.grow == "LEFT" then power:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", -inset, -5)
    elseif db.grow == "DOWN" then power:SetPoint("TOP", bar, "BOTTOM", -number / 2, -5)
    else power:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", inset, -5) end
    power.text:SetFont(FONT, math.max(11, tall + 1), "OUTLINE")
    power.text:ClearAllPoints()
    if db.grow == "LEFT" then power.text:SetPoint("RIGHT", power, "LEFT", -4, 0) else power.text:SetPoint("LEFT", power, "RIGHT", 4, 0) end
    power:SetShown(energyOn())
end

-- What goes on a dying enemy, over the big icon. Addons can't read an enemy's health in dungeons, but the game can turn it into how
-- solid a picture is: solid below the mark, gone above it. The answer is passed on and never looked at.
local last, curve
local function buildLast()
    last = newIcon(1)
    last:SetParent(icons[1])
    last:SetFrameLevel(icons[1]:GetFrameLevel() + 2)
    last:SetPoint("TOPLEFT", icons[1], "TOPLEFT", 0, 0)
    last:SetPoint("BOTTOMRIGHT", icons[1], "BOTTOMRIGHT", 0, 0)
    last.edge:SetVertexColor(0.949, 0.722, 0.353, 1)
    last:Hide()
    RG.last = last
end
local function lastCurve()
    if curve == nil then
        local at, ok, made = RG.class.dyingAt, pcall(function() return C_CurveUtil.CreateCurve() end)
        curve = ok and made or false
        if curve then for _, p in ipairs({ { 0, 1 }, { at, 1 }, { at + 0.005, 0 }, { 1, 0 } }) do curve:AddPoint(p[1], p[2]) end end
    end
    return curve
end

function RG.Layout()
    if not bar then return end
    local db = RG.db
    local count, small = db.upcoming + 1, math.floor(db.size * db.small + 0.5)
    local sideways = db.grow == "RIGHT" or db.grow == "LEFT"
    local long = db.size + db.upcoming * (small + GAP)
    bar:SetSize(sideways and long or db.size, sideways and db.size or long)
    bar:SetAlpha(db.alpha)
    for i = 1, MOST + 1 do
        local f = icons[i] or newIcon(i)
        icons[i] = f
        local size, at = i == 1 and db.size or small, i == 1 and 0 or db.size + GAP + (i - 2) * (small + GAP)
        f:SetSize(size, size)
        f:ClearAllPoints()
        if db.grow == "RIGHT" then f:SetPoint("LEFT", bar, "LEFT", at, 0)
        elseif db.grow == "LEFT" then f:SetPoint("RIGHT", bar, "RIGHT", -at, 0)
        elseif db.grow == "UP" then f:SetPoint("BOTTOM", bar, "BOTTOM", 0, at)
        else f:SetPoint("TOP", bar, "TOP", 0, -at) end
        f.key:SetFont(FONT, math.max(9, math.floor(size * 0.24)), "OUTLINE")
        f.wait:SetFont(FONT, math.max(9, math.floor(size * 0.27)), "OUTLINE")
        f:SetShown(i <= count)
    end
    if not last then buildLast() end
    last.key:SetFont(FONT, math.max(9, math.floor(db.size * 0.24)), "OUTLINE")
    placeMoon()
    placeEnergy()
    if RG.PickLock then RG.PickLock() end
    -- Clicks go through the icons, except while the settings are open.
    bar:EnableMouse(RG.SettingsShown and RG.SettingsShown() or false)
    if RG.PlaceNote then RG.PlaceNote() end
end

---------------------------------------------------------------------------------- key bindings
local PAGES = { [0] = "ACTIONBUTTON", [2] = "MULTIACTIONBAR3BUTTON", [3] = "MULTIACTIONBAR4BUTTON", [4] = "MULTIACTIONBAR2BUTTON", [5] = "MULTIACTIONBAR1BUTTON",
    [6] = "ACTIONBUTTON", [7] = "ACTIONBUTTON", [8] = "ACTIONBUTTON", [9] = "ACTIONBUTTON", [12] = "MULTIACTIONBAR5BUTTON", [13] = "MULTIACTIONBAR6BUTTON", [14] = "MULTIACTIONBAR7BUTTON" }
local bound = {}
function RG.ForgetKeys() bound = {} end
local function keyFor(key)
    if bound[key] ~= nil then return bound[key] end
    local id, text = RG.Tracker.model.spell[key], ""
    for _, slot in ipairs(id and Ask("C_ActionBar.FindSpellActionButtons", id) or {}) do
        local page = PAGES[math.floor((slot - 1) / 12)]
        local pressed = page and Ask("GetBindingKey", page .. ((slot - 1) % 12 + 1))
        if pressed then
            text = pressed:gsub("SHIFT%-", "S"):gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD"):gsub("BUTTON", "M"):gsub("NUMPAD", "N")
            if #text > 4 then text = text:sub(1, 4) end
            break
        end
    end
    bound[key] = text
    return text
end

local pictures = {}
local function picture(key)
    if pictures[key] then return pictures[key] end
    local spell = RG.class.spells[key]
    local icon
    if spell.item and C_Item and C_Item.GetItemInfoInstant then icon = select(5, C_Item.GetItemInfoInstant(spell.item))
    else icon = Ask("C_Spell.GetSpellTexture", RG.Tracker.model.spell[key] or spell.ids[1]) end
    pictures[key] = icon
    return icon
end

---------------------------------------------------------------------------------- poisons
-- A small window of its own. Rogue: a row for each weapon without a poison or with one about to run out, and one for Flash Powder.
-- Hunter: the pet and the ammo.
local BOW = { [2] = true, [3] = true, [18] = true }   -- bows, guns, crossbows
local HANDS = { { slot = 0, gear = 16, name = "Main hand" }, { slot = 1, gear = 17, name = "Off hand" } }
local LOW = 180                                     -- seconds
local WEAPON, FISHING = 2, 20
local POWDER, FEW = 5140, 5
-- Stormwind, Orgrimmar, Ironforge, Thunder Bluff, Darnassus, Undercity: where you buy it.
local CAPITAL = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
local note, rows, lastLook = nil, {}, -10
local updateNote

local function placeNote()
    note:ClearAllPoints()
    -- Held by its top corner, so it stays put as rows come and go.
    local at = RG.db.noteAt
    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then note:SetPoint("TOPLEFT", UIParent, "CENTER", at[1], at[2])
    else
        -- Clear of the arc's ends.
        local gap = moonOn() and math.floor(RG.db.size * 0.22 + 4) or 10
        if energyOn() and RG.db.grow ~= "DOWN" then gap = math.max(gap, energyHeight() + 11) end
        if RG.db.grow == "DOWN" then note:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, gap) else note:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -gap) end
    end
end
function RG.PlaceNote() if note then placeNote() end end
function RG.ResetPlace() RG.db.at, RG.db.noteAt, RG.db.pickAt, RG.db.goldAt = nil, nil, nil, nil place() placeNote() if RG.PickLock then RG.PickLock() end RG.Gold() end

-- Seconds left on the poison: 0 when there is none, nil when there is no weapon or the game won't say.
local function poisonLeft(hand, now)
    local item = Ask("GetInventoryItemID", "player", hand.gear)
    if not item or not C_Item or not C_Item.GetItemInfoInstant then return end
    local _, _, _, _, _, kind, sub = C_Item.GetItemInfoInstant(item)
    if kind ~= WEAPON or sub == FISHING then return end
    if hand.item ~= item then hand.item, hand.ends = item, nil end
    local list = Ask("C_Item.GetWeaponEnchantInfo", hand.slot)
    if type(list) ~= "table" then return hand.ends and math.max(0, hand.ends - now) end
    local left = 0
    for _, one in pairs(list) do
        local has, ms = RG.Plain(one.hasEnchant), RG.Plain(one.timeLeft)
        -- Hidden: go by the last time it could be read.
        if has == nil or has and not ms then return hand.ends and math.max(0, hand.ends - now) end
        if has then left = math.max(left, ms / 1000) end
    end
    hand.ends = now + left
    return left
end

local preview = -1
function RG.FlashNow(on) preview = on and GetTime() + 4 or -1 updateNote(GetTime(), true) end
local function itemIcon(id) return id and C_Item and C_Item.GetItemInfoInstant and select(5, C_Item.GetItemInfoInstant(id)) or nil end
-- A calm pulse, a little under one a second.
local function pulse()
    for _, f in ipairs(rows) do
        if f.flash then
            local much, c = 0.5 - 0.5 * math.cos(GetTime() * 5.4), f.color
            f.back:SetVertexColor(0.067 + (c[1] - 0.067) * 0.6 * much, 0.071 + (c[2] - 0.071) * 0.6 * much, 0.094 + (c[3] - 0.094) * 0.6 * much, 0.95)
        end
    end
end

local function newRow(i)
    local f = CreateFrame("Frame", nil, note)
    f:SetSize(174, 26)
    f:SetPoint("TOPLEFT", note, "TOPLEFT", 0, -(i - 1) * 30)
    f.edge = f:CreateTexture(nil, "BACKGROUND")
    f.back = f:CreateTexture(nil, "BORDER")
    f.mark = f:CreateTexture(nil, "ARTWORK")
    for _, t in ipairs({ f.edge, f.back, f.mark }) do t:SetTexture(WHITE) end
    f.edge:SetVertexColor(0.188, 0.212, 0.255, 1)
    f.back:SetVertexColor(0.067, 0.071, 0.094, 0.95)
    f.edge:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    f.edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    f.back:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    f.back:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    f.mark:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    f.mark:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", 4, 1)
    f.hand, f.say = f:CreateFontString(nil, "OVERLAY"), f:CreateFontString(nil, "OVERLAY")
    f.pic = f:CreateTexture(nil, "ARTWORK")
    f.pic:SetSize(18, 18)
    f.pic:SetPoint("LEFT", f, "LEFT", 8, 0)
    f.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.say:SetPoint("RIGHT", f, "RIGHT", -10, 0)
    for _, text in ipairs({ f.hand, f.say }) do text:SetFont(FONT, 12, "") text:SetTextColor(0.945, 0.953, 0.969, 1) end
    return f
end

-- Paladin: every rank, the greater ones too, whoever they come from.
local BLESSINGS = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 19742, 19850, 19852, 19853, 19854, 25290, 20217, 1213408, 25782, 25916, 25894, 25918, 25898 }
local AURAS = { 465, 10290, 643, 10291, 1032, 10292, 10293, 7294, 10298, 10299, 10300, 10301, 19746, 19876, 19895, 19896, 19888, 19897, 19898, 19891, 19899, 19900 }
local FURY = { 25780 }

function updateNote(now, force)
    if not force and now - lastLook < 0.5 then return end
    lastLook = now
    local moving = RG.SettingsShown and RG.SettingsShown() or false
    local used = 0
    local function put(name, text, r, g, b, icon, flash)
        used = used + 1
        rows[used] = rows[used] or newRow(used)
        local f = rows[used]
        f.pic:SetShown(icon ~= nil)
        if icon then f.pic:SetTexture(icon) end
        f.hand:ClearAllPoints()
        f.hand:SetPoint("LEFT", f, "LEFT", icon and 32 or 12, 0)
        f.flash, f.color = flash or false, { r, g, b }
        if not flash then f.back:SetVertexColor(0.067, 0.071, 0.094, 0.95) end
        f.hand:SetText(name)
        rows[used].say:SetText(text)
        rows[used].say:SetTextColor(flash and 1 or r, flash and 1 or g, flash and 1 or b, 1)
        rows[used].mark:SetVertexColor(r, g, b, 1)
    end
    local red, amber = { 0.937, 0.447, 0.447 }, { 0.949, 0.722, 0.353 }
    local on = RG.class.reminders and RG.db.poisons and RG.db.shown and (moving or not Ask("UnitIsDeadOrGhost", "player"))
    local look = on and (moving or not Ask("IsResting"))
    local city = on and RG.class.reminders == "rogue" and CAPITAL[Ask("C_Map.GetBestMapForUnit", "player") or 0] or false
    if look and RG.class.reminders == "hunter" then
        local paw = Ask("C_Spell.GetSpellTexture", 883)  -- Call Pet
        local lone = (RG.Tracker.model.talent.loneWolf or 0) > 0
        local riding = Ask("IsMounted") or Ask("UnitOnTaxi", "player")
        if Ask("UnitExists", "pet") then
            local mood = Ask("C_PetInfo.GetPetHappiness")
            if Ask("UnitIsDeadOrGhost", "pet") then if not lone then put("Pet", "Dead", red[1], red[2], red[3], paw) end
            elseif lone then put("Lone Wolf", "Pet is out", amber[1], amber[2], amber[3], paw)
            elseif mood == 1 then put("Pet", "Unhappy, feed it", red[1], red[2], red[3], paw)
            elseif mood == 2 then put("Pet", "Not happy yet", amber[1], amber[2], amber[3], paw) end
        elseif not lone and not riding and (Ask("C_SpellBook.IsSpellKnown", 883) or Ask("IsPlayerSpell", 883)) then put("Pet", "Not out", amber[1], amber[2], amber[3], paw) end
        -- Ammo sits in slot 0. Without any, the count can't be trusted, the empty slot can.
        local weapon, kind, sub = Ask("GetInventoryItemID", "player", 18), nil, nil
        if weapon and C_Item and C_Item.GetItemInfoInstant then kind, sub = select(6, C_Item.GetItemInfoInstant(weapon)) end
        if kind == WEAPON and BOW[sub] and Ask("UnitUsesAmmo", "player") ~= false and Ask("C_PaperDollInfo.AmmoNeeded") ~= false then
            local left = Ask("GetInventoryItemCount", "player", 0)
            local arrows, c = Ask("GetInventoryItemID", "player", 0), left and left < 50 and red or amber
            if not arrows then put("Ammo", "None", red[1], red[2], red[3], itemIcon(weapon))
            elseif left and left < 200 then put("Ammo", left .. " left", c[1], c[2], c[3], itemIcon(arrows)) end
        end
        if used == 0 and moving then put("Reminders", "All good", 0.259, 0.788, 0.576) end
    elseif look and RG.class.reminders == "mage" then
        -- Every kind you know how to conjure, best first.
        local best, any
        for _, gem in ipairs({ { 10054, 8008 }, { 10053, 8007 }, { 3552, 5513 }, { 759, 5514 } }) do
            if Ask("C_SpellBook.IsSpellKnown", gem[1]) or Ask("IsPlayerSpell", gem[1]) then best = best or gem[2] end
            local have = Ask("C_Item.GetItemCount", gem[2])
            if have == nil or have > 0 then any = true end
        end
        if best and not any then put("Mana gem", "None", amber[1], amber[2], amber[3], itemIcon(best)) end
        if used == 0 and moving then put("Reminders", "All good", 0.259, 0.788, 0.576) end
    elseif look and RG.class.reminders == "shaman" then
        -- Rockbiter comes first, at level 1.
        local left = (Ask("C_SpellBook.IsSpellKnown", 8017) or Ask("IsPlayerSpell", 8017) or (Ask("UnitLevel", "player") or 0) >= 10) and poisonLeft(HANDS[1], now)
        if left and left <= 0 then put("Weapon", "No buff", red[1], red[2], red[3], itemIcon(HANDS[1].item))
        elseif left and left < LOW then put("Weapon", left < 60 and "Under 1 min" or ("%d min left"):format(math.ceil(left / 60)), amber[1], amber[2], amber[3], itemIcon(HANDS[1].item)) end
        if used == 0 and moving then put("Reminders", "All good", 0.259, 0.788, 0.576) end
    elseif look and RG.class.reminders == "paladin" then
        -- Out of fights only: in them the game hides your effects.
        local has, m = RG.Tracker.Has, RG.Tracker.model
        if not m.combat and not (Ask("IsMounted") or Ask("UnitOnTaxi", "player")) then
            local function knows(id) return Ask("C_SpellBook.IsSpellKnown", id) or Ask("IsPlayerSpell", id) end
            if knows(19740) and has(BLESSINGS) == false then put("Blessing", "None", amber[1], amber[2], amber[3], Ask("C_Spell.GetSpellTexture", 19740)) end
            if knows(465) and has(AURAS) == false then put("Aura", "None", amber[1], amber[2], amber[3], Ask("C_Spell.GetSpellTexture", 465)) end
            if m.known.righteousFury and m.group then
                local on = has(FURY)
                if on == false and m.style == "prot" then put("Righteous Fury", "Off", red[1], red[2], red[3], Ask("C_Spell.GetSpellTexture", 25780))
                elseif on and m.style == "ret" then put("Righteous Fury", "Still on", amber[1], amber[2], amber[3], Ask("C_Spell.GetSpellTexture", 25780)) end
            end
        end
        if used == 0 and moving then put("Reminders", "All good", 0.259, 0.788, 0.576) end
    elseif (look or city) and (Ask("UnitLevel", "player") or 0) >= 20 then
        -- Poisons wait until you leave. Flash Powder is the other way round: it matters most where you can buy it.
        for _, hand in ipairs(look and HANDS or {}) do
            local left = poisonLeft(hand, now)
            if left and left <= 0 then put(hand.name, "No poison", 0.937, 0.447, 0.447, itemIcon(hand.item))
            elseif left and left < LOW then put(hand.name, left < 60 and "Under 1 min" or ("%d min left"):format(math.ceil(left / 60)), 0.949, 0.722, 0.353, itemIcon(hand.item)) end
        end
        -- Vanish takes one.
        local powder = RG.Tracker.model.known.vanish and Ask("C_Item.GetItemCount", POWDER)
        local flash = RG.db.flash and (city or moving and now < preview)
        if powder == 0 then put("Flash Powder", "None", 0.937, 0.447, 0.447, itemIcon(POWDER), flash)
        elseif powder and powder < FEW then put("Flash Powder", powder .. " left", 0.949, 0.722, 0.353, itemIcon(POWDER), flash)
        -- Just switched on: show what it looks like.
        elseif powder and moving and now < preview then put("Flash Powder", "Preview", 0.937, 0.447, 0.447, itemIcon(POWDER), true) end
        -- Something to drag while the settings are open.
        if used == 0 and moving then put("Reminders", "All good", 0.259, 0.788, 0.576) end
    end
    for i, f in ipairs(rows) do f:SetShown(i <= used) end
    note:SetSize(174, math.max(1, used) * 30 - 4)
    -- Clicks go through it in a fight. Otherwise it can be dragged.
    note:EnableMouse(moving or not RG.Tracker.model.combat)
    note:SetShown(used > 0)
end

---------------------------------------------------------------------------------- showing it
local function wanted()
    if not RG.class or not RG.db.shown then return false end
    if RG.SettingsShown and RG.SettingsShown() then return true end
    if Ask("UnitIsDeadOrGhost", "player") then return false end
    if RG.db.when == "always" then return true end
    local enemy = Ask("UnitExists", "target") and Ask("UnitCanAttack", "player", "target") and not Ask("UnitIsDeadOrGhost", "target")
    if RG.db.when == "combat" then return RG.Tracker.model.combat and enemy end
    return enemy or false
end

local function draw(plan)
    for i = 1, RG.db.upcoming + 1 do
        local f, step = icons[i], plan[i]
        f:SetShown(step ~= nil)
        if step then
            f.icon:SetTexture(picture(step.key))
            f.key:SetText(RG.db.keys and keyFor(step.key) or "")
            -- The big icon says how long until it can go, but not for the last moment of a global cooldown.
            -- An ability's own cooldown counts down to the end, on every icon.
            local short = step.ready > 0.05 or i == 1 and step.wait > (RG.class.gcd or 1) + 0.05
            f.wait:SetText(not short and "" or i == 1 and ("%.1f"):format(math.max(step.wait, step.ready)) or ("%d"):format(math.ceil(step.ready)))
            local far = i == 1 and Ask("C_Spell.IsSpellInRange", RG.Tracker.model.spell[step.key] or 0, "target") == false
            if far then f.icon:SetVertexColor(1, 0.45, 0.45, 1)
            elseif step.poor then f.icon:SetVertexColor(0.45, 0.5, 1, 1)
            elseif short then f.icon:SetVertexColor(0.55, 0.55, 0.6, 1)
            else f.icon:SetVertexColor(1, 1, 1, i == 1 and 1 or 0.9) end
        end
    end
end

local function drawLast(state, first)
    if not last then return end
    local key = first and first.key ~= "shank" and RG.class.Dying and RG.class.Dying(state)
    if not key or first.key == key or not UnitHealthPercent or not lastCurve() then last:Hide() return end
    local ok, solid = pcall(UnitHealthPercent, "target", true, curve)
    ok = ok and pcall(last.SetAlpha, last, solid)
    RG.Tracker.drawsDying = ok
    if not ok then last:Hide() return end
    last.icon:SetTexture(picture(key))
    last.key:SetText(RG.db.keys and keyFor(key) or "")
    local far = Ask("C_Spell.IsSpellInRange", state.spell[key] or 0, "target") == false
    if far then last.icon:SetVertexColor(1, 0.45, 0.45, 1) else last.icon:SetVertexColor(1, 1, 1, 1) end
    last:Show()
end

local lastRun = -1
function RG.Update(now)
    if not bar or not RG.class then return end
    local t = GetTime()
    if not now and t - lastRun < 0.1 then return end
    lastRun = t
    updateNote(t, now)
    local state = RG.Tracker.Read()
    if not wanted() then bar:Hide() RG.plan = nil return end
    RG.plan = RG.Engine.Plan(RG.class, state, RG.db.upcoming + 1)
    -- Out of mana: what you'd use if you had any, in blue as on the action bars.
    if #RG.plan == 0 and RG.class.energy == 0 then
        local had = state.energy
        state.energy = state.maxEnergy
        RG.plan = RG.Engine.Plan(RG.class, state, 1)
        state.energy = had
        for _, step in ipairs(RG.plan) do step.poor = true end
    end
    draw(RG.plan)
    drawLast(state, RG.plan[1])
    drawMark(RG.plan[1])
    drawMoon(state.cp or 0)
    bar:Show()
end

function place()
    bar:ClearAllPoints()
    local at = RG.db.at
    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then bar:SetPoint("CENTER", UIParent, "CENTER", at[1], at[2])
    else bar:SetPoint("CENTER", UIParent, "CENTER", 0, -190) end
end

RG.OnStart(function()
    bar = CreateFrame("Frame", "RotationGodBar", UIParent)
    RG.bar, RG.icons = bar, icons
    bar:SetFrameStrata("MEDIUM")
    bar:SetMovable(true)
    bar:SetClampedToScreen(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function(self) self:StartMoving() end)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local mx, my = UIParent:GetCenter()
        RG.db.at = { x - mx, y - my }
        place()
        if RG.PickLock then RG.PickLock() end
    end)
    place()
    note = CreateFrame("Frame", "RotationGodPoisons", UIParent)
    note:SetSize(174, 26)
    note:SetFrameStrata("MEDIUM")
    note:SetMovable(true)
    note:SetClampedToScreen(true)
    note:RegisterForDrag("LeftButton")
    note:SetScript("OnDragStart", function(self) self:StartMoving() end)
    note:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local mx, my = UIParent:GetCenter()
        RG.db.noteAt = { self:GetLeft() - mx, self:GetTop() - my }
        placeNote()
    end)
    placeNote()
    note:SetScript("OnUpdate", pulse)
    note:Hide()
    RG.Layout()
    bar:Hide()
    local clock = CreateFrame("Frame")
    clock:SetScript("OnUpdate", function() RG.Update() end)
    local keys = CreateFrame("Frame")
    for _, event in ipairs({ "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "SPELLS_CHANGED" }) do keys:RegisterEvent(event) end
    keys:SetScript("OnEvent", RG.ForgetKeys)
end)
