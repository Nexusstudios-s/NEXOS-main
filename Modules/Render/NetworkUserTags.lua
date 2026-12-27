local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI
if State.networkPaused then
    S.NetworkTags = false
    UI.registerModule("Render", "Network User Tags", 440, 50, false, false, function()
        UI.warnNetworkPaused("Network User Tags")
    end)
    return
end

local registerModule = UI.registerModule

local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption
if S.NetworkTagDistance == nil then S.NetworkTagDistance = 2000 end

local saveConfig = VH.Config.saveConfig

registerModule("Render", "Network User Tags", 440, 50, true, S.NetworkTags, function(v)
    S.NetworkTags = v
    if UI.networkUsersHUD then UI.networkUsersHUD.Visible = v and S.ShowNetworkUsersHUD end
    if not v then
        if VH.clearNetworkTags then VH.clearNetworkTags() end
    else
        if VH.forceRefreshNetworkUsers then
            pcall(VH.forceRefreshNetworkUsers)
        elseif VH.runNetworkTagsSync then
            pcall(VH.runNetworkTagsSync)
        end
    end
    if UI.refreshChatPanelUsers then pcall(UI.refreshChatPanelUsers) end
    if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
    saveConfig()
end, function(drawer)
    UI.addSectionHeader(drawer, "Visibility")
    local hudToggle = addToggleOption(drawer, "Users in HUD", S.ShowNetworkUsersHUD, function(v)
        S.ShowNetworkUsersHUD = v
        if UI.networkUsersHUD then UI.networkUsersHUD.Visible = S.NetworkTags and v end
        if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
        saveConfig()
    end)
    local headToggle = addToggleOption(drawer, "Overhead names", S.ShowNetworkHeadTags, function(v)
        S.ShowNetworkHeadTags = v
        if not v then
            for username, bill in pairs(State.networkTagsPool) do
                pcall(function() bill:Destroy() end)
                State.networkTagsPool[username] = nil
            end
        elseif VH.forceRefreshNetworkUsers then
            pcall(VH.forceRefreshNetworkUsers)
        end
        if UI.refreshChatPanelUsers then pcall(UI.refreshChatPanelUsers) end
        if UI.syncNetworkModuleControls then pcall(UI.syncNetworkModuleControls) end
        saveConfig()
    end)
    addSliderOption(drawer, "Tag distance (studs, 5000 = unlimited)", 50, 5000, S.NetworkTagDistance, function(v)
        S.NetworkTagDistance = v
        if VH.applyNetworkTagDistance then pcall(VH.applyNetworkTagDistance) end
        saveConfig()
    end)
    UI._netDrawerHudToggle = hudToggle
    UI._netDrawerHeadToggle = headToggle
end, false)
