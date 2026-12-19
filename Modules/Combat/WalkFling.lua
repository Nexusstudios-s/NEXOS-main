local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local moduleButtons = UI.moduleButtons

local getChar = Utils.getChar
local getHRP = Utils.getHRP
local getHum = Utils.getHum
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addKeybindOption = UI.addKeybindOption

local saveConfig = VH.Config.saveConfig

local function cleanupWalkFling()
    local char = getChar and getChar()
    if char then
        for _, desc in ipairs(char:GetDescendants()) do
            if desc.Name == "_nexosWalkFlingGyro" then
                pcall(function() desc:Destroy() end)
            end
        end
    end

    local hrp = getHRP()
    if hrp then
        local g = hrp:FindFirstChild("_nexosWalkFlingGyro")
        if g then pcall(function() g:Destroy() end) end
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end

    local hum = getHum()
    if hum then
        local restoreSpeed = State.walkFlingPreviousSpeed or (S.ForceWalkSpeed and S.WalkSpeed) or State.gameDefaultSpeed or 16
        if not S.ForceWalkSpeed and not S.TallAnim and not S.DriftActive then
            pcall(function() hum.WalkSpeed = restoreSpeed end)
        elseif S.ForceWalkSpeed then
            pcall(function() hum.WalkSpeed = S.WalkSpeed end)
        end
    end
    State.walkFlingPreviousSpeed = nil
end

Utils.stopWalkFling = cleanupWalkFling
Utils.registerCleanup("WalkFling", function()
    S.WalkFling = false
    cleanupWalkFling()
end)

registerModule("Combat", "Walk Fling", 20, 50, true, S.WalkFling, function(v)
    S.WalkFling = v
    if v then
        S.FlingActive = false
        S.FlingAllActive = false
        S.FlingTarget = nil
        local modPlayer = moduleButtons and moduleButtons["Fling Player"]
        if modPlayer and modPlayer.SetActive then modPlayer.SetActive(false) end
        local modAll = moduleButtons and moduleButtons["Fling All"]
        if modAll and modAll.SetActive then modAll.SetActive(false) end

        if S.DriftActive then
            local modDrift = moduleButtons and moduleButtons["Drift"]
            if modDrift and modDrift.SetActive then
                modDrift.SetActive(false)
            else
                S.DriftActive = false
            end
        end

        local hrp = getHRP()
        if hrp then
            local g = hrp:FindFirstChild("_nexosWalkFlingGyro")
            if g then pcall(function() g:Destroy() end) end
            pcall(function() hrp.AssemblyAngularVelocity = Vector3.zero end)
        end

        local hum = getHum()
        if hum then
            local targetSpeed = S.WalkFlingSpeed or 32
            if not State.walkFlingPreviousSpeed and not S.ForceWalkSpeed and not S.TallAnim and not S.SprintEnabled and not S.BHop and not S.DriftActive and hum.WalkSpeed > 0 then
                State.walkFlingPreviousSpeed = hum.WalkSpeed
            end
            if not S.ForceWalkSpeed and not S.TallAnim then
                pcall(function() hum.WalkSpeed = targetSpeed end)
            end
        end
    else
        cleanupWalkFling()
    end
    saveConfig()
end, function(drawer)
    addKeybindOption(drawer, "Walk Fling Bind", S.WalkFlingKey or Enum.KeyCode.Unknown, function(k)
        S.WalkFlingKey = k
        saveConfig()
    end)
    addSliderOption(drawer, "WalkFling Speed", 16, 250, S.WalkFlingSpeed or 32, function(v)
        S.WalkFlingSpeed = v
        if S.WalkFling and not S.ForceWalkSpeed and not S.TallAnim then
            local hum = getHum()
            if hum then pcall(function() hum.WalkSpeed = v end) end
        end
        saveConfig()
    end, 32)
    addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
        S.FlingNoclip = v
        saveConfig()
    end)
end, false)
