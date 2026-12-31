-- A small stand-in for the WoW client, for RotationGod. The widgets are from Guided's tests. A simulation, not the game.
Sim = { now = 100, frames = {}, prints = {}, cursor = { 0, 0 } }
SlashCmdList = {} tinsert = table.insert unpack = unpack or table.unpack
---------------------------------------------------------------------------------- widgets
local R = {} ; R.__index = R
local serial = 0
local function region(kind, parent)
    serial = serial + 1
    return setmetatable({ _kind = kind, _parent = parent, _points = {}, _shown = true, _id = serial, _scale = 1, _level = parent and parent._level and parent._level + 1 or 0, _children = {}, _color = { 1, 1, 1, 1 }, _scripts = {} }, R)
end
function R:SetPoint(p, a, b, c, d)
    assert(({ TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 1, CENTER = 1, RIGHT = 1, BOTTOMLEFT = 1, BOTTOM = 1, BOTTOMRIGHT = 1 })[p], "bad point")
    local rel, rp, x, y
    if type(a) == "table" then rel, rp, x, y = a, b or p, c or 0, d or 0 else rel, rp, x, y = self._parent, p, a or 0, b or 0 end
    assert(rel ~= self, "anchored to itself")
    assert(type(x) == "number" and type(y) == "number")
    self._points[p] = { rel, rp, x, y }
end
function R:ClearAllPoints() self._points = {} end
function R:SetSize(w, h) assert(w and h) self._w, self._h = w, h end
function R:SetWidth(w) assert(w) self._w = w end
function R:SetHeight(h) assert(h) self._h = h end
function R:Show() local was = self._shown self._shown = true if not was and self._scripts.OnShow then self._scripts.OnShow(self) end end
function R:Hide() local was = self._shown self._shown = false if was and self._scripts.OnHide then self._scripts.OnHide(self) end end
function R:GetText() return self._text or "" end
function R:SetShown(v) if v then self:Show() else self:Hide() end end
function R:IsShown() return self._shown end
function R:SetParent(p) self._parent = p end
function R:GetParent() return self._parent end
function R:SetAllPoints() end
function R:SetFrameLevel(n) self._level = n end
function R:GetFrameLevel() return self._level end
function R:SetFrameStrata(s) self._strata = s end
function R:GetScale() return self._scale end
function R:SetScale(s) assert(s > 0) self._scale = s end
local MOUSE = { OnEnter = "_motion", OnLeave = "_motion", OnMouseDown = "_clicks", OnMouseUp = "_clicks", OnClick = "_clicks" }
-- As in the game: a mouse script turns the frame's mouse on, both parts of it.
function R:SetScript(name, fn) self._scripts[name] = fn if fn and MOUSE[name] then self._clicks, self._motion = true, true end end
function R:RegisterEvent(e) self._events = self._events or {} self._events[e] = true end
function R:EnableMouse(v) self._mouse, self._clicks, self._motion = v, v, v end
function R:SetMouseClickEnabled(v) self._clicks = v end
function R:SetMouseMotionEnabled(v) self._motion = v end
for _, name in ipairs({ "SetClampedToScreen", "SetMovable", "SetResizable", "SetResizeBounds", "EnableMouseWheel", "RegisterForDrag", "StartMoving", "StartSizing", "StopMovingOrSizing",
    "SetShadowColor", "AddLine", "SetShadowOffset", "SetMultiLine", "SetAutoFocus", "SetFocus", "ClearFocus", "SetMaxLetters", "HighlightText", "SetOwner" }) do R[name] = function() end end
