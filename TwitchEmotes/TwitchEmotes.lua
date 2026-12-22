local _, ns = ...
local LDB = LibStub("LibDataBroker-1.1")
local LDBIcon = LibStub("LibDBIcon-1.0")

local defaultSettings={
	["CHAT_MSG_OFFICER"]=true,		--1
	["CHAT_MSG_GUILD"]=true,		--2
	["CHAT_MSG_PARTY"]=true,		--3
	["CHAT_MSG_PARTY_LEADER"]=true,		--dont count, tie to 3
	["CHAT_MSG_PARTY_GUIDE"]=true,		--dont count, tie to 3
	["CHAT_MSG_RAID"]=true,			--4
	["CHAT_MSG_RAID_LEADER"]=true,		--dont count, tie to 4
	["CHAT_MSG_RAID_WARNING"]=true,		--dont count, tie to 4
	["CHAT_MSG_SAY"]=true,			--5
	["CHAT_MSG_YELL"]=true,			--6
	["CHAT_MSG_WHISPER"]=true,		--7
	["CHAT_MSG_WHISPER_INFORM"]=true,	--dont count, tie to 7
	["CHAT_MSG_CHANNEL"]=true,		--8
--	["CHAT_MSG_BN_WHISPER"]=true,	--9
--	["CHAT_MSG_BN_WHISPER_INFORM"]=true,--dont count, tie to 9
--	["CHAT_MSG_BN_CONVERSATION"]=true,--10
	["CHAT_MSG_BATTLEGROUND"]=true,--11
	["CHAT_MSG_BATTLEGROUND_LEADER"]=true,--dont count, tie to 11
	["MAIL"]=true,
	["TWITCHBUTTON"]=true,
	["sliderX"]=-35,
	["sliderY"]=0,
	["MinimapPos"] = 45,
	["MINIMAPBUTTON"] = true,
	["BUBBLEEMOTES"] = true,
	["AUTOCOMPLETE"] = true,
	["CLICKABLEEMOTES"] = true,
	["ANIMATEDEMOTES"] = true,
	["FAVEMOTES"] = {},		--group number -> false when hidden; missing means shown

  };
  Emoticons_Settings = defaultSettings;  -- replaced by the saved table, if any
  Emoticons_Eyecandy = false;

  function stripChars(str)
  local tableAccents = {}
    tableAccents["À"] = "A"
    tableAccents["Á"] = "A"
    tableAccents["Â"] = "A"
    tableAccents["Ã"] = "A"
    tableAccents["Ä"] = "A"
    tableAccents["Å"] = "A"
    tableAccents["Æ"] = "AE"
    tableAccents["Ç"] = "C"
    tableAccents["È"] = "E"
    tableAccents["É"] = "E"
    tableAccents["Ê"] = "E"
    tableAccents["Ë"] = "E"
    tableAccents["Ì"] = "I"
    tableAccents["Í"] = "I"
    tableAccents["Î"] = "I"
    tableAccents["Ï"] = "I"
    tableAccents["Ð"] = "D"
    tableAccents["Ñ"] = "N"
    tableAccents["Ò"] = "O"
    tableAccents["Ó"] = "O"
    tableAccents["Ô"] = "O"
    tableAccents["Õ"] = "O"
    tableAccents["Ö"] = "O"
    tableAccents["Ø"] = "O"
    tableAccents["Ù"] = "U"
    tableAccents["Ú"] = "U"
    tableAccents["Û"] = "U"
    tableAccents["Ü"] = "U"
    tableAccents["Ý"] = "Y"
    tableAccents["Þ"] = "P"
    tableAccents["ß"] = "s"
    tableAccents["à"] = "a"
    tableAccents["á"] = "a"
    tableAccents["â"] = "a"
    tableAccents["ã"] = "a"
    tableAccents["ä"] = "a"
    tableAccents["å"] = "a"
    tableAccents["æ"] = "ae"
    tableAccents["ç"] = "c"
    tableAccents["è"] = "e"
    tableAccents["é"] = "e"
    tableAccents["ê"] = "e"
    tableAccents["ë"] = "e"
    tableAccents["ì"] = "i"
    tableAccents["í"] = "i"
    tableAccents["î"] = "i"
    tableAccents["ï"] = "i"
    tableAccents["ð"] = "eth"
    tableAccents["ñ"] = "n"
    tableAccents["ò"] = "o"
    tableAccents["ó"] = "o"
    tableAccents["ô"] = "o"
    tableAccents["õ"] = "o"
    tableAccents["ö"] = "o"
    tableAccents["ø"] = "o"
    tableAccents["ù"] = "u"
    tableAccents["ú"] = "u"
    tableAccents["û"] = "u"
    tableAccents["ü"] = "u"
    tableAccents["ý"] = "y"
    tableAccents["þ"] = "p"
    tableAccents["ÿ"] = "y"
  local normalisedString = ''
  local normalisedString = str: gsub("[%z\1-\127\194-\244][\128-\191]*", tableAccents)
  return normalisedString
