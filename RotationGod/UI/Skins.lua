-- What the leather, hides and scales you looted this session are worth, for the gold strip: at the auction house or at a
-- vendor, whichever is more. Auction prices come from Forever Profiteer or Auctionator when you have one of them.
-- Without either it's the vendor price. Never a guess.
-- Kept in the session: skins (looted and not sold to a vendor), posted (of those, put up for auction) and cashed
-- (auction gold that came in for them, so nothing counts twice).
local _, RG = ...
local Skins = {}
RG.Skins = Skins
local GOODS, LEATHER = 7, 6                         -- the game's item class for it
-- In the same class, but nobody skins these: salts and feathers.
local OTHER = { [4289] = true, [8150] = true, [15409] = true, [5116] = true, [8168] = true, [15420] = true }
local LOOTED, CLOSING, KEEP = 5, 1, 60              -- seconds: loot still on its way, a window just closed, a price

local isSkin = {}
local function skin(id)
    if isSkin[id] == nil then
        if OTHER[id] or not C_Item or not C_Item.GetItemInfoInstant then isSkin[id] = false return false end
        local ok, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, id)
        if not ok or not class then return false end
        isSkin[id] = class == GOODS and sub == LEATHER
    end
    return isSkin[id]
end

---------------------------------------------------------------------------------- prices
local function positive(p) return RG.Readable(p) and type(p) == "number" and p > 0 and p or nil end
local function auction(id)
    local market = type(ForeverProfiteer) == "table" and type(ForeverProfiteer.Market) == "table" and ForeverProfiteer.Market
    if market and type(market.Current) == "function" then
        local ok, price = pcall(market.Current, id, false)
        if ok and positive(price) then return price end
    end
    local api = type(Auctionator) == "table" and type(Auctionator.API) == "table" and Auctionator.API.v1
    if type(api) == "table" and type(api.GetAuctionPriceByItemID) == "function" then
        local ok, price = pcall(api.GetAuctionPriceByItemID, "RotationGod", id)
        if ok and positive(price) then return price end
    end
end
local prices = {}
-- Copper for one, whether that is the auction price, and its name.
local function price(id)
    local p = prices[id]
    if p and GetTime() - p.at < KEEP then return p.each, p.auction, p.name end
    local ok, name, _, _, _, _, _, _, _, _, _, sell = pcall(C_Item.GetItemInfo, id)
    local vendor, most = ok and positive(sell) or 0, auction(id) or 0
    -- Not loaded yet: asked again next time.
    if ok and name then prices[id] = { at = GetTime(), each = math.max(vendor, most), auction = most > vendor, name = name } end
    return math.max(vendor, most), most > vendor, ok and name or nil
end
local function worth(list)
    local sum = 0
    for id, n in pairs(list or {}) do sum = sum + price(id) * n end
    return sum
end

---------------------------------------------------------------------------------- counting
local function session() local s = RG.db.session return s and not s.held and s or nil end
local function add(s, list, id, n)
    s[list] = s[list] or {}
    local new = math.max(0, (s[list][id] or 0) + n)
    s[list][id] = new > 0 and new or nil
end

local open, shut, lootAt = {}, {}, -100             -- windows, when they closed, the latest loot
local function at(window) return open[window] or GetTime() - (shut[window] or -100) < CLOSING end
local function anywhere() for _, w in ipairs({ "merchant", "auction", "mail", "bank", "trade" }) do if at(w) then return true end end return false end

local have, sold = nil, {}                          -- in your bags, and sold in this visit to a vendor
local function look()
    local now = {}
    for bag = 0, 5 do
        for slot = 1, RG.Ask("C_Container.GetContainerNumSlots", bag) or 0 do
            local id = RG.Ask("C_Container.GetContainerItemID", bag, slot)
            if id and not now[id] and skin(id) then now[id] = RG.Ask("C_Item.GetItemCount", id) end
        end
    end
    return now