local ORDER = { BACKGROUND = 1, BORDER = 2, ARTWORK = 3, OVERLAY = 4 }
function R:CreateTexture(_, layer, _, sub) local t = region("tex", self) t._layer = ORDER[layer or "ARTWORK"] * 100 + (sub or 0) self._children[#self._children + 1] = t return t end
function R:CreateFontString(_, layer) local t = region("text", self) t._layer = ORDER[layer or "ARTWORK"] * 100 + 50 self._children[#self._children + 1] = t return t end
function R:SetTexture(f) if type(f)=="number" then f=[[Interface\AddOns\RotationGod\Media\circle.tga]] end assert(f:find("WHITE8X8") or MediaExists(f), "no texture " .. tostring(f)) self._file = f end
function R:SetDrawLayer(layer, sub) self._layer = ORDER[layer] * 100 + (sub or 0) end
function R:SetTexCoord(a, b, c, d) self._uv = { a, b, c, d } end
function R:SetColorTexture(r, g, b, a) self._file = "Interface\\Buttons\\WHITE8X8" self._color = { r, g, b, a or 1 } end
function R:SetVertexColor(r, g, b, a) self._color = { r, g, b, a or 1 } end
function R:SetRotation(a) self._rot = a end
function R:SetFont(f, s) assert(s > 0) if f:find("RotationGod") then assert(MediaExists(f), "no font " .. f) end self._font, self._size = f, s return true end
function R:SetTextColor(r, g, b, a) self._color = { r, g, b, a or 1 } end
function R:SetSpacing(n) self._spacing = n end
function R:SetWordWrap(v) self._nowrap = not v end
function R:SetJustifyH(v) self._jh = v end
function R:SetJustifyV() end
-- A bar takes hidden values and draws them. Nobody can read them back.
local function drawBar(s)
    if not s._fillTex then return end
    s._fillTex:ClearAllPoints() s._fillTex:SetPoint("TOPLEFT", s, "TOPLEFT", 0, 0) s._fillTex:SetPoint("BOTTOMLEFT", s, "BOTTOMLEFT", 0, 0)
    if s._value and s._most and not issecretvalue(s._value) and not issecretvalue(s._most) then s._fillTex:SetWidth(math.max(0.01, s:GetWidth() * s._value / s._most)) else s._fillTex:SetWidth(0.01) end
end
function R:SetStatusBarTexture(f) self._fillTex = self:CreateTexture(nil, "ARTWORK") self._fillTex:SetTexture(f) end
function R:SetStatusBarColor(...) self._fillTex:SetVertexColor(...) end
function R:SetMinMaxValues(low, most) assert(low ~= nil and most ~= nil) self._most = most drawBar(self) end
function R:SetValue(v) assert(v ~= nil) self._value = v drawBar(self) end
function R:SetText(t) self._given = t if issecretvalue and issecretvalue(t) then self._text = "" return end assert(t == nil or type(t) == "string" or type(t) == "number") self._text = tostring(t or "") end
function R:GetStringWidth() return (Measure(self._text or "", self._font, self._size, 0, self._spacing or 0)) end
function R:GetStringHeight() local _, h = Measure(self._text or "", self._font, self._size, not self._nowrap and self._w or 0, self._spacing or 0) return h end
function R:SetScrollChild(c) self._child = c c._scrollParent = self end
function R:GetVerticalScroll() return self._scroll or 0 end
function R:SetVerticalScroll(v) self._scroll = v end
function R:Click() assert(self._shown) self._scripts.OnClick(self) end

function R:SetIgnoreParentScale(v) self._alone = v end
function GetPhysicalScreenSize() return Sim.wide or 2560, Sim.tall or 1600 end
local function eff(r) local s = 1 while r do s = s * r._scale if r._alone then break end r = r._parent end return s end
function R:GetEffectiveScale() return eff(self) end
function GetCursorPosition() return Sim.cursor[1], Sim.cursor[2] end
local FX = { TOPLEFT = 0, LEFT = 0, BOTTOMLEFT = 0, TOP = .5, CENTER = .5, BOTTOM = .5, TOPRIGHT = 1, RIGHT = 1, BOTTOMRIGHT = 1 }
local FY = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = .5, CENTER = .5, RIGHT = .5, BOTTOMLEFT = 0, BOTTOM = 0, BOTTOMRIGHT = 0 }
function Rect(r, depth)
    depth = depth or 0 assert(depth < 40, "anchor loop")
    if r == UIParent then return 0, 0, 1280, 800 end
    if r._scrollParent then
        local s = r._scrollParent local l, b, rr, t = Rect(s, depth + 1) local k = eff(r)
        return l, t + s:GetVerticalScroll() * k - (r._h or 0) * k, l + (r._w or 0) * k, t + s:GetVerticalScroll() * k
    end
    local k = eff(r)
    local w, h = r._w, r._h
    if r._kind == "text" then w = w or r:GetStringWidth() h = h or r:GetStringHeight() end
    local xs, ys = {}, {}
    for p, a in pairs(r._points) do
        local l, b, rr, t = Rect(a[1] or UIParent, depth + 1)
        local ax, ay = l + (rr - l) * FX[a[2]] + a[3] * k, b + (t - b) * FY[a[2]] + a[4] * k
        -- LEFT/RIGHT only fix x when TOP/BOTTOM fix y, and the reverse, as in the client.
        xs[FX[p]] = xs[FX[p]] and (FX[p] == .5 and xs[FX[p]] or ax) or ax
        ys[FY[p]] = ys[FY[p]] and (FY[p] == .5 and ys[FY[p]] or ay) or ay
    end
    local function solve(s, size)
        if s[0] and s[1] then return s[0], s[1] end
        size = (size or 0) * k
        if s[0] then return s[0], s[0] + size elseif s[1] then return s[1] - size, s[1] elseif s[.5] then return s[.5] - size / 2, s[.5] + size / 2 end
    end
    local l, rr = solve(xs, w) local b, t = solve(ys, h)
    if not l or not b then return end
    return l, b, rr, t
end
function R:GetWidth() if self._w and self._kind ~= "tex" then return self._w end local l, _, r = Rect(self) return l and (r - l) / eff(self) or 0 end
function R:GetHeight() if self._h then return self._h end local _, b, _, t = Rect(self) return b and (t - b) / eff(self) or 0 end
function R:GetLeft() local l = Rect(self) return l / eff(self) end
function R:GetTop() local _, _, _, t = Rect(self) return t / eff(self) end

UIParent = region("frame") UIParent._w, UIParent._h = 1280, 800
UISpecialFrames = {}
function CreateFrame(kind, name, parent, template)
    local f = region("frame", parent or UIParent) f._type, f._template = kind, template f[0] = newproxy() -- as in the client: a frame keeps its own handle at 0
    if template then local p = f while p and p ~= UIParent do p._protected = true p = p._parent end end
    Sim.frames[#Sim.frames + 1] = f
    if name then _G[name] = f end
    return f
end
function R:GetScript(name) return self._scripts[name] end
function R:HookScript(name, fn) local old = self._scripts[name] self._scripts[name] = function(...) if old then old(...) end fn(...) end end
function R:RegisterForClicks() end
function R:SetPassThroughButtons(...) assert(not Sim.fight, "changed click-through in a fight") self.passed = { ... } end
function R:SetAttribute(k, v) assert(self._template == "SecureActionButtonTemplate") assert(not Sim.fight, "changed a protected button in a fight") self._attr = self._attr or {} self._attr[k] = v end
-- Protected buttons, and any window holding one, can't be shown, hidden, moved or resized in a fight.
for _, name in ipairs({ "Show", "Hide", "SetPoint", "ClearAllPoints", "SetSize", "SetWidth", "SetHeight", "SetScale", "StartMoving", "SetParent" }) do
    local plain = R[name]
    R[name] = function(self, ...) assert(not (Sim.fight and self._protected), "protected " .. name .. " in a fight") return plain(self, ...) end
end
GameTooltip = region("frame", UIParent) GameTooltip._shown = false
Minimap = CreateFrame("Frame") Minimap:SetSize(140, 140) Minimap:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -20)

local STRATA = { MEDIUM = 1, HIGH = 2, DIALOG = 3 }
local function visible(r) while r and r ~= UIParent do if not r._shown then return false end r = r._parent end return r == UIParent end
function DrawList()
    local out = {}
    for _, f in ipairs(Sim.frames) do
        if visible(f) then
            local strata, clip, p = 1, nil, f
            while p and p ~= UIParent do if p._strata then strata = math.max(strata, STRATA[p._strata] or 1) end if p._scrollParent then clip = p._scrollParent end p = p._parent end
            local solid, q = 1, f
            while q and q ~= UIParent do local a = q._alpha if type(a) == "table" then a = rawget(a, "v") end solid = solid * (a or 1) q = q._parent end
            for _, c in ipairs(f._children) do
                if solid > 0.02 and c._shown and (c._file or (c._text and c._text ~= "")) then
                    local l, b, r, t = Rect(c)
                    if l then
                        local item = { kind = c._kind, l = l, t = 800 - t, r = r, b = 800 - b, file = c._file, uv = c._uv, color = c._color, rot = c._rot or 0, text = c._text, font = c._font, size = (c._size or 0) * eff(c),
                            spacing = (c._spacing or 0) * eff(c), jh = c._jh, nowrap = c._nowrap, wide = c._w ~= nil, order = strata * 1e7 + f._level * 1e4 + c._layer * 10 }
                        if clip then local cl, cb, cr, ct = Rect(clip) item.clip = { cl, 800 - ct, cr, 800 - cb } end
                        out[#out + 1] = item
                    end
                end
            end
        end
    end
    for i, v in ipairs(out) do v.i = i end
    table.sort(out, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.i < b.i end)
    return out
end

function R:SetAlpha(a) self._alpha = a end
function R:RegisterUnitEvent(e) self:RegisterEvent(e) end
function R:GetCenter() local l, b, r, t = Rect(self) if not l then l, b, r, t = 0, 0, 1280, 800 end local k = self:GetEffectiveScale() return (l + r) / 2 / k, (b + t) / 2 / k end

-- As in the game: text has no width yet in the moment its window is made, before the font has loaded.
local width = R.GetStringWidth
function R:GetStringWidth() return Sim.fontsLoaded and width(self) or 0 end
local rect = Rect
function Rect(r, d) local was = Sim.fontsLoaded Sim.fontsLoaded = true local a, b, c, e = rect(r, d) Sim.fontsLoaded = was return a, b, c, e end

---------------------------------------------------------------------------------- hidden values
-- Any sum, comparison, join or use as a key of one is an error, as in the game.
local box = {}
local function deny() error("read a hidden value") end
for _, k in ipairs({ "__add", "__sub", "__mul", "__div", "__lt", "__le", "__concat", "__index", "__unm", "__len", "__call" }) do box[k] = deny end
function issecretvalue(v) return type(v) == "table" and getmetatable(v) == box end
local function hide(v, hidden) if hidden then return setmetatable({}, box) end return v end function Hidden(v) return hide(v, true) end

---------------------------------------------------------------------------------- the game
-- A plain rogue game: energy, combo points, cooldowns and effects, kept apart from the addon's own rules.
Game = { energy = 100, max = 100, cp = 0, buffs = {}, target = nil, cd = {}, held = {}, known = {}, talents = {}, second = {}, trees = {}, free = 0, gcd = 0, combat = false, stealth = false, items = {}, group = false,
    hide = { power = false, points = false, auras = false, cooldowns = false, guid = false }, enemies = {}, gear = {}, keys = {}, bars = {}, plates = true, class = { "Rogue", "ROGUE", 4 }, usable = true }
local function fight(k) return Game.hide[k] and (Game.combat or Game.dungeon and k == "guid") or false end
function GetTime() return Sim.now end
function time() return 1700000000 + math.floor(Sim.now) end
function GetMoney() return Game.money or 0 end
function UnitClass() return unpack(Game.class) end
function GetBuildInfo() return "1.60.1", "71619", "Dec 2026", 16001 end
function date() return "12:00:00" end
function UnitExists(u) return u ~= "target" or Game.target ~= nil end
function UnitCanAttack() return Game.target ~= nil and not Game.target.friend end
function UnitIsDeadOrGhost(u) return u == "target" and Game.target ~= nil and Game.target.dead or false end
function UnitAffectingCombat() return Game.combat end
function UnitClassification() local k = Game.target and Game.target.kind or "normal" return k == "boss" and "elite" or k end
function UnitLevel(u) return u == "target" and Game.target and Game.target.level or 60 end
function UnitCreatureType() local t = Game.target if t then return hide("", fight("guid")), hide(t.type or 7, fight("guid")) end end
function UnitIsBossMob() return Game.target ~= nil and Game.target.kind == "boss" end
function UnitIsPlayer() return false end
function IsInGroup() return Game.group end
function IsStealthed() return Game.stealth end
function UnitGUID(u) if u == "player" then return Game.me or "Player-1-0001" end if u == "target" and Game.target then return hide(Game.target.guid, fight("guid")) end end
function UnitPowerMax(_, kind) return kind == 3 and Game.max or 5 end
function UnitPower(_, kind) if kind == 3 then return hide(math.floor(Game.energy), fight("power")) end return hide(Game.cp, fight("points")) end
function GetComboPoints() return hide(Game.cp, fight("points")) end
function GetInventoryItemID(_, slot) return Game.gear[slot] end
function GetBindingKey(b) return Game.keys[b] end
C_Item = { GetItemInfoInstant = function(id) return id, "", "", "", 136000 + id % 7, id < 100 and 2 or 0, id < 100 and (id < 50 and 15 or 7) or 0 end, GetItemCount = function(id) return Game.items[id] or 0 end, GetItemCooldown = function() return 0, 0, true end }
C_SpellBook = { IsSpellKnown = function(id) return Game.known[id] ~= nil end }
C_ActionBar = { FindSpellActionButtons = function(id) return Game.bars[id] end }
C_NamePlate = { GetNamePlateForUnit = function(u) if Game.plates and u == "target" and Game.target then return Game.target.plate end end }
C_Secrets = { ShouldSpellAuraBeSecret = function() return fight("auras") end, ShouldAurasBeSecret = function() return fight("auras") end, GetSpellCooldownSecrecy = function() return 2 end, GetSpellAuraSecrecy = function() return 2 end, GetPowerTypeSecrecy = function(p) return p == 4 and 0 or 2 end }
C_UnitAuras = {
    GetPlayerAuraBySpellID = function(id) if fight("auras") then return end local e = Game.buffs[id] if e and e > Sim.now then return { spellId = id, expirationTime = e } end end,
    GetAuraDataByIndex = function(_, i) assert(not fight("auras")) local n = 0 for id, e in pairs(Game.target and Game.target.auras or {}) do if e > Sim.now then n = n + 1 if n == i then return { spellId = id, expirationTime = e } end end end end,
}
C_Spell = {
    GetSpellName = function(id) return Game.known[id] or tostring(id) end,
    GetSpellTexture = function(id) return 136000 + id % 1000 end,
    GetSpellPowerCost = function(id) local c = Costs[id] return c and { { type = 3, cost = c }, { type = 4, cost = 1 } } or nil end,
    GetSpellCooldown = function(id)
        local e = Game.cd[id]
        local on, gcd = e and e[1] + e[2] > Sim.now, Game.gcd > Sim.now
        local start, length = on and e[1] or gcd and Game.gcd - 1 or 0, on and e[2] or gcd and 1 or 0
        return { startTime = hide(start, fight("cooldowns")), duration = hide(length, fight("cooldowns")), isActive = not Game.held[id] and (on or gcd) or false, isEnabled = not Game.held[id] }
    end,
    IsSpellUsable = function(id) local c = Costs[id] or 0 return Game.energy >= c, Game.energy < c end,
    IsSpellInRange = function() return Game.near ~= false end,
}
-- Talents: one tree, one node a talent, as in the client's trait lists.
C_SpecializationInfo = { GetActiveSpecGroup = function() return 1 end, GetCombatConfigIDForSpecGroup = function() return 7 end }
C_Traits = {
    GetConfigInfo = function() return { treeIDs = { 1 } } end,
    GetTreeNodes = function() local t = {} for _, tree in ipairs(Game.trees) do for _, id in ipairs(tree) do t[#t + 1] = id end end return t end,
    GetNodeInfo = function(config, id)
        local rank = (config == 7 and Game.talents or Game.second)[id] or 0
        return { activeRank = rank, ranksPurchased = rank, entryIDs = { id }, activeEntry = rank > 0 and { entryID = id, rank = rank } or nil }
    end,
    GetTreeCurrencyInfo = function(config) return { { traitCurrencyID = 1, quantity = config == 7 and Game.free or 0, spent = 0 } } end,
    GetEntryInfo = function(_, e) return { definitionID = e } end,
    GetDefinitionInfo = function(d) return { spellID = d } end,
}
-- The game's talents page: a button a talent, in rows and columns.
function OpenTalents()
    if not PlayerSpellsFrame then
        local outer = CreateFrame("Frame", "PlayerSpellsFrame") outer:SetSize(1212, 740) outer:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        local page = CreateFrame("Frame", nil, outer) page:SetSize(1212, 681) page:SetPoint("BOTTOM", outer, "BOTTOM", 0, 4)
        outer.TalentsFrame, page.config, page.buttons = page, 7, {}
        function page:GetConfigID() return self.config end
        function page:IsInspecting() return self.inspecting or false end
        function page:GetTalentButtonByNodeID(id) return self.buttons[id] end
        local back = page:CreateTexture(nil, "BACKGROUND") back:SetColorTexture(0.1, 0.09, 0.08, 1) back:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0) back:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
        for t, tree in ipairs(RG.class.talentTrees) do
            local at = {}
            for _, talent in ipairs(tree) do
                at[talent.row] = (at[talent.row] or 0) + 1
                local b = CreateFrame("Button", nil, page) b:SetSize(40, 40) b:SetPoint("CENTER", page, "TOPLEFT", 60 + (t - 1) * 400 + at[talent.row] * 70, -150 - talent.row * 66)
                local face = b:CreateTexture(nil, "ARTWORK") face:SetColorTexture(0.3, 0.3, 0.34, 1) face:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0) face:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
                page.buttons[talent.id] = b
            end
        end
        Sim.Fire("ADDON_LOADED", "Blizzard_PlayerSpells")
    end
    PlayerSpellsFrame:Show() Sim.Fire("TRAIT_NODE_CHANGED") Sim.Wait(0.5)
end
-- What the marks say, by talent.
function Marks()
    local out = {}
    for _, f in ipairs(Sim.frames) do
        if f._parent == RotationGodTalentMarks and f._type == "Frame" and f._shown then
            for id, b in pairs(PlayerSpellsFrame.TalentsFrame.buttons) do if f._points.CENTER[1] == b then out[#out + 1] = id .. f.text:GetText() end end
        end
    end
    table.sort(out) return table.concat(out, " ")
end
C_AssistedCombat = { GetNextCastSpell = function() return nil end }

function Sim.Fire(event, ...) for _, f in ipairs(Sim.frames) do if f._events and f._events[event] then f._scripts.OnEvent(f, event, ...) end end end
-- A player who only drinks in time: energy, then every frame script.
function Sim.Wait(seconds)
    local stop = Sim.now + seconds
    while Sim.now < stop - 0.0001 do
        Sim.now = Sim.now + 0.05
        local rush = Game.buffs[13750] and Game.buffs[13750] > Sim.now
        Game.energy = math.min(Game.max, Game.energy + (rush and 1 or 0.5))
        for _, f in ipairs(Sim.frames) do if f._scripts.OnUpdate and f._shown then f._scripts.OnUpdate(f, 0.05) end end
    end
end