end


local BuildOptionsTable, BuildFavOptionsTable  -- forward declarations; assigned below
local favBlizPanel  -- set after AddToBlizOptions, used by the navigate button

--Minimap Button
function Emoticons_OnEvent(self, event, ...)
    if (event == "ADDON_LOADED" and select(1, ...) == "TwitchEmotes") then
        if not LDBIcon then
            print("TwitchEmotes Error: LibDBIcon-1.0 not found!")
            return
        end
        
        for k, v in pairs(defaultSettings) do
            if k ~= "MinimapPos" and Emoticons_Settings[k] == nil then
                Emoticons_Settings[k] = v;
            end
        end
        
        Emoticons_UpdateChatFilters();
        
        -- Create the LDB object first
        local TwitchEmotesLDB = LDB:NewDataObject("TwitchEmotesIcon", {
            type = "launcher", 
            icon = "Interface\\AddOns\\TwitchEmotes\\Emotes\\1337.tga",
            tooltip = "Twitch Emotes",
            OnClick = function(frame, button)
                if IsShiftKeyDown() then
                    TwitchStats_Toggle()
                elseif button == "LeftButton" then
                    Lib_ToggleDropDownMenu(1, nil, EmoticonChatFrameDropDown, frame, 0, 0)
                elseif button == "RightButton" then
                    InterfaceOptionsFrame_OpenToCategory("TwitchEmotes")
                end
            end,
            OnEnter = function(frame)
                GameTooltip:SetOwner(frame, "ANCHOR_BOTTOMLEFT")
                GameTooltip:AddLine("Twitch Emotes")
                GameTooltip:AddLine("|cffeda55fClick:|r Show Emotes")
                GameTooltip:AddLine("|cffeda55fShift-Click:|r Emote Statistics")
                GameTooltip:AddLine("|cffeda55fRight-Click:|r Options")
                GameTooltip:Show()
            end,
            OnLeave = function(frame)
                GameTooltip:Hide()
            end
        })
        Emoticons_Settings.hide = not Emoticons_Settings["MINIMAPBUTTON"]
        LDBIcon:Register("TwitchEmotesIcon", TwitchEmotesLDB, Emoticons_Settings)

        -- Register Ace settings panel
        local AceConfig = LibStub("AceConfig-3.0")
        local AceConfigDialog = LibStub("AceConfigDialog-3.0")
        AceConfig:RegisterOptionsTable("TwitchEmotes", BuildOptionsTable())
        AceConfig:RegisterOptionsTable("TwitchEmotesFavs", BuildFavOptionsTable())
        AceConfigDialog:AddToBlizOptions("TwitchEmotes", "TwitchEmotes")
        favBlizPanel = AceConfigDialog:AddToBlizOptions("TwitchEmotesFavs", "Favourites", "TwitchEmotes")
    end
end

local addonFrame = CreateFrame("Frame")
addonFrame:RegisterEvent("ADDON_LOADED")
addonFrame:SetScript("OnEvent", Emoticons_OnEvent)

  local ItemTextPageTextSetText = ItemTextPageText.SetText;
	function ItemTextPageText.SetText(self, msg, ...)
    if(Emoticons_Settings["MAIL"] and msg ~= nil) then
        msg = Emoticons_RunReplacement(msg);
    end
    ItemTextPageTextSetText(self, msg, ...);
