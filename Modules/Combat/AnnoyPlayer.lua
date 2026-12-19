local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = Services.Players
local getHRP = Utils.getHRP
local notify = Utils.notify
local registerModule = UI.registerModule
local addTextboxOption = UI.addTextboxOption
local addSliderOption = UI.addSliderOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local annoyThread = nil
local targetInfoRow = nil

local function stopAnnoy()
    S.AnnoyActive = false
    if annoyThread then
        pcall(task.cancel, annoyThread)
        annoyThread = nil
    end
    if targetInfoRow then targetInfoRow:SetValue("Idle") end
end

local function startAnnoy()
    stopAnnoy()
    local target = Utils.findPlayer(S.AnnoyTargetName or "", true)
    if not target then
        notify("Annoy: No valid player target found!", Color3.fromRGB(218, 38, 38))
        S.AnnoyActive = false
        local mod = UI.moduleButtons["Annoy"]
        if mod then mod.SetActive(false) end
        return
    end

    S.AnnoyActive = true
    if targetInfoRow then targetInfoRow:SetValue(target.DisplayName) end
    notify("Annoying " .. target.DisplayName .. "!", Color3.fromRGB(50, 195, 75))

    annoyThread = task.spawn(function()
        math.randomseed(tick())
        while S.AnnoyActive and State.uiRunning do
            if not target or target.Parent ~= Players then
                break
            end
            local tChar = target.Character
            local tRoot = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Torso") or tChar.PrimaryPart)
            local myRoot = getHRP()
            if tRoot and myRoot then
                local r = math.max(1, math.floor(S.AnnoyRadius or 3))
                myRoot.CFrame = CFrame.new(tRoot.Position + Vector3.new(math.random(-r, r), math.random(0, 2), math.random(-r, r)))
            end
            task.wait(math.clamp((S.AnnoyInterval or 0.05), 0.02, 0.5))
        end
        if S.AnnoyActive then
            S.AnnoyActive = false
            local mod = UI.moduleButtons["Annoy"]
            if mod then mod.SetActive(false) end
        end
        if targetInfoRow then targetInfoRow:SetValue("Idle") end
    end)
end

Utils.registerCleanup("AnnoyPlayer", stopAnnoy)

registerModule("Combat", "Annoy", 20, 50, true, S.AnnoyActive, function(v)
    if v then
        startAnnoy()
    else
        stopAnnoy()
    end
    saveConfig()
end, function(drawer)
    targetInfoRow = addInfoRowOption(drawer, "Current Target", "Idle")
    addTextboxOption(drawer, "Target Player (Blank = Closest)", S.AnnoyTargetName or "", function(txt)
        S.AnnoyTargetName = txt or ""
        saveConfig()
        if S.AnnoyActive then startAnnoy() end
    end)
    addSliderOption(drawer, "Offset Radius (studs)", 1, 10, S.AnnoyRadius or 3, function(v)
        S.AnnoyRadius = v
        saveConfig()
    end)
    addSliderOption(drawer, "Step Delay (ms)", 20, 300, math.round((S.AnnoyInterval or 0.05) * 1000), function(v)
        S.AnnoyInterval = v / 1000
        saveConfig()
    end)
end, false)
