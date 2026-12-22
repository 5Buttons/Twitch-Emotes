-- Animates emotes in the chat windows and chat bubbles. A chat line is a FontString among the
-- window's regions; changing its text only changes what is on screen, the window
-- keeps the original message and restores it when it scrolls. The client writes a
-- bubble only once and sizes it by its text, so equal-sized frames keep it steady.
local _, ns = ...

local INTERVAL = 0.08   -- seconds between updates; every update redraws the line
local EMOTE_TAG = "|T(Interface\\AddOns\\TwitchEmotes\\Emotes\\[^|:]+):([^|]*)|t"
local STRIP_DIR = "Interface\\AddOns\\TwitchEmotes\\Emotes\\Animated\\"

local lines = {}        -- region -> { shown = text on screen, source = text with stills or nil }, false if no text
local now = 0

local function currentFrame(path, size)
    local anim = TwitchEmotes_animations[path]
    if not anim then return nil end
    local top = math.floor(now * anim.fps) % anim.frames * 32
    return "|T" .. STRIP_DIR .. path:match("[^\\]+$") .. ":" .. size
        .. ":0:0:32:" .. anim.height .. ":0:32:" .. top .. ":" .. top + 32 .. "|t"
end

local function hasAnimation(text)
    if not text:find("|TInterface\\AddOns\\TwitchEmotes", 1, true) then return false end
    for path in text:gmatch(EMOTE_TAG) do
        if TwitchEmotes_animations[path] then return true end
    end
    return false
end

local function updateRegions(animate, ...)
    for i = 1, select("#", ...) do
        local region = select(i, ...)
        local line = lines[region]
        if line == nil then
            line = region:GetObjectType() == "FontString" and {}
            lines[region] = line
        end
        if line and region:IsVisible() then
            local text = region:GetText()
            if text ~= line.shown then   -- the window put another message here
                line.shown = text
                line.source = text and hasAnimation(text) and text or nil
            end
            if line.source then
                local new = animate and line.source:gsub(EMOTE_TAG, currentFrame) or line.source
                if new ~= text then
                    region:SetText(new)
                    line.shown = region:GetText()
                end
            end
        end
    end
end

local function updateChat(animate)
    now = GetTime()
    for _, name in ipairs(CHAT_FRAMES) do   -- includes temporary whisper windows
        local chat = _G[name]
        if chat:IsVisible() then
            updateRegions(animate, chat:GetRegions())
        end
    end
    for _, fontString in pairs(ns.bubbleText) do   -- false for other world frames
        if fontString then updateRegions(animate, fontString) end
    end
end

local animator = CreateFrame("Frame")
local wait = 0

local function onUpdate(self, elapsed)
    wait = wait - elapsed
    if wait > 0 then return end
    wait = INTERVAL
    updateChat(true)
end

-- Follow the ANIMATEDEMOTES setting; switching it off puts the stills back.
function ns.ApplyAnimationSetting()
    if Emoticons_Settings["ANIMATEDEMOTES"] then
        animator:SetScript("OnUpdate", onUpdate)
    else
        animator:SetScript("OnUpdate", nil)
        updateChat(false)
    end
end

animator:RegisterEvent("PLAYER_ENTERING_WORLD")
animator:SetScript("OnEvent", ns.ApplyAnimationSetting)