end
  
  local OpenMailBodyTextSetText = OpenMailBodyText.SetText;
  function OpenMailBodyText.SetText(self,msg,...)
	if(Emoticons_Settings["MAIL"] and msg ~= nil) then
	  msg = Emoticons_RunReplacement(msg);
	end
	OpenMailBodyTextSetText(self,msg,...);
  end
  
  function Emoticons_LoadChatFrameDropdown(self, level, menuList)
	local info          = Lib_UIDropDownMenu_CreateInfo();
	if (level or 1) == 1 then
	  for k,v in ipairs(TwitchEmotes_dropdown_options) do
		if (Emoticons_Settings["FAVEMOTES"][k] ~= false) then
		  info.hasArrow = true;
		  info.text = v[1];
		  info.value = false;
		  info.menuList = k;
		  info.notCheckable = true;
		  Lib_UIDropDownMenu_AddButton(info);
		end
	  end
	else
	  local first=true;
	  for ke,va in ipairs(TwitchEmotes_dropdown_options[menuList]) do
		if (first) then
		  first = false;
		else
		  info.text       = "|T"..TwitchEmotes_defaultpack[va].."|t "..va;
		  info.value      = va;
		  info.func = Emoticons_Dropdown_OnClick;
		  info.notCheckable = true;
		  Lib_UIDropDownMenu_AddButton(info, level);
		end
	  end
	end
  end
  function Emoticons_Dropdown_OnClick(self,arg1,arg2,arg3)
	if(ACTIVE_CHAT_EDIT_BOX ~= nil) then
	  ACTIVE_CHAT_EDIT_BOX:Insert(self.value);
	end
  end
  function Emoticons_MailFrame_OnChar(self)
	local msg = self:GetText();
	if(Emoticons_Eyecandy and Emoticons_Settings["MAIL"] and string.sub(msg,1,1) ~= "/") then
	  self:SetText(Emoticons_RunReplacement(msg));
	end
  end
  
  local sm = SendMail;
  function SendMail(recipient,subject,msg,...)
	if(Emoticons_Eyecandy and Emoticons_Settings["MAIL"]) then
	  msg = Emoticons_Deformat(msg);
	end
	sm(recipient,subject,msg,...);
  end
  
  local scm = SendChatMessage;
  function SendChatMessage(msg,...)
	if(Emoticons_Eyecandy) then
	  msg = Emoticons_Deformat(msg);
	end
	scm(msg,...);
  end
  
  function Emoticons_UpdateChatFilters()
	for k,v in pairs(Emoticons_Settings) do
	  if(type(k) == "string" and string.find(k, "^CHAT_MSG_")) then
		if(v) then
		  ChatFrame_AddMessageEventFilter(k,Emoticons_MessageFilter)
		else
		  ChatFrame_RemoveMessageEventFilter(k,Emoticons_MessageFilter);
		end
	  end
	end
  end
  
  -- Emoticons_MessageFilter is defined in TwitchEmotesStats.lua

  function Emoticons_Deformat(msg)
	for k,v in pairs(TwitchEmotes_emoticons) do
	  msg = string.gsub(msg, "|T"..TwitchEmotes_defaultpack[k].."|t", v);
	end
	return msg;
  end
  
  -- The client moves a text up once for every image taller than the font, not once
  -- per line, so many full-size emotes overlap the lines above. 12 px fits the font.
  local EMOTE_SIZE = "(|TInterface\\AddOns\\TwitchEmotes\\Emotes\\[^|:]+):(%d+)[:,](%d+)|t"

  local function shrinkEmotes(new, old)
	if new == old then return new end  -- nothing inserted, keep sizes that are already set
	local _, count = string.gsub(new, EMOTE_SIZE, "")
	if count < 2 then return new end
	local size = count == 2 and 24 or count == 3 and 21 or count <= 5 and 17 or count <= 8 and 14 or 12
	return (string.gsub(new, EMOTE_SIZE, function(path, height, width)
	  local h = math.min(size, height)
	  return path .. ":" .. h .. ":" .. math.max(1, math.floor(width * h / height)) .. "|t"
	end))
  end

  function Emoticons_RunReplacement(msg)
	-- fast path: no hyperlinks to skip over
	if not string.find(msg, "|H", 1, true) then
	  return shrinkEmotes(Emoticons_InsertEmoticons(msg), msg)
	end
	local outstr = "";
	local origlen = string.len(msg);
	local startpos = 1;
	local endpos;
  
	while(startpos <= origlen) do
	  endpos = origlen;
	  local pos = string.find(msg,"|H",startpos,true);
	  if(pos ~= nil) then
		endpos = pos;
	  end
	  outstr = outstr .. Emoticons_InsertEmoticons(string.sub(msg,startpos,endpos));
	  startpos = endpos + 1;
	  if(pos ~= nil) then
		endpos = string.find(msg,"|h",startpos,true);
		if(endpos == nil) then
		  endpos = origlen;
		end
		if(startpos < endpos) then
		  outstr = outstr .. string.sub(msg,startpos,endpos);
		  startpos = endpos + 1;
		end
	  end
	end
  
	return shrinkEmotes(outstr, msg);
  end
  
  function Emoticons_SetEyecandy(state)
	if(state) then
	  Emoticons_Eyecandy = true;
	  if(ACTIVE_CHAT_EDIT_BOX~=nil) then
		ACTIVE_CHAT_EDIT_BOX:SetText(Emoticons_RunReplacement(ACTIVE_CHAT_EDIT_BOX:GetText()));
	  end
	else
	  Emoticons_Eyecandy = false;
	  if(ACTIVE_CHAT_EDIT_BOX~=nil) then
		ACTIVE_CHAT_EDIT_BOX:SetText(Emoticons_Deformat(ACTIVE_CHAT_EDIT_BOX:GetText()));
	  end
	end
  end
  
  function Emoticons_SetMinimapButton(state)
    if state then state = true else state = false end 
    
    Emoticons_Settings["MINIMAPBUTTON"] = state; 

    if LDBIcon then 
        if state then
            LDBIcon:Show("TwitchEmotesIcon")
        else
            LDBIcon:Hide("TwitchEmotesIcon")
        end
    else
        print("TwitchEmotes Error: LibDBIcon not available when trying to set minimap button visibility.")
    end
