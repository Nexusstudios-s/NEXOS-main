local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local previewName, previewDetail
local function preview()
    if not previewName or not previewName.Parent then return end
    local tag = S.CustomNametagText
    previewName.Text = (tag and tag ~= "" and tag or "WeAreSkidding") .. (S.NametagShowBadge ~= false and "  ✓" or "")
    previewName.TextColor3 = Utils.nametagColor(S.NametagColorStyle)
    previewName.TextSize = math.clamp(math.round((S.NametagTextSize or 22) * 0.72), 10, 22)
    local subtitle = S.CustomNametagSubText or ""
    local hum = S.NametagShowHealth and Utils.getHum()
    if hum then subtitle ..= (subtitle ~= "" and "  /  " or "") .. string.format("%.0f HP", hum.Health) end
    previewDetail.Text = subtitle
    previewName.Position = UDim2.fromOffset(5, subtitle == "" and 13 or 5)
end
local function updateLocalNametag()
    preview()
    Utils.updateLocalNametag()
end
local registerModule = UI.registerModule

local addToggleOption = UI.addToggleOption
local addTextboxOption = UI.addTextboxOption
local addDropdownOption = UI.addDropdownOption
local addSliderOption = UI.addSliderOption
local addButtonOption = UI.addButtonOption

local saveConfig = VH.Config.saveConfig
local notify = Utils.notify

local colorStyles = {
    "NexOs Theme",
    "Rainbow / Chroma",
    "Gold Luxury",
    "Neon Crimson",
    "Cyan Neon",
    "Emerald Neon",
    "Pure White"
}

registerModule("Player", "Nametag Customizer", 160, 50, true, S.CustomNametag, function(v)
    S.CustomNametag = v
    updateLocalNametag()
    saveConfig()
end, function(drawer)
    local card = UI.addCustomFrameOption(drawer, 52)
    card.BackgroundColor3 = UI.PALETTE.BgElevated
    card.BackgroundTransparency = 0.2
    previewName = Instance.new("TextLabel")
    previewName.Size = UDim2.new(1, -10, 0, 26)
    previewName.BackgroundTransparency = 1
    previewName.Font = Enum.Font.GothamBold
    previewName.TextTruncate = Enum.TextTruncate.AtEnd
    previewName.Parent = card
    previewDetail = previewName:Clone()
    previewDetail.TextSize = 10
    previewDetail.Size = UDim2.new(1, -10, 0, 16)
    previewDetail.Position = UDim2.fromOffset(5, 30)
    previewDetail.TextColor3 = UI.PALETTE.TextMuted
    previewDetail.Parent = card
    preview()
    drawer:GetPropertyChangedSignal("Visible"):Connect(function()
        if drawer.Visible then preview() end
    end)
    UI.addSectionHeader(drawer, "Identity")
    addTextboxOption(drawer, "Custom Nametag Name", "WeAreSkidding", function(txt)
        S.CustomNametagText = txt
        updateLocalNametag()
        saveConfig()
    end, S.CustomNametagText or "")

    addTextboxOption(drawer, "Custom Subtitle / Tag", "[NexOs]", function(txt)
        S.CustomNametagSubText = txt
        updateLocalNametag()
        saveConfig()
    end, S.CustomNametagSubText or "")

    UI.addSectionHeader(drawer, "Appearance")
    local curStyleIdx = table.find(colorStyles, S.NametagColorStyle) or 1
    addDropdownOption(drawer, "Nametag Color Style", colorStyles, curStyleIdx, function(idx, opt)
        S.NametagColorStyle = opt
        updateLocalNametag()
        saveConfig()
    end)

    addToggleOption(drawer, "Show Verified Badge Icon", S.NametagShowBadge ~= false, function(v)
        S.NametagShowBadge = v
        updateLocalNametag()
        saveConfig()
    end)

    addToggleOption(drawer, "Show Live Health in Nametag", S.NametagShowHealth or false, function(v)
        S.NametagShowHealth = v
        updateLocalNametag()
        saveConfig()
    end)

    addSliderOption(drawer, "Height Offset (Studs x10)", 15, 60, S.NametagOffsetY or 25, function(v)
        S.NametagOffsetY = v
        updateLocalNametag()
        saveConfig()
    end)

    addSliderOption(drawer, "Nametag Font Size", 14, 34, S.NametagTextSize or 22, function(v)
        S.NametagTextSize = v
        updateLocalNametag()
        saveConfig()
    end)

    UI.addSectionHeader(drawer, "Visibility")
    addToggleOption(drawer, "Hide Default Roblox Nametag", S.HideDefaultNametag or false, function(v)
        S.HideDefaultNametag = v
        updateLocalNametag()
        saveConfig()
    end)

    addToggleOption(drawer, "Hide Other Players Nametags", S.HideNametags, function(v)
        S.HideNametags = v
        saveConfig()
    end)

    addButtonOption(drawer, "Force Refresh Nametag", function()
        updateLocalNametag()
        notify("Nametag refreshed!", Color3.fromRGB(50, 195, 75))
    end)
end, false)
