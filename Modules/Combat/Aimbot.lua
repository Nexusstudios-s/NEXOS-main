local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule

local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addKeybindOption = UI.addKeybindOption

local saveConfig = VH.Config.saveConfig

-- Migracion: versiones anteriores guardaban "M2" (solo apuntaba con el click derecho).
-- Una sola vez se pasa a "Always" para que apunte solo al activarlo.
if S.AimbotHoldModeV2 ~= true then
    if S.AimbotHoldMode ~= "Keyboard" then S.AimbotHoldMode = "Always" end
    S.AimbotHoldModeV2 = true
    saveConfig()
end

-- Team check v2: detector universal de aliados (equipos, colores, atributos).
-- Una sola vez se activa para que el aimbot no apunte a tus aliados por defecto.
if S.AimbotTeamCheckV2 ~= true then
    S.AimbotTeamCheck = true
    S.AimbotTeamCheckV2 = true
    saveConfig()
end

registerModule("Combat", "Aimbot", 20, 50, true, S.AimbotActive, function(v) S.AimbotActive = v; notify("Aimbot " .. (v and "Enabled" or "Disabled"), Color3.fromRGB(50, 195, 75)); saveConfig() end, function(drawer)
    addToggleOption(drawer, "Aimbot Team Check (no apunta a aliados)", S.AimbotTeamCheck, function(v) S.AimbotTeamCheck = v; saveConfig() end)
    addToggleOption(drawer, "Aimbot Ignore Friends", S.AimbotIgnoreFriends, function(v) S.AimbotIgnoreFriends = v; saveConfig() end)
    addToggleOption(drawer, "Target NPCs / Bots", S.AimbotNPCs ~= false, function(v) S.AimbotNPCs = v; saveConfig() end)
    addToggleOption(drawer, "Draw FOV Circle", S.AimbotShowFOV, function(v) S.AimbotShowFOV = v; saveConfig() end)
    addSliderOption(drawer, "FOV Circle Radius", 20, 600, S.AimbotFOV or 220, function(v) S.AimbotFOV = v; saveConfig() end)
    addSliderOption(drawer, "Aimbot Smoothness", 1, 30, S.AimbotSmooth, function(v) S.AimbotSmooth = v; saveConfig() end)
    addToggleOption(drawer, "Wall Visibility Check", S.AimbotVisibility, function(v) S.AimbotVisibility = v; saveConfig() end)
    addDropdownOption(drawer, "Locked Target Part", {"Head", "Torso", "Closest", "Random"}, table.find({"Head", "Torso", "Closest", "Random"}, S.AimbotPart) or 1, function(_, opt) S.AimbotPart = opt; saveConfig() end)
    addDropdownOption(drawer, "Aim Method (Auto = detects what works)", {"Auto", "Mouse", "Camera"}, table.find({"Auto", "Mouse", "Camera"}, S.AimbotMethod or "Auto") or 1, function(_, opt) S.AimbotMethod = opt; saveConfig() end)
    addSliderOption(drawer, "Target Prediction (ms)", 0, 300, S.AimbotPrediction or 0, function(v) S.AimbotPrediction = v; saveConfig() end)
    addToggleOption(drawer, "Sticky Target (less flicker)", S.AimbotSticky ~= false, function(v) S.AimbotSticky = v; saveConfig() end)
    addDropdownOption(drawer, "Aimbot Hold Mode (Always = no click needed)", {"Always", "M2", "Keyboard"}, table.find({"Always", "M2", "Keyboard"}, S.AimbotHoldMode) or 1, function(_, opt) S.AimbotHoldMode = opt; saveConfig() end)
    addToggleOption(drawer, "Aim Debug Overlay (bottom-left)", S.AimbotDebug == true, function(v) S.AimbotDebug = v; saveConfig() end)
    addKeybindOption(drawer, "Aimbot Hold Key", S.AimbotHoldKey, function(k) S.AimbotHoldKey = k; saveConfig() end)
end, false)