end
  local EMOTE_DELIMITERS = "%s,'<>?-%.!"
  local EMOTE_TOKEN = "[^" .. EMOTE_DELIMITERS .. "]+"

  ns.matchedEmotes = {}  -- emotes replaced since the last wipe; read by the statistics

  local function replaceEmoteToken(word)
	local emote = TwitchEmotes_emoticons[word]
	local tex = emote and TwitchEmotes_defaultpack[emote]
	if not tex then return nil end
	ns.matchedEmotes[emote] = true
	if (Emoticons_Settings["CLICKABLEEMOTES"]) then
	  return "|Htel:" .. word .. "|h|T" .. tex .. "|t|h"
	end
	return "|T" .. tex .. "|t"
  end

  function Emoticons_InsertEmoticons(msg)
	return (string.gsub(msg, EMOTE_TOKEN, replaceEmoteToken))
  end
  
  function Emoticons_SetType(chattype,state)
	if(state) then
	  state = true;
	else
	  state = false;
	end
	if(chattype == "CHAT_MSG_RAID") then
	  Emoticons_Settings["CHAT_MSG_RAID_LEADER"] = state;
	  Emoticons_Settings["CHAT_MSG_RAID_WARNING"] = state;
	end
	if(chattype == "CHAT_MSG_PARTY") then
	  Emoticons_Settings["CHAT_MSG_PARTY_LEADER"] = state;
	  Emoticons_Settings["CHAT_MSG_PARTY_GUIDE"] = state;
	end
	if(chattype == "CHAT_MSG_WHISPER") then
	  Emoticons_Settings["CHAT_MSG_WHISPER_INFORM"] = state;
	end
	if(chattype == "CHAT_MSG_BATTLEGROUND") then
	  Emoticons_Settings["CHAT_MSG_BATTLEGROUND_LEADER"] = state;
	end
	Emoticons_Settings[chattype] = state;
	Emoticons_UpdateChatFilters();
  end