end
local function bags()
    local now, before, s = look(), have, session()
    have = now
    -- The first look only says what you had already.
    if not before or not s or not RG.db.skins then return end
    local ids = {}
    for id in pairs(now) do ids[id] = true end
    for id in pairs(before) do ids[id] = true end
    for id in pairs(ids) do
        local change = (now[id] or 0) - (before[id] or 0)
        local mine, posted = s.skins and s.skins[id] or 0, s.posted and s.posted[id] or 0
        if change > 0 then
            -- Bought back, or an auction that came back.
            if at("merchant") then
                local back = math.min(change, sold[id] or 0)
                sold[id] = (sold[id] or 0) - back
                add(s, "skins", id, back)
            elseif at("mail") or at("auction") then add(s, "posted", id, -change)
            elseif not anywhere() and GetTime() - lootAt < LOOTED then add(s, "skins", id, change) end
        elseif change < 0 then
            if at("merchant") then
                -- The vendor's gold takes their place.
                local gone = math.min(-change, mine)
                sold[id] = (sold[id] or 0) + gone
                add(s, "skins", id, -gone)
            elseif at("auction") then add(s, "posted", id, math.min(-change, math.max(0, mine - posted))) end
        end
    end
end

-- Gold out of the mailbox while skins of yours are up for auction: up to their worth it's what was counted already.
local purse
local function money()
    local now, s = RG.Ask("GetMoney"), session()
    local gain = now and purse and now - purse or 0
    purse = now or purse
    if gain > 0 and s and s.posted and at("mail") then
        s.cashed = (s.cashed or 0) + math.max(0, math.min(gain, worth(s.posted) - (s.cashed or 0)))
    end
end

-- What they're worth, and how much of that is in your purse already.
function Skins.Worth(s)
    if not s or not RG.db.skins or not s.skins or not next(s.skins) then return 0, 0 end
    local all = worth(s.skins)
    return all, math.min(all, s.cashed or 0)
end
-- For the hover text: name, how many, copper, from the auction house or not. The most valuable first.
function Skins.List(s)
    local list = {}
    for id, n in pairs(s and RG.db.skins and s.skins or {}) do
        local each, house, name = price(id)
        list[#list + 1] = { name = name or "Item " .. id, count = n, copper = each * n, auction = house }
    end
    table.sort(list, function(a, b) if a.copper ~= b.copper then return a.copper > b.copper end return a.name < b.name end)
    return list
end
-- From a saved file: only whole numbers of real skins.
function Skins.Check(s)
    for _, key in ipairs({ "skins", "posted" }) do
        local clean
        for id, n in pairs(type(s[key]) == "table" and s[key] or {}) do
            if type(id) == "number" and type(n) == "number" and n > 0 then clean = clean or {} clean[id] = n end
        end
        s[key] = clean
    end
    s.cashed = tonumber(s.cashed)
end

local WINDOWS = { MERCHANT = "merchant", AUCTION_HOUSE = "auction", MAIL = "mail", TRADE = "trade" }
RG.OnStart(function()
    if not C_Container or not C_Item then return end
    local f, does = CreateFrame("Frame"), {}
    local function on(event, fn) if pcall(f.RegisterEvent, f, event) then does[event] = fn end end
    for event, window in pairs(WINDOWS) do
        on(event .. "_SHOW", function() open[window] = true if window == "merchant" then sold = {} end end)
        on(event .. "_CLOSED", function() if open[window] then open[window], shut[window] = nil, GetTime() end end)
    end
    on("BANKFRAME_OPENED", function() open.bank = true end)
    on("BANKFRAME_CLOSED", function() if open.bank then open.bank, shut.bank = nil, GetTime() end end)
    for _, event in ipairs({ "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED" }) do on(event, function() lootAt = GetTime() end) end
    on("BAG_UPDATE_DELAYED", function() bags() if RG.GoldNow then RG.GoldNow() end end)
    on("PLAYER_MONEY", function() money() if RG.GoldNow then RG.GoldNow() end end)
    on("PLAYER_ENTERING_WORLD", function() have, purse = look(), RG.Ask("GetMoney") open = {} end)
    f:SetScript("OnEvent", function(_, event) does[event]() end)
end)
