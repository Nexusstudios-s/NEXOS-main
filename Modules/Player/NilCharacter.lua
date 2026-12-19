local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Workspace = Services.Workspace
local LP = Services.LP
local notify = Utils.notify
local registerModule = UI.registerModule
local saveConfig = VH.Config.saveConfig

local nilledCharRef, previousParent

local function restoreNilChar()
    S.NilCharActive = false
    local char = nilledCharRef
    if char and char.Parent == nil and LP and (not LP.Character or LP.Character == char) then
        pcall(function() char.Parent = previousParent or Workspace end)
    end
    nilledCharRef, previousParent = nil, nil
end

Utils.registerCleanup("NilCharacter", restoreNilChar)

registerModule("Player", "Nil Character", 160, 50, true, S.NilCharActive, function(v)
    S.NilCharActive = v
    local char = LP and LP.Character
    if v then
        if char and char.Parent then
            nilledCharRef, previousParent = char, char.Parent
            pcall(function() char.Parent = nil end)
            if not char.Parent then
                notify("Character detached", Color3.fromRGB(50, 195, 75))
                saveConfig()
                return
            end
        end
        nilledCharRef, previousParent = nil, nil
        S.NilCharActive = false
        UI.moduleButtons["Nil Character"].SetActive(false)
        notify("Could not detach character", Color3.fromRGB(218, 38, 38))
        return
    else
        local detached, parent = nilledCharRef, previousParent
        restoreNilChar()
        if detached and detached.Parent == parent then
            notify("Character restored", Color3.fromRGB(241, 196, 15))
        end
    end
    saveConfig()
end)