local EmoticonChatFrameDropDown = CreateFrame("Frame", "EmoticonChatFrameDropDown", UIParent, "Lib_UIDropDownMenuTemplate")
Lib_UIDropDownMenu_Initialize(EmoticonChatFrameDropDown, Emoticons_LoadChatFrameDropdown, "MENU", 1)

do
    local maxButtons = #TwitchEmotes_dropdown_options
    for _, group in ipairs(TwitchEmotes_dropdown_options) do
        if #group > maxButtons then maxButtons = #group end
    end
    Lib_UIDropDownMenu_CreateFrames(1, maxButtons)
end

-- ── AceConfig options tables ──────────────────────────────────────────────────

BuildOptionsTable = function()
    local opts = {
        type = "group",
        name = "TwitchEmotes",
        args = {
            channelsHeader = { type = "header", name = "Chat Channels", order = 1 },
            say          = { type = "toggle", name = "Say",          order = 2,
                get = function() return Emoticons_Settings["CHAT_MSG_SAY"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_SAY", v) end },
            yell         = { type = "toggle", name = "Yell",         order = 3,
                get = function() return Emoticons_Settings["CHAT_MSG_YELL"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_YELL", v) end },
            guild        = { type = "toggle", name = "Guild",        order = 4,
                get = function() return Emoticons_Settings["CHAT_MSG_GUILD"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_GUILD", v) end },
            officer      = { type = "toggle", name = "Officer",      order = 5,
                get = function() return Emoticons_Settings["CHAT_MSG_OFFICER"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_OFFICER", v) end },
            whisper      = { type = "toggle", name = "Whisper",      order = 6,
                get = function() return Emoticons_Settings["CHAT_MSG_WHISPER"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_WHISPER", v) end },
            party        = { type = "toggle", name = "Party",        order = 7,
                get = function() return Emoticons_Settings["CHAT_MSG_PARTY"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_PARTY", v) end },
            raid         = { type = "toggle", name = "Raid",         order = 8,
                get = function() return Emoticons_Settings["CHAT_MSG_RAID"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_RAID", v) end },
            channel      = { type = "toggle", name = "Channel",      order = 9,
                get = function() return Emoticons_Settings["CHAT_MSG_CHANNEL"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_CHANNEL", v) end },
            battleground = { type = "toggle", name = "Battleground", order = 10,
                get = function() return Emoticons_Settings["CHAT_MSG_BATTLEGROUND"] end,
                set = function(_, v) Emoticons_SetType("CHAT_MSG_BATTLEGROUND", v) end },
            mail         = { type = "toggle", name = "Mail",         order = 11,
                get = function() return Emoticons_Settings["MAIL"] end,
                set = function(_, v) Emoticons_Settings["MAIL"] = v end },
            minimapHeader  = { type = "header", name = "Minimap", order = 20 },
            minimapButton  = { type = "toggle", name = "Show Minimap Button", order = 21,
                get = function() return Emoticons_Settings["MINIMAPBUTTON"] end,
                set = function(_, v) Emoticons_SetMinimapButton(v) end },
            bubblesHeader  = { type = "header", name = "Chat Bubbles", order = 25 },
            bubbleEmotes   = { type = "toggle", name = "Show emotes in chat bubbles", order = 26,
                get = function() return Emoticons_Settings["BUBBLEEMOTES"] end,
                set = function(_, v) Emoticons_Settings["BUBBLEEMOTES"] = v end },
            autocompleteHeader = { type = "header", name = "Autocomplete", order = 27 },
            autocomplete   = { type = "toggle", name = "Enable emote autocomplete", order = 28,
                get = function() return Emoticons_Settings["AUTOCOMPLETE"] end,
                set = function(_, v) Emoticons_Settings["AUTOCOMPLETE"] = v end },
            clickableHeader = { type = "header", name = "Clickable Emotes", order = 28.5 },
            clickableEmotes = { type = "toggle", name = "Clickable / hover emotes (show name on mouseover)", order = 28.6,
                get = function() return Emoticons_Settings["CLICKABLEEMOTES"] end,
                set = function(_, v) Emoticons_Settings["CLICKABLEEMOTES"] = v end },
            animatedHeader  = { type = "header", name = "Animated Emotes", order = 28.7 },
            animatedEmotes  = { type = "toggle", name = "Animate emotes in chat windows and chat bubbles", order = 28.8,
                get = function() return Emoticons_Settings["ANIMATEDEMOTES"] end,
                set = function(_, v) Emoticons_Settings["ANIMATEDEMOTES"] = v; ns.ApplyAnimationSetting() end },
            favHeader      = { type = "header", name = "Favourites", order = 29 },
            openFavs       = { type = "execute", name = "Open Favourite Groups", order = 30,
                func = function()
                    InterfaceOptionsFrame_OpenToCategory(favBlizPanel)
                    InterfaceOptionsFrame_OpenToCategory(favBlizPanel)
                end },
        },
    }
    return opts
end

BuildFavOptionsTable = function()
    local opts = {
        type = "group",
        name = "Favourites",
        args = {
            enableAll = {
                type = "execute", name = "Enable All", order = 1,
                func = function()
                    for n = 1, #TwitchEmotes_dropdown_options do
                        Emoticons_Settings["FAVEMOTES"][n] = true
                    end
                end,
            },
            disableAll = {
                type = "execute", name = "Disable All", order = 2,
                func = function()
                    for n = 1, #TwitchEmotes_dropdown_options do
                        Emoticons_Settings["FAVEMOTES"][n] = false
                    end
                end,
            },
            spacer = { type = "header", name = "", order = 3 },
        },
    }
    for n, groupData in ipairs(TwitchEmotes_dropdown_options) do
        opts.args["fav_" .. n] = {
            type = "toggle",
            name = groupData[1],
            order = 10 + n,
            get = function() return Emoticons_Settings["FAVEMOTES"][n] ~= false end,
            set = function(_, v)
                Emoticons_Settings["FAVEMOTES"][n] = v
            end,
        }
    end
    return opts
end

-- ── Chat Bubble Emoticon Processing ──────────────────────────────────────────

local BUBBLE_TEX       = "Interface\\Tooltips\\ChatBubble-Background"
local BUBBLE_SCAN_TIME = 1.0   -- seconds to keep scanning after a chat event
local BUBBLE_INTERVAL  = 0.1

local bubbleEvents = {
    "CHAT_MSG_SAY", "CHAT_MSG_YELL",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY",
}

local bubbleText = setmetatable({}, { __mode = "k" })  -- frame -> FontString | false
ns.bubbleText = bubbleText  -- read by the animator

local function bubbleReplace(text)
    return Emoticons_RunReplacement(text)
end

local function processFontString(fontString)
    local text = fontString:GetText()
    if text and text ~= "" and text ~= fontString.lastText then
        fontString.lastText = text
        local newText = bubbleReplace(text)
        if newText ~= text then
            -- The bubble shrinks its FontString to fit the original word; a wide
            -- emote texture (e.g. :28:112 = 112px) can be wider than that, and
            -- WoW then renders the raw "|TInterface\...|t" markup as literal text.
            -- Drop the width constraint before setting the text so the texture
            -- always fits, then grow the bubble frame to match.
            fontString:SetWidth(0)
            fontString:SetText(newText)
            local bubble = fontString:GetParent()
            if bubble then
                local sw = fontString:GetStringWidth()
                if sw and sw > 0 then
                    bubble:SetWidth(sw + 20)
                end
            end
            fontString.lastText = fontString:GetText()
        end
    end
end

-- Returns the bubble's FontString, or false if the frame is not a chat bubble.
local function classifyFrame(frame)
    if frame:GetName() then return false end
    local fs = false
    local isBubble = false
    for i = 1, select("#", frame:GetRegions()) do
        local region = select(i, frame:GetRegions())
        local otype = region:GetObjectType()
        if otype == "Texture" and region:GetTexture() == BUBBLE_TEX then
            isBubble = true
        elseif otype == "FontString" then
            fs = region
        end
    end
    return isBubble and fs or false
end

local function scanBubbles()
    local children = { WorldFrame:GetChildren() }
    for i = 1, #children do
        local frame = children[i]
        local fs = bubbleText[frame]
        if fs == nil then
            fs = classifyFrame(frame)
            bubbleText[frame] = fs
        end
        if fs and frame:IsShown() then
            processFontString(fs)
        end
    end
end

local bubbleFrame = CreateFrame("Frame")
local scanLeft, scanThrottle = 0, 0

local function bubbleOnUpdate(self, elapsed)
    scanThrottle = scanThrottle - elapsed
    if scanThrottle > 0 then return end
    scanThrottle = BUBBLE_INTERVAL
    scanBubbles()
    scanLeft = scanLeft - BUBBLE_INTERVAL
    if scanLeft <= 0 then
        self:SetScript("OnUpdate", nil)
    end
end

for _, ev in ipairs(bubbleEvents) do
    bubbleFrame:RegisterEvent(ev)
end
bubbleFrame:SetScript("OnEvent", function(self)
    if not Emoticons_Settings["BUBBLEEMOTES"] then return end
    if scanLeft <= 0 then
        scanThrottle = 0
        self:SetScript("OnUpdate", bubbleOnUpdate)
    end
    scanLeft = BUBBLE_SCAN_TIME
end)

-- ── Clickable / hoverable emote hyperlinks ───────────────────────────────────
-- When CLICKABLEEMOTES is enabled, Emoticons_InsertEmoticons wraps each emote
-- texture in a |Htel:<name>|h ... |h hyperlink. These hooks show the emote name
-- on hover, insert the emote code into chat on shift-click (the CHATLINK
-- modifier, like item links), and harmlessly swallow a plain click (the link
-- type is not a real item/spell link, so the default handler must not resolve it).

-- Put the emote code into the active chat edit box (opening one if needed).
local function Emoticons_InsertEmoteToChat(name)
    if ChatEdit_InsertLink and ChatEdit_InsertLink(name) then return end
    local eb = _G.ChatFrame1EditBox
    if eb then
        if ChatEdit_ActivateChat then
            ChatEdit_ActivateChat(eb)
        else
            eb:Show()
        end
        eb:Insert(name)
        eb:SetFocus()
    end
end

local Emoticons_orig_SetItemRef = SetItemRef
function SetItemRef(link, text, button, chatFrame)
    if link and string.sub(link, 1, 4) == "tel:" then
        -- Always swallow tel: clicks so old links can't error, but only act on
        -- shift-click while the feature is enabled.
        if Emoticons_Settings["CLICKABLEEMOTES"] and IsModifiedClick("CHATLINK") then
            Emoticons_InsertEmoteToChat(string.sub(link, 5))
        end
        return
    end
    return Emoticons_orig_SetItemRef(link, text, button, chatFrame)
end

local function Emoticons_OnHyperlinkEnter(self, link)
    if link and Emoticons_Settings["CLICKABLEEMOTES"] and string.sub(link, 1, 4) == "tel:" then
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        GameTooltip:SetText(string.sub(link, 5), 1, 0.82, 0)
        GameTooltip:Show()
    end
end

local function Emoticons_OnHyperlinkLeave(self, link)
    if link and string.sub(link, 1, 4) == "tel:" then
        GameTooltip:Hide()
    end
end

local hyperlinkFrame = CreateFrame("Frame")
hyperlinkFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
hyperlinkFrame:SetScript("OnEvent", function(self)
    if self.hooked then return end
    self.hooked = true
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if cf and cf.HookScript then
            -- pcall: if this client build doesn't expose these script handlers,
            -- degrade gracefully (clicks still swallowed, emotes still render).
            pcall(cf.HookScript, cf, "OnHyperlinkEnter", Emoticons_OnHyperlinkEnter)
            pcall(cf.HookScript, cf, "OnHyperlinkLeave", Emoticons_OnHyperlinkLeave)
        end
    end
end)