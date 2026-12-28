-- Addons can't look online. Instead, copies of RotationGod in a guild or group tell each other their version
-- number, and nothing else. Whoever has an older one gets a single line in chat.
local _, RG = ...
local Ask = RG.Ask
local Update = {}
RG.Versions = Update
local PREFIX = "RotationGod"
local lastSent, told = {}, false

-- "0.10.2" becomes 10002, so versions compare as numbers. Anything else is ignored.
function Update.Number(text)
    if not RG.Readable(text) or type(text) ~= "string" then return end
    local a, b, c = text:match("^(%d%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
    return a and tonumber(a) * 1e6 + tonumber(b) * 1e3 + tonumber(c)
end

function Update.Send(channel)
    if not RG.db.updates then return end
    if channel == "GUILD" and not Ask("IsInGuild") or channel ~= "GUILD" and not Ask("IsInGroup") then return end
    local now = GetTime()
    if lastSent[channel] and now - lastSent[channel] < 120 then return end
    lastSent[channel] = now
    Ask("C_ChatInfo.SendAddonMessage", PREFIX, RG.VERSION, channel)
end

function Update.Heard(prefix, text, channel)
    if not RG.db.updates or not RG.Readable(prefix) or not RG.Readable(channel) or prefix ~= PREFIX then return end
    local theirs, mine = Update.Number(text), Update.Number(RG.VERSION)
    -- A jump of several big versions is a joke or a mistake.
    if not theirs or theirs > mine + 2e6 then return end
    if theirs > mine and not told then
        told = true
        print(("|cff69a7ffRotationGod|r %s is out. You have %s. Open RotationGod Updater from the Start menu, or get it at github.com/SoftJazz1/RotationGod/releases"):format(text, RG.VERSION))
    elseif theirs < mine and (channel == "GUILD" or channel == "PARTY" or channel == "RAID") then
        -- Wait a random moment, so a whole guild doesn't answer at once.
        C_Timer.After(2 + math.random() * 8, function() Update.Send(channel) end)
    end
end

local function group() Update.Send(Ask("IsInRaid") and "RAID" or "PARTY") end
RG.OnStart(function()
    if not C_Timer then return end
    Ask("C_ChatInfo.RegisterAddonMessagePrefix", PREFIX)
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:RegisterEvent("GROUP_JOINED")
    frame:SetScript("OnEvent", function(_, event, ...) if event == "CHAT_MSG_ADDON" then Update.Heard(...) else group() end end)
    C_Timer.After(12, function() Update.Send("GUILD") group() end)
end)
