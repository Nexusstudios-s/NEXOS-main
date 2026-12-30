local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local moduleButtons = UI.moduleButtons

local flyOn = Utils.flyOn
local flyOff = Utils.flyOff

local registerModule = UI.registerModule

local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

registerModule("Movement", "Fly Mode", 300, 50, true, S.Fly, function(v)
    S.Fly = v
    if v then
        if S.DriftActive then
            local dMod = moduleButtons and moduleButtons["Drift"]
            if dMod and dMod.SetActive and dMod.IsActive and dMod.IsActive() then
                dMod.SetActive(false)
            else
                S.DriftActive = false
            end
        end
        if S.FlyBypass then
            S.FlyBypass = false
            local mod = moduleButtons and moduleButtons["Fly Bypass"]
            if mod and mod.SetActive then
                mod.SetActive(false)
            elseif VH.FlyBypassCleanup then
                pcall(VH.FlyBypassCleanup)
            end
        end
        flyOn()
    else
        flyOff()
    end
    saveConfig()
end, function(drawer)
    if UI.addDropdownOption and Utils.FlightAnimSetNames then
        local names = Utils.FlightAnimSetNames
        local idx = table.find(names, S.FlightAnimSet or "Flight Pack") or 1
        UI.addDropdownOption(drawer, "Flight Animation", names, idx, function(_, opt)
            if type(opt) == "string" and table.find(names, opt) then
                S.FlightAnimSet = opt
                if Utils.stopFlightAnimation then Utils.stopFlightAnimation() end
                saveConfig()
            end
        end)
    end
    UI.addToggleOption(drawer, "Mortal atras al despegar", S.FlyBackflip ~= false, function(v) S.FlyBackflip = v; saveConfig() end)
    addSliderOption(drawer, "Speed multiplier", 10, 300, S.FlySpeed, function(v) S.FlySpeed = v; saveConfig() end)
    UI.addToggleOption(drawer, "Carry Vehicles (sit in a car + Fly = it flies; G grabs free cars)", S.FlyCarryVehicle == true, function(v)
        S.FlyCarryVehicle = v
        if not v and Utils.releaseFlyVehicleCarry then pcall(Utils.releaseFlyVehicleCarry) end
        saveConfig()
    end)
    addSliderOption(drawer, "Carry Grab Range (studs)", 8, 25, S.FlyCarryReach or 14, function(v) S.FlyCarryReach = v; saveConfig() end)
end, false)