-- Checks the emote tables. Run from the repo root before a release:
--   lua tools/check_emotes.lua
-- Lua paths say .tga, the files are .blp: the client looks for the .blp first.
dofile("TwitchEmotes/Emotes.lua")
dofile("TwitchEmotes/DropdownItems.lua")
dofile("TwitchEmotes/AnimatedEmotes.lua")

-- width and height from a BLP2 header, nil when the file is missing or not a BLP2
local function blpSize(luaPath)
    local f = io.open((luaPath:gsub("\\", "/"):gsub("%.tga$", ".blp")), "rb")
    local h = f and f:read(20)
    if f then f:close() end
    if not h or #h < 20 or h:sub(1, 4) ~= "BLP2" then return end
    return h:byte(13) + 256 * h:byte(14), h:byte(17) + 256 * h:byte(18)
end

local errors = 0
local function fail(...)
    errors = errors + 1
    print(string.format(...))
end

for key, path in pairs(TwitchEmotes_defaultpack) do
    local file = path:match("^Interface\\AddOns\\(TwitchEmotes\\Emotes\\.+%.tga):%d+[:,]%d+$")
    local w, ht
    if file then w, ht = blpSize(file) end
    if not file then
        fail("bad path: %s -> %s", key, path)
    elseif not w then
        fail("missing file: %s -> %s", key, file)
    else
        for _, n in ipairs({ w, ht }) do
            -- the client loads power-of-two textures up to 2048 px
            if n > 2048 or math.log(n) / math.log(2) % 1 > 1e-9 then
                fail("bad size: %s is %dx%d", file, w, ht)
                break
            end
        end
    end
end

for code, key in pairs(TwitchEmotes_emoticons) do
    if not TwitchEmotes_defaultpack[key] then fail("dead code: %s -> %s", code, key) end
    if code:find("[%s,'<>?%-%.!]") then fail("code can never match: %s", code) end
end

for _, group in ipairs(TwitchEmotes_dropdown_options) do
    if #group > 49 then fail("menu group too long: %s (%d)", group[1], #group - 1) end
    for i = 2, #group do
        if not TwitchEmotes_defaultpack[TwitchEmotes_emoticons[group[i]]] or not TwitchEmotes_defaultpack[group[i]] then
            fail("broken menu entry: %s / %s", group[1], group[i])
        end
    end
end

local stills = {}
for _, path in pairs(TwitchEmotes_defaultpack) do stills[path:match("^(.-%.tga)")] = true end
for path, anim in pairs(TwitchEmotes_animations) do
    local name = path:match("[^\\]+$")
    local w, height = blpSize("TwitchEmotes/Emotes/Animated/" .. name)
    if not stills[path] then fail("animation without emote: %s", path) end
    if not w then
        fail("missing strip: %s", name)
    elseif w ~= 32 or height ~= anim.height or anim.frames * 32 > anim.height then
        fail("strip does not match its entry: %s", name)
    end
end

print(errors == 0 and "OK" or errors .. " error(s)")
os.exit(errors == 0)
