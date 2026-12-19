local VH = _G.VoidHub
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule

local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption

local runExternalScript = Utils.runExternalScript

local NexOs_COMPAT_RAW_BASE = "https://raw.githubusercontent.com/Nexusstudios-s/NEXOS-main/main/CompatibleScripts/"

local function loadCompatibleOrRemote(name, fileName, fallbackUrl)
    local loaded = false
    if isfile and readfile and loadstring then
        local candidates = {
            "CompatibleScripts/" .. fileName,
            "NexOs/CompatibleScripts/" .. fileName,
            "NexOsCLASSIC/CompatibleScripts/" .. fileName,
            fileName
        }
        if fileName == "OutfitCopier.lua" then
            candidates[1], candidates[2] = candidates[2], candidates[1]
        end
        for _, path in ipairs(candidates) do
            if isfile(path) then
                local code = readfile(path)
                if code and #code > 50 then
                    local fn, parseErr = loadstring(code, path)
                    if fn then
                        loaded = true
                        task.spawn(function()
                            local ok, err = pcall(fn)
                            if ok then
                                notify("Loaded " .. name .. "!", Color3.fromRGB(50, 195, 75))
                            else
                                warn("[NexOs Fun] " .. path .. ": " .. tostring(err))
                                notify(name .. " failed to open. Check the console.", Color3.fromRGB(218, 38, 38))
                            end
                        end)
                        break
                    else
                        warn("[NexOs Fun] Error parsing " .. path .. ": " .. tostring(parseErr))
                    end
                end
            end
        end
    end
    if not loaded then
        local primaryUrl = NexOs_COMPAT_RAW_BASE .. fileName
        notify("Loading script: " .. name .. "...", Color3.fromRGB(218, 170, 42))
        task.spawn(function()
            local urls = { primaryUrl .. "?t=" .. tostring(os.time()) }
            if fallbackUrl and fallbackUrl ~= "" then
                table.insert(urls, fallbackUrl)
            end
            for _, u in ipairs(urls) do
                local okHttp, body = pcall(function() return game:HttpGet(u) end)
                if okHttp and type(body) == "string" and #body > 50 then
                    local fn = loadstring(body, fileName)
                    if fn then
                        local okRun, runErr = pcall(fn)
                        if okRun then
                            notify("Loaded " .. name .. " successfully!", Color3.fromRGB(50, 195, 75))
                            return
                        else
                            warn("[NexOs Fun] Runtime error in " .. name .. ": " .. tostring(runErr))
                        end
                    end
                end
            end
            notify("Failed to load " .. name .. "!", Color3.fromRGB(218, 38, 38))
        end)
    end
end

local S = VH.State.S
local saveConfig = VH.Config.saveConfig

local funBindUpdaters = {}
UI.syncFunBindButtons = function()
    for _, fn in ipairs(funBindUpdaters) do
        pcall(fn)
    end
end

local function simulateVirtualKey(keyEnum)
    if not keyEnum or keyEnum == Enum.KeyCode.Unknown then return end
    local okVim, vim = pcall(function() return game:GetService("VirtualInputManager") end)
    if okVim and vim then
        pcall(function()
            vim:SendKeyEvent(true, keyEnum, false, game)
            task.delay(0.05, function()
                pcall(function() vim:SendKeyEvent(false, keyEnum, false, game) end)
            end)
        end)
    end
end

VH.State.triggerEmoteHubKey = function()
    simulateVirtualKey(S.EmoteHubKey or Enum.KeyCode.Comma)
end
VH.State.triggerAnimPickerKey = function()
    simulateVirtualKey(S.AnimPickerKey or Enum.KeyCode.Comma)
end

local function shortcut(drawer, label, key)
    local opt = UI.addKeybindOption(drawer, label, S[key] or Enum.KeyCode.Comma, function(value)
        S[key] = value
        saveConfig()
        if UI.syncCustomBindDisplay then UI.syncCustomBindDisplay(label, value) end
    end)
    table.insert(funBindUpdaters, function() opt.SetKey(S[key]) end)
end

registerModule("Misc", "Fun", 720, 50, false, false, nil, function(drawer)
    table.clear(funBindUpdaters)
    addInfoRowOption(drawer, "Fun & Vanity", "Original Scripts")

    addButtonOption(drawer, "Load FE Emotes", function()
        loadCompatibleOrRemote("FE Emotes", "FeEmotes.lua", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/FeEmotes.lua")
    end)
    shortcut(drawer, "FE Emotes Hub", "EmoteHubKey")

    addButtonOption(drawer, "Load AnimPicker", function()
        loadCompatibleOrRemote("AnimPicker", "AnimationPicker.lua", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/AnimationPicker.lua")
    end)
    shortcut(drawer, "AnimPicker Menu", "AnimPickerKey")

    addButtonOption(drawer, "Load Gamepass Bypass", function()
        loadCompatibleOrRemote("Gamepass Bypass", "gamepassbypass.lua", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/gamepassbypass.lua")
    end)

    addButtonOption(drawer, "Load Coordinate UI", function()
        loadCompatibleOrRemote("Coordinate UI", "CoordinateUI.lua", "https://raw.githubusercontent.com/VenezzaX/Usefulthings/refs/heads/main/CoordinateUI.lua")
    end)

    addButtonOption(drawer, "Load Outfit Copier", function()
        loadCompatibleOrRemote("Outfit Copier", "OutfitCopier.lua", "https://raw.githubusercontent.com/MizunoSync/CAGOutfitIDManager/refs/heads/main/pib.lua")
    end)
end, true, 340, 302)
