local Players = game:GetService("Players")
local AvatarEditorService = game:GetService("AvatarEditorService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local FILE_NAME = "saved_outfit_data.json"
local MAP_LINK = "https://www.roblox.com/games/12104187655/Untitled-Catalog-Avatar-Creator"

local VH = _G.VoidHub or (getgenv and getgenv().VoidHub) or (shared and shared.VoidHub)
local OUI = {
	running = true,
	targets = {},
	accentButtons = {},


	assetCache = nil,
	currentRenderedIDs = {},
	minimized = false,
	expandedSize = UDim2.new(0, 444, 0, 616),
	CARBON_URL = "https://i.imgur.com/y7SdbnI.png",
	CARBON_PATHS = {
		"NexOs_Assets/carbon_bg.png",
		"NexOs/NexOs_Assets/carbon_bg.png",
		"NexOsCLASSIC/NexOs_Assets/carbon_bg.png",
		"carbon_bg.png",
	},
	ICONS = {

		search = "rbxassetid://10734943674",
		globe = "rbxassetid://10723404337",
		users = "rbxassetid://10747373426",
		copy = "rbxassetid://10709812159",
		save = "rbxassetid://10734941499",
		link = "rbxassetid://10723434711",
		sparkles = "rbxassetid://10734965702",
	},
}

local isClassic = false
if VH and VH.UI then
	if (VH.State and VH.State.S and VH.State.S.ThemeColor == "Studio Classic") or (_G.NexOs_ScreenGui and _G.NexOs_ScreenGui:FindFirstChild("StudioTopRibbon")) then
		isClassic = true
	end
end

local Theme
if not isClassic then
	local curAccent = (VH and VH.State and VH.State.currentThemeColor)
		or (VH and VH.UI and VH.UI.themeColors and (VH.UI.themeColors["Galaxy"] or VH.UI.themeColors["Red"]))
		or Color3.fromRGB(128, 90, 245)
	Theme = {
		isModern     = true,
		windowBg     = Color3.fromRGB(8, 9, 13),
		headerBg     = Color3.fromRGB(13, 14, 21),
		surfaceBg    = Color3.fromRGB(14, 15, 22),
		inputBg      = Color3.fromRGB(10, 11, 16),
		listBg       = Color3.fromRGB(9, 10, 14),
		cardBg       = Color3.fromRGB(17, 18, 26),
		cardHover    = Color3.fromRGB(25, 27, 38),
		border       = Color3.fromRGB(40, 42, 56),


		accent       = curAccent,

		green        = Color3.fromRGB(46, 204, 113),
		greenDark    = Color3.fromRGB(28, 155, 86),
		red          = Color3.fromRGB(218, 58, 68),
		btnBg        = Color3.fromRGB(24, 26, 36),
		text         = Color3.fromRGB(244, 246, 252),
		textMuted    = Color3.fromRGB(162, 168, 184),
		textDim      = Color3.fromRGB(115, 120, 136),
		font         = Enum.Font.Gotham,
		fontBold     = Enum.Font.GothamBold,
		fontSemibold = Enum.Font.GothamMedium,
	}
else
	Theme = {
		isModern     = false,
		windowBg     = Color3.fromRGB(37, 37, 38),
		headerBg     = Color3.fromRGB(45, 45, 48),
		surfaceBg    = Color3.fromRGB(42, 42, 46),
		inputBg      = Color3.fromRGB(26, 26, 28),
		listBg       = Color3.fromRGB(32, 32, 34),
		cardBg       = Color3.fromRGB(44, 44, 48),
		cardHover    = Color3.fromRGB(56, 56, 62),
		border       = Color3.fromRGB(20, 20, 22),


		accent       = Color3.fromRGB(0, 122, 204),

		green        = Color3.fromRGB(76, 175, 80),
		greenDark    = Color3.fromRGB(56, 142, 60),
		red          = Color3.fromRGB(215, 60, 60),
		btnBg        = Color3.fromRGB(50, 50, 54),
		text         = Color3.fromRGB(228, 228, 232),
		textMuted    = Color3.fromRGB(160, 160, 165),
		textDim      = Color3.fromRGB(115, 115, 120),
		font         = Enum.Font.SourceSans,
		fontBold     = Enum.Font.SourceSansBold,
		fontSemibold = Enum.Font.SourceSansSemibold,
	}
end

local guiParent = (gethui and gethui()) or (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")
for _, staleName in ipairs({ "AvatarItemsHUD", "NexOs_OutfitAtelierHUD" }) do
	local old = guiParent:FindFirstChild(staleName)
	if old then pcall(function() old:Destroy() end) end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NexOs_OutfitAtelierHUD"
ScreenGui.ResetOnSpawn = false
local overlay = _G.NexOs_ScreenGui or guiParent:FindFirstChild("MeteorRobloxGUI")
if overlay and overlay:IsA("ScreenGui") then
    ScreenGui.DisplayOrder = math.min(2147483647, overlay.DisplayOrder + 1)
end
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent
ScreenGui.Destroying:Connect(function() OUI.running = false end)

function OUI.getCarbonAsset()
	if OUI.assetCache then return OUI.assetCache end
	if getcustomasset and isfile and readfile then
		for _, p in ipairs(OUI.CARBON_PATHS) do
			local ok, ex = pcall(isfile, p)
			if ok and ex then
				local okA, uri = pcall(getcustomasset, p)
				if okA and uri then OUI.assetCache = uri; return uri end
			end
		end
	end
	if writefile and getcustomasset and game.HttpGet then
		local ok, raw = pcall(function() return game:HttpGet(OUI.CARBON_URL, true) end)
		if ok and raw and #raw > 200 then
			pcall(function() if makefolder and not isfolder("NexOs_Assets") then makefolder("NexOs_Assets") end end)
			pcall(writefile, "NexOs_Assets/carbon_bg.png", raw)
			local okA, uri = pcall(getcustomasset, "NexOs_Assets/carbon_bg.png")
			if okA and uri then OUI.assetCache = uri; return uri end
		end
	end
	return nil
end

-- Only update text when the outline style or its actual accent changes.
OUI.outlineLabels = setmetatable({}, { __mode = "k" })
function OUI.refreshOutlines(settings)
    local mode = (settings and settings.UITextOutlineMode) or "Black Outline"
    if mode == OUI.lastOutline and mode ~= "Match Theme" and mode ~= "Match Menu Theme" then return end
    OUI.lastOutline = mode
    for label in pairs(OUI.outlineLabels) do
        if label.Parent then OUI.applyOutline(label) end
    end
end

function OUI.applyOutline(obj)
    if obj and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) and VH and VH.UI and VH.UI.setTextFont then
        VH.UI.setTextFont(obj, VH.State and VH.State.S and VH.State.S.UIFont)
    end
    if obj and (obj:IsA("TextLabel") or obj:IsA("TextButton")) then OUI.outlineLabels[obj] = true end
	if not Theme.isModern or not obj or (not obj:IsA("TextLabel") and not obj:IsA("TextButton")) then return end
	local curS = VH and VH.State and VH.State.S
	local mode = (curS and curS.UITextOutlineMode) or "Black Outline"
	pcall(function()
		if mode == "None" or mode == "None (No Outline)" then
			obj.TextStrokeTransparency = 1
		elseif mode == "Match Theme" or mode == "Match Menu Theme" then
			obj.TextStrokeColor3 = Theme.accent
			obj.TextStrokeTransparency = 0.45
		else
			obj.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			obj.TextStrokeTransparency = 0.28
		end
	end)
end

if Theme.isModern then
	ScreenGui.DescendantAdded:Connect(OUI.applyOutline)
end

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = OUI.expandedSize
MainFrame.Position = UDim2.new(0.5, -222, 0.5, -308)
MainFrame.BackgroundColor3 = Theme.windowBg
MainFrame.BorderSizePixel = Theme.isModern and 0 or 1
MainFrame.BorderColor3 = Theme.border
MainFrame.Active = true
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui
if VH and VH.UI and VH.UI.capturePanel then VH.UI.capturePanel(MainFrame) end

if Theme.isModern then
	Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 4)
	local outerStroke = Instance.new("UIStroke", MainFrame)
    outerStroke.Color = Theme.border
    outerStroke.Thickness = 1
    outerStroke.Transparency = 0.35
    for i=1,2 do
        local edge = Instance.new("Frame")
        edge.Name = i==1 and "SharpEdgeH" or "SharpEdgeV"
        edge.Size = UDim2.fromOffset(i==1 and 12 or 2, i==1 and 2 or 12)
        edge.Position = UDim2.new(1,i==1 and -12 or -2,1,i==1 and -2 or -12)
        edge.BackgroundColor3 = Theme.text
        edge.BorderSizePixel = 0
        edge.ZIndex = 12
        edge.Parent = MainFrame
    end

	local carbonImg = Instance.new("ImageLabel")
	carbonImg.Name = "CarbonBg"
	carbonImg.Size = UDim2.new(1, 0, 1, -48)
	carbonImg.Position = UDim2.new(0, 0, 0, 48)
	carbonImg.BackgroundTransparency = 1
	carbonImg.BorderSizePixel = 0
	carbonImg.ScaleType = Enum.ScaleType.Crop
	carbonImg.ImageColor3 = Color3.fromRGB(255, 255, 255)
	carbonImg.ImageTransparency = 0.04
	carbonImg.Visible = false
	carbonImg.ZIndex = 1
	carbonImg.Parent = MainFrame
	Instance.new("UICorner", carbonImg).CornerRadius = UDim.new(0, 4)
	table.insert(OUI.targets, { img = carbonImg, classic = 0.04, glass = 0.24 })
	task.spawn(function()
		local uri = OUI.getCarbonAsset()
		if uri and carbonImg and carbonImg.Parent then
			carbonImg.Image = uri
			local sNow = VH and VH.State and VH.State.S
			local isGlass = sNow and sNow.UITransparencyMode == "See-Through"
			carbonImg.Visible = (not sNow) or (sNow.PanelCarbonBg ~= false)
			carbonImg.ImageTransparency = isGlass and 0.24 or 0.04
		end
	end)
end

-- Header bar (draggable)
local HeaderBar = Instance.new("Frame")
HeaderBar.Name = "HeaderBar"
HeaderBar.Size = UDim2.new(1, 0, 0, 48)
HeaderBar.BackgroundColor3 = Theme.headerBg
HeaderBar.BorderSizePixel = Theme.isModern and 0 or 1
HeaderBar.BorderColor3 = Theme.border
HeaderBar.ZIndex = 3
HeaderBar.Parent = MainFrame
if Theme.isModern and VH and VH.UI and VH.UI.attachGalaxyTarget then
    VH.UI.attachGalaxyTarget(HeaderBar, 7, 1, 2)
end
-- Keep Atelier independent of the loader's Design version.
local fit = Instance.new("UIScale", MainFrame)
local function fitAtelier()
    local view = ScreenGui.AbsoluteSize
    if view.X < 32 or view.Y < 32 then return end
    local scale = math.min(1, (view.X - 24) / 444, (view.Y - 24) / 616)
    fit.Scale = scale
    MainFrame.Position = UDim2.new(0.5, -222 * scale, 0.5, -308 * scale)
end
ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitAtelier)
fitAtelier()
if Theme.isModern then
	Instance.new("UICorner", HeaderBar).CornerRadius = UDim.new(0, 4)
	local hbFill = Instance.new("Frame")
	hbFill.Size = UDim2.new(1, 0, 0, 10); hbFill.Position = UDim2.new(0, 0, 1, -10)
	hbFill.BackgroundColor3 = Theme.headerBg; hbFill.BorderSizePixel = 0; hbFill.ZIndex = 3; hbFill.Parent = HeaderBar
	local hbDivider = Instance.new("Frame")
	hbDivider.Size = UDim2.new(1, 0, 0, 1); hbDivider.Position = UDim2.new(0, 0, 1, -1)
	OUI.trim = hbDivider; hbDivider.BackgroundColor3 = Theme.accent; hbDivider.BackgroundTransparency = 0.28; hbDivider.BorderSizePixel = 0; hbDivider.ZIndex = 4; hbDivider.Parent = HeaderBar
end

-- Standalone copies can run without the NexOs UI module.
local function bindPointer(handle, service, begin, move, finish)
    local owner, motion, release, blur
    local function stop(cancelled)
        if not owner then return end
        owner = nil
        motion:Disconnect()
        release:Disconnect()
        blur:Disconnect()
        if finish then finish(cancelled) end
    end
    handle.Destroying:Connect(function() stop(true) end)
    handle.InputBegan:Connect(function(input)
        local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
        if owner or (not mouse and input.UserInputType ~= Enum.UserInputType.Touch) then return end
        owner = input
        local origin = input.Position
        motion = service.InputChanged:Connect(function(nextInput)
            if owner ~= input then return end
            if (mouse and nextInput.UserInputType == Enum.UserInputType.MouseMovement)
                or (not mouse and nextInput == input) then
                move(nextInput, nextInput.Position - origin)
            end
        end)
        release = service.InputEnded:Connect(function(ended)
            if owner == input and (ended == input or (mouse and ended.UserInputType == input.UserInputType)) then
                stop(ended.UserInputState == Enum.UserInputState.Cancel)
            end
        end)
        blur = service.WindowFocusReleased:Connect(function() stop(true) end)
        begin(input)
    end)
end

do
    local startPosition
    bindPointer(HeaderBar, UserInputService, function()
        startPosition = MainFrame.Position
    end, function(_, delta)
        MainFrame.Position = startPosition + UDim2.fromOffset(delta.X, delta.Y)
    end)
end

local CrestBadge = Instance.new("Frame")
CrestBadge.Size = UDim2.new(0, 30, 0, 30)
CrestBadge.Position = UDim2.new(0, 12, 0.5, -15)
CrestBadge.BackgroundColor3 = Theme.surfaceBg
CrestBadge.BorderSizePixel = 0
CrestBadge.ZIndex = 4
CrestBadge.Parent = HeaderBar
Instance.new("UICorner", CrestBadge).CornerRadius = UDim.new(0, 4)
do
	local cs = Instance.new("UIStroke", CrestBadge)
	cs.Color = Theme.border
	cs.Thickness = 1.1
	cs.Transparency = 0.25
end
local CrestIcon = Instance.new("ImageLabel")
CrestIcon.Size = UDim2.new(0, 16, 0, 16)
CrestIcon.Position = UDim2.new(0.5, -8, 0.5, -8)
CrestIcon.BackgroundTransparency = 1
CrestIcon.Image = OUI.ICONS.users
CrestIcon.ImageColor3 = Theme.accent
CrestIcon.ScaleType = Enum.ScaleType.Fit
CrestIcon.ZIndex = 5
CrestIcon.Parent = CrestBadge

local HeaderTitle = Instance.new("TextLabel")
HeaderTitle.Size = UDim2.new(1, -120, 0, 18)
HeaderTitle.Position = UDim2.new(0, 50, 0, 7)
HeaderTitle.BackgroundTransparency = 1
HeaderTitle.Text = "Outfit Inspector"
HeaderTitle.TextColor3 = Theme.text
HeaderTitle.Font = Theme.fontBold
HeaderTitle.TextSize = 13
HeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
HeaderTitle.TextTruncate = Enum.TextTruncate.AtEnd
HeaderTitle.ZIndex = 4
HeaderTitle.Parent = HeaderBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -120, 0, 14)
Title.Position = UDim2.new(0, 50, 0, 25)
Title.BackgroundTransparency = 1
Title.Text = "Loading outfit…"
Title.TextColor3 = Theme.textMuted
Title.Font = Theme.fontSemibold
Title.TextSize = 10.5
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.TextTruncate = Enum.TextTruncate.AtEnd
Title.ZIndex = 4
Title.Parent = HeaderBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 24)
MinBtn.Position = UDim2.new(1, -64, 0.5, -12)
MinBtn.BackgroundColor3 = Theme.btnBg
MinBtn.BorderSizePixel = 0
MinBtn.Text = "-"
MinBtn.TextColor3 = Theme.textMuted
MinBtn.TextSize = 12
MinBtn.Font = Theme.fontBold
MinBtn.AutoButtonColor = false
MinBtn.ZIndex = 5
MinBtn.Parent = HeaderBar
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 4)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 24)
CloseBtn.Position = UDim2.new(1, -32, 0.5, -12)
CloseBtn.BackgroundColor3 = Theme.btnBg
CloseBtn.BorderSizePixel = 0
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Theme.red
CloseBtn.TextSize = 12
CloseBtn.Font = Theme.fontBold
CloseBtn.AutoButtonColor = false
CloseBtn.ZIndex = 5
CloseBtn.Parent = HeaderBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 4)
CloseBtn.MouseEnter:Connect(function() CloseBtn.BackgroundColor3 = Theme.red; CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255) end)
CloseBtn.MouseLeave:Connect(function() CloseBtn.BackgroundColor3 = Theme.btnBg; CloseBtn.TextColor3 = Theme.red end)

local BodyWrap = Instance.new("Frame")
BodyWrap.Size = UDim2.new(1, 0, 1, -48)
BodyWrap.Position = UDim2.new(0, 0, 0, 48)
BodyWrap.BackgroundTransparency = 1
BodyWrap.ZIndex = 2
BodyWrap.Parent = MainFrame

-- Outfit summary
local SummaryCard = Instance.new("Frame")
SummaryCard.Size = UDim2.new(1, -24, 0, 74)
SummaryCard.Position = UDim2.new(0, 12, 0, 10)
SummaryCard.BackgroundColor3 = Theme.surfaceBg
SummaryCard.BackgroundTransparency = Theme.isModern and 0.24 or 0
SummaryCard.BorderSizePixel = 0
SummaryCard.ZIndex = 3
SummaryCard.Parent = BodyWrap
Instance.new("UICorner", SummaryCard).CornerRadius = UDim.new(0, 4)
do
	local st = Instance.new("UIStroke", SummaryCard)
	st.Color = Theme.border
	st.Thickness = 1
end

local PortraitRing = Instance.new("Frame")
PortraitRing.Size = UDim2.new(0, 54, 0, 54)
PortraitRing.Position = UDim2.new(0, 10, 0.5, -27)
PortraitRing.BackgroundColor3 = Theme.inputBg
PortraitRing.BorderSizePixel = 0
PortraitRing.ZIndex = 4
PortraitRing.Parent = SummaryCard
Instance.new("UICorner", PortraitRing).CornerRadius = UDim.new(1, 0)
do
	local rs = Instance.new("UIStroke", PortraitRing)
	rs.Color = Theme.border
	rs.Thickness = 1.4
	rs.Transparency = 0.2
end

local PortraitImg = Instance.new("ImageLabel")
PortraitImg.Size = UDim2.new(1, -4, 1, -4)
PortraitImg.Position = UDim2.new(0, 2, 0, 2)
PortraitImg.BackgroundTransparency = 1
PortraitImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150"
PortraitImg.ZIndex = 5
PortraitImg.Parent = PortraitRing
Instance.new("UICorner", PortraitImg).CornerRadius = UDim.new(1, 0)

local SubjectLabel = Instance.new("TextLabel")
SubjectLabel.Size = UDim2.new(1, -86, 0, 20)
SubjectLabel.Position = UDim2.new(0, 74, 0, 12)
SubjectLabel.BackgroundTransparency = 1
SubjectLabel.Text = LocalPlayer.DisplayName .. "  @" .. LocalPlayer.Name
SubjectLabel.TextColor3 = Theme.text
SubjectLabel.Font = Theme.fontBold
SubjectLabel.TextSize = 13.5
SubjectLabel.TextXAlignment = Enum.TextXAlignment.Left
SubjectLabel.TextTruncate = Enum.TextTruncate.AtEnd
SubjectLabel.ZIndex = 4
SubjectLabel.Parent = SummaryCard

local TotalLabel = Instance.new("TextLabel")
TotalLabel.Size = UDim2.new(1, -166, 0, 18)
TotalLabel.Position = UDim2.new(0, 74, 0, 36)
TotalLabel.BackgroundTransparency = 1
TotalLabel.Text = "Checking prices..."
TotalLabel.TextColor3 = Theme.text
TotalLabel.TextSize = 12
TotalLabel.Font = Theme.fontBold
TotalLabel.TextXAlignment = Enum.TextXAlignment.Left
TotalLabel.TextTruncate = Enum.TextTruncate.AtEnd
TotalLabel.ZIndex = 4
TotalLabel.Parent = SummaryCard

local AssetCountPill = Instance.new("TextLabel")
AssetCountPill.Size = UDim2.new(0, 78, 0, 20)
AssetCountPill.Position = UDim2.new(1, -88, 0, 35)
AssetCountPill.BackgroundColor3 = Theme.btnBg
AssetCountPill.BackgroundTransparency = 0.15
AssetCountPill.Text = "0 items"
AssetCountPill.TextColor3 = Theme.textMuted
AssetCountPill.TextSize = 10.5
AssetCountPill.Font = Theme.fontSemibold
AssetCountPill.ZIndex = 4
AssetCountPill.Parent = SummaryCard
Instance.new("UICorner", AssetCountPill).CornerRadius = UDim.new(1, 0)

-- Search bar + Server / Global lookup controls
local SearchFrame = Instance.new("Frame")
SearchFrame.Size = UDim2.new(1, -24, 0, 34)
SearchFrame.Position = UDim2.new(0, 12, 0, 92)
SearchFrame.BackgroundTransparency = 1
SearchFrame.ZIndex = 3
SearchFrame.Parent = BodyWrap

local SearchWrap = Instance.new("Frame")
SearchWrap.Size = UDim2.new(0.54, -4, 1, 0)
SearchWrap.BackgroundColor3 = Theme.inputBg
SearchWrap.BackgroundTransparency = Theme.isModern and 0.16 or 0
SearchWrap.BorderSizePixel = 0
SearchWrap.ZIndex = 3
SearchWrap.Parent = SearchFrame
Instance.new("UICorner", SearchWrap).CornerRadius = UDim.new(0, 4)
local SearchStroke = Instance.new("UIStroke", SearchWrap)
SearchStroke.Color = Theme.border
SearchStroke.Thickness = 1

local SearchIcon = Instance.new("ImageLabel")
SearchIcon.Size = UDim2.new(0, 13, 0, 13)
SearchIcon.Position = UDim2.new(0, 9, 0.5, -6.5)
SearchIcon.BackgroundTransparency = 1
SearchIcon.Image = OUI.ICONS.search
SearchIcon.ImageColor3 = Theme.textDim
SearchIcon.ScaleType = Enum.ScaleType.Fit
SearchIcon.ZIndex = 4
SearchIcon.Parent = SearchWrap

local PlayerInput = Instance.new("TextBox")
PlayerInput.Size = UDim2.new(1, -32, 1, 0)
PlayerInput.Position = UDim2.new(0, 27, 0, 0)
PlayerInput.BackgroundTransparency = 1
PlayerInput.TextColor3 = Theme.text
PlayerInput.PlaceholderColor3 = Theme.textDim
PlayerInput.PlaceholderText = "Username (blank for you)"
PlayerInput.Text = ""
PlayerInput.ClipsDescendants = true
PlayerInput.Font = Theme.font
PlayerInput.TextSize = 11.5
PlayerInput.TextXAlignment = Enum.TextXAlignment.Left
PlayerInput.ClearTextOnFocus = false
PlayerInput.ZIndex = 4
PlayerInput.Parent = SearchWrap
PlayerInput.Focused:Connect(function() SearchStroke.Color = Theme.accent end)
PlayerInput.FocusLost:Connect(function() SearchStroke.Color = Theme.border end)

local SearchBtn = Instance.new("TextButton")
SearchBtn.Size = UDim2.new(0.23, -3, 1, 0)
SearchBtn.Position = UDim2.new(0.54, 4, 0, 0)
SearchBtn.BackgroundColor3 = Theme.accent
SearchBtn.Text = "This server"
SearchBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SearchBtn.Font = Theme.fontBold
SearchBtn.TextSize = 11.5
SearchBtn.BorderSizePixel = 0
SearchBtn.AutoButtonColor = false
SearchBtn.ZIndex = 4
SearchBtn.Parent = SearchFrame
Instance.new("UICorner", SearchBtn).CornerRadius = UDim.new(0, 4)
table.insert(OUI.accentButtons, SearchBtn)

local GlobalBtn = Instance.new("TextButton")
GlobalBtn.Size = UDim2.new(0.23, -3, 1, 0)
GlobalBtn.Position = UDim2.new(0.77, 4, 0, 0)
GlobalBtn.BackgroundColor3 = Theme.btnBg
GlobalBtn.Text = "Roblox"
GlobalBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
GlobalBtn.Font = Theme.fontBold
GlobalBtn.TextSize = 11.5
GlobalBtn.BorderSizePixel = 0
GlobalBtn.AutoButtonColor = false
GlobalBtn.ZIndex = 4
GlobalBtn.Parent = SearchFrame
Instance.new("UICorner", GlobalBtn).CornerRadius = UDim.new(0, 4)
-- Scrolling Catalog Container
local ListShell = Instance.new("Frame")
ListShell.Size = UDim2.new(1, -24, 1, -226)
ListShell.Position = UDim2.new(0, 12, 0, 134)
ListShell.BackgroundColor3 = Theme.listBg
ListShell.BackgroundTransparency = Theme.isModern and 0.36 or 0
ListShell.BorderSizePixel = 0
ListShell.ClipsDescendants = true
ListShell.ZIndex = 3
ListShell.Parent = BodyWrap
Instance.new("UICorner", ListShell).CornerRadius = UDim.new(0, 4)
do
	local ls = Instance.new("UIStroke", ListShell)
	ls.Color = Theme.border
	ls.Thickness = 1
end

local ScrollingList = Instance.new("ScrollingFrame")
ScrollingList.Size = UDim2.new(1, -4, 1, -4)
ScrollingList.Position = UDim2.new(0, 2, 0, 2)
ScrollingList.BackgroundTransparency = 1
ScrollingList.BorderSizePixel = 0
ScrollingList.ScrollBarThickness = 4
ScrollingList.ScrollBarImageColor3 = Theme.accent
ScrollingList.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollingList.AutomaticCanvasSize = Enum.AutomaticSize.Y
ScrollingList.ClipsDescendants = true
ScrollingList.ZIndex = 4
ScrollingList.Parent = ListShell

local ListLayout = Instance.new("UIListLayout")
ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
ListLayout.Padding = UDim.new(0, 6)
ListLayout.Parent = ScrollingList

local ListPadding = Instance.new("UIPadding")
ListPadding.PaddingTop = UDim.new(0, 6)
ListPadding.PaddingBottom = UDim.new(0, 6)
ListPadding.PaddingLeft = UDim.new(0, 6)
ListPadding.PaddingRight = UDim.new(0, 8)
ListPadding.Parent = ScrollingList

-- Outfit actions
local BottomFrame = Instance.new("Frame")
BottomFrame.Size = UDim2.new(1, -24, 0, 78)
BottomFrame.Position = UDim2.new(0, 12, 1, -86)
BottomFrame.BackgroundTransparency = 1
BottomFrame.ZIndex = 3
BottomFrame.Parent = BodyWrap

local function createButton(text, bgCol, size, pos, parent, strokeCol)
	local btn = Instance.new("TextButton")
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bgCol
	btn.BackgroundTransparency = 0.08
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextSize = 11.5
	btn.Font = Theme.fontBold
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.ZIndex = 4
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)
	local st = Instance.new("UIStroke", btn)
	st.Color = strokeCol or Theme.border
	st.Thickness = 1
	st.Transparency = 0.3
	btn.MouseEnter:Connect(function() btn.BackgroundTransparency = 0; st.Transparency = 0.05 end)
	btn.MouseLeave:Connect(function() btn.BackgroundTransparency = 0.08; st.Transparency = 0.3 end)
	return btn
end

local CopyBtn = createButton("Copy all IDs", Theme.btnBg, UDim2.new(0.5, -4, 0, 34), UDim2.new(0, 0, 0, 0), BottomFrame)
local UpdateBtn = createButton("Save outfit", Theme.btnBg, UDim2.new(0.5, -4, 0, 34), UDim2.new(0.5, 4, 0, 0), BottomFrame)
local CopyMapBtn = createButton("Copy Avatar Creator link", Theme.accent, UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0, 40), BottomFrame, Theme.border)
table.insert(OUI.accentButtons, CopyMapBtn)

local function setPortraitUserId(uid)
	if uid and tonumber(uid) then
		PortraitImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150"
	else
		PortraitImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150"
	end
end

local function extractIDs(description)
	local ids = {}
	local properties = {
		"HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory",
		"ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory",
		"Shirt", "Pants", "GraphicTShirt", "Face", "Head", "Torso", "LeftArm",
		"RightArm", "LeftLeg", "RightLeg", "RunAnimation", "WalkAnimation",
		"FallAnimation", "JumpAnimation", "IdleAnimation", "SwimAnimation", "ClimbAnimation",
	}
	for _, prop in ipairs(properties) do
		local success, val = pcall(function() return description[prop] end)
		if success then
			if type(val) == "string" and val ~= "" and val ~= "0" then
				for id in string.gmatch(val, "%d+") do
					table.insert(ids, tonumber(id))
				end
			elseif type(val) == "number" and val > 0 then
				table.insert(ids, val)
			end
		end
	end
	return ids
end

local function avatarDescription(userId)
    local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserIdAsync(userId) end)
    if ok and desc then return desc end
    ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(userId) end)
    if ok then return desc end
end

local function getAvatarIDsFromPlayer(p)
    if not p then return {} end
    local ok, desc = pcall(function()
        return p.Character:FindFirstChildOfClass("Humanoid"):GetAppliedDescription()
    end)
    if not ok or not desc then desc = avatarDescription(p.UserId) end
    return desc and extractIDs(desc) or {}
end

local function getPlayerFromString(str)
	if not str or str == "" then return nil end
	str = string.lower(str)
	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(string.sub(p.Name, 1, #str)) == str or string.lower(string.sub(p.DisplayName, 1, #str)) == str then
			return p
		end
	end
	return nil
end

local function getSavedIDs(path)
    path = path or FILE_NAME
	if not isfile or not readfile then return nil end
    local readable, exists = pcall(isfile, path)
	if readable and exists then
		local success, content = pcall(readfile, path)
		if success then
			local s2, decoded = pcall(HttpService.JSONDecode, HttpService, content)
			if s2 and type(decoded) == "table" then
                local ids = {}
                for _, raw in ipairs(decoded) do
                    local id = (type(raw) == "number" or type(raw) == "string") and tonumber(raw)
                    if id and id > 0 and id % 1 == 0 then table.insert(ids, id) end
                end
                if #ids > 0 then return ids end
            end
		end
	end
	return nil
end

local archiveFile, backupFile = "atelier_history.json", "saved_outfit_data.backup.json"
local history = {}
pcall(function()
    if not isfile(archiveFile) then return end
    for _, item in ipairs(HttpService:JSONDecode(readfile(archiveFile))) do
        if type(item)=="table" and type(item.ids)=="table" and #item.ids > 0 and type(item.name)=="string" then
            local valid = true
            for _,id in ipairs(item.ids) do if type(id)~="number" or id<=0 then valid=false end end
            if valid then table.insert(history,item) end
        end
    end
end)
local function remember(ids, label, star)
    if #ids==0 then return end
    local key = table.concat(ids,",")
    local item
    for i, entry in ipairs(history) do
        if table.concat(entry.ids,",")==key then item=table.remove(history,i); break end
    end
    item = item or {ids=ids,name=label}
    if star then item.favorite = not item.favorite end
    table.insert(history,1,item)
    for i=#history,31,-1 do if not history[i].favorite then table.remove(history,i) end end
    pcall(function() writefile(archiveFile,HttpService:JSONEncode(history)) end)
    return item.favorite
end

local function saveIDs(ids)
	if writefile and #ids > 0 then
		local success, encoded = pcall(HttpService.JSONEncode, HttpService, ids)
		if success then
            local previous=getSavedIDs()
            if previous then
                local ok, result = pcall(function() return writefile(backupFile,HttpService:JSONEncode(previous)) end)
                if not ok or result==false then return false end
            end
            return pcall(writefile, FILE_NAME, encoded)
        end
	end
end

local function formatCommas(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function renderItems(itemIDs, emptyMessage)
    if not OUI.running then return end
    OUI.renderToken = (OUI.renderToken or 0) + 1
    local token = OUI.renderToken
    ScrollingList.CanvasPosition = Vector2.new(0, 0)
    OUI.currentRenderedIDs = itemIDs
    if OUI.star then OUI.star.Text = "Favorite" end
    CopyBtn.Text = "Copy all IDs"
    CopyBtn.BackgroundColor3 = Theme.btnBg
    CopyBtn.TextTransparency = #itemIDs == 0 and 0.5 or 0
    UpdateBtn.TextTransparency = CopyBtn.TextTransparency
	for _, child in ipairs(ScrollingList:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
	end
	AssetCountPill.Text = string.format("%d %s", #itemIDs, (#itemIDs == 1) and "item" or "items")

	if #itemIDs == 0 then
		TotalLabel.Text = "No items found."
		TotalLabel.TextColor3 = Theme.red
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, 0, 0, 48)
		empty.BackgroundTransparency = 1
		empty.Text = emptyMessage or "This outfit has no items."
		empty.TextColor3 = Theme.textDim
		empty.Font = Theme.fontSemibold
		empty.TextSize = 11.5
		empty.Parent = ScrollingList
		return
	end

	TotalLabel.Text = "Checking prices..."
	TotalLabel.TextColor3 = Theme.text
	local totalValue = 0

	task.spawn(function()
        local success, details = pcall(function()
            return AvatarEditorService:GetBatchItemDetailsAsync(itemIDs, Enum.AvatarItemType.Asset)
        end)
        if not success or type(details) ~= "table" then
            success, details = pcall(function()
                return AvatarEditorService:GetBatchItemDetails(itemIDs, Enum.AvatarItemType.Asset)
            end)
        end
        if not OUI.running or token ~= OUI.renderToken then return end
        local byId, missing = {}, 0
        if success and type(details) == "table" then
            for _, item in ipairs(details) do
                local id = tonumber(item.Id)
                if id then byId[id] = item end
            end
        end
        for _, assetId in ipairs(itemIDs) do
                local info = byId[assetId]
                local unavailable = not info
                if unavailable then
                    missing += 1
                    info = {Id = assetId, Name = "Item " .. tostring(assetId)}
                end
                local price = tonumber(info.Price) or 0
				local name = info.Name or "Unknown item"
				local id = info.Id
				totalValue = totalValue + price

				local card = Instance.new("Frame")
				card.Size = UDim2.new(1, 0, 0, 56)
				card.BackgroundColor3 = Theme.cardBg
				card.BackgroundTransparency = Theme.isModern and 0.20 or 0
				card.BorderSizePixel = 0
				card.ZIndex = 5
				card.Parent = ScrollingList
				Instance.new("UICorner", card).CornerRadius = UDim.new(0, 4)
				local cardStroke = Instance.new("UIStroke", card)
				cardStroke.Color = Theme.border
				cardStroke.Thickness = 1
                cardStroke.Transparency = 0.68

				card.MouseEnter:Connect(function()
					card.BackgroundColor3 = Theme.cardHover
					cardStroke.Color = Theme.textDim
				end)
				card.MouseLeave:Connect(function()
					card.BackgroundColor3 = Theme.cardBg
					cardStroke.Color = Theme.border
				end)

				local thumbBg = Instance.new("Frame")
				thumbBg.Size = UDim2.new(0, 44, 0, 44)
				thumbBg.Position = UDim2.new(0, 6, 0.5, -22)
				thumbBg.BackgroundColor3 = Theme.inputBg
				thumbBg.BorderSizePixel = 0
				thumbBg.ZIndex = 6
				thumbBg.Parent = card
				Instance.new("UICorner", thumbBg).CornerRadius = UDim.new(0, 4)

				local icon = Instance.new("ImageLabel")
				icon.Size = UDim2.new(1, -4, 1, -4)
				icon.Position = UDim2.new(0, 2, 0, 2)
				icon.BackgroundTransparency = 1
				icon.Image = "rbxthumb://type=Asset&id=" .. tostring(id) .. "&w=150&h=150"
				icon.ZIndex = 7
				icon.Parent = thumbBg
				Instance.new("UICorner", icon).CornerRadius = UDim.new(0, 4)

				local nameLabel = Instance.new("TextLabel")
				nameLabel.Size = UDim2.new(1, -206, 0, 20)
				nameLabel.Position = UDim2.new(0, 58, 0, 8)
				nameLabel.BackgroundTransparency = 1
				nameLabel.Text = name
				nameLabel.TextColor3 = Theme.text
				nameLabel.TextSize = 12
				nameLabel.Font = Theme.fontBold
				nameLabel.TextXAlignment = Enum.TextXAlignment.Left
				nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
				nameLabel.ZIndex = 6
				nameLabel.Parent = card

				local idBtn = Instance.new("TextButton")
				idBtn.Size = UDim2.new(0, 120, 0, 16)
				idBtn.Position = UDim2.new(0, 58, 0, 30)
				idBtn.BackgroundTransparency = 1
				idBtn.Text = "ID: " .. tostring(id) .. "  [Copy]"
				idBtn.TextColor3 = Theme.textMuted
				idBtn.TextSize = 10
				idBtn.Font = Theme.font
				idBtn.TextXAlignment = Enum.TextXAlignment.Left
				idBtn.ZIndex = 6
				idBtn.Parent = card
				idBtn.MouseButton1Click:Connect(function()
					if setclipboard then
						setclipboard(tostring(id))
						idBtn.Text = "Copied ID!"
						idBtn.TextColor3 = Theme.green
						task.delay(1, function()
							if idBtn and idBtn.Parent then
								idBtn.Text = "ID: " .. tostring(id) .. "  [Copy]"
								idBtn.TextColor3 = Theme.textMuted
							end
						end)
					end
				end)

				local priceLabel = Instance.new("TextLabel")
				priceLabel.Size = UDim2.new(0, 74, 1, 0)
				priceLabel.Position = UDim2.new(1, -142, 0, 0)
				priceLabel.BackgroundTransparency = 1
				priceLabel.Text = price > 0 and ("R$ " .. formatCommas(price)) or (unavailable and "No price" or "Not for sale")
				priceLabel.TextColor3 = price > 0 and Theme.text or Theme.textDim
				priceLabel.TextSize = 11.5
				priceLabel.Font = Theme.fontBold
				priceLabel.TextXAlignment = Enum.TextXAlignment.Right
				priceLabel.ZIndex = 6
				priceLabel.Parent = card

				local singleBuyBtn = Instance.new("TextButton")
				singleBuyBtn.Size = UDim2.new(0, 56, 0, 26)
				singleBuyBtn.Position = UDim2.new(1, -62, 0.5, -13)
				singleBuyBtn.BackgroundColor3 = price > 0 and Theme.green or Theme.btnBg
				singleBuyBtn.Text = price > 0 and "Buy" or "-"
				singleBuyBtn.TextColor3 = price > 0 and Color3.fromRGB(255, 255, 255) or Theme.textDim
				singleBuyBtn.Font = Theme.fontBold
				singleBuyBtn.TextSize = 11
				singleBuyBtn.BorderSizePixel = 0
				singleBuyBtn.AutoButtonColor = false
				singleBuyBtn.ZIndex = 6
				singleBuyBtn.Parent = card
				Instance.new("UICorner", singleBuyBtn).CornerRadius = UDim.new(0, 4)
				if price > 0 then
					local bg = Instance.new("UIGradient", singleBuyBtn)
					bg.Color = ColorSequence.new(Theme.green, Theme.greenDark)
					bg.Rotation = 90
				end

				singleBuyBtn.MouseButton1Click:Connect(function()
					if price > 0 then
						pcall(function() MarketplaceService:PromptPurchase(LocalPlayer, id) end)
					end
				end)
			end

        if missing > 0 then
            TotalLabel.Text = "Missing prices: " .. missing .. ". IDs ready."
            TotalLabel.TextColor3 = Theme.text
        else
            TotalLabel.Text = "Total: R$ " .. formatCommas(totalValue)
            TotalLabel.TextColor3 = Theme.text
        end
	end)
end

CloseBtn.MouseButton1Click:Connect(function()
	OUI.running = false
	ScreenGui:Destroy()
end)

MinBtn.MouseButton1Click:Connect(function()
	OUI.minimized = not OUI.minimized
	MinBtn.Text = OUI.minimized and "+" or "-"
	BodyWrap.Visible = not OUI.minimized
	local targetSize = OUI.minimized and UDim2.new(0, 444, 0, 48) or OUI.expandedSize
	if VH and VH.State and VH.State.S and VH.State.S.UIAnimations == false then
		MainFrame.Size = targetSize
		return
	end
	TweenService:Create(MainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = targetSize }):Play()
end)

CopyMapBtn.MouseButton1Click:Connect(function()
	if setclipboard then
		setclipboard(MAP_LINK)
		CopyMapBtn.Text = "Link copied!"
		CopyMapBtn.BackgroundColor3 = Theme.green
		task.wait(1.5)
		if CopyMapBtn and CopyMapBtn.Parent then
			CopyMapBtn.Text = "Copy Avatar Creator link"
			CopyMapBtn.BackgroundColor3 = Theme.accent
		end
	end
end)

ListShell.Size = UDim2.new(1,-24,1,-260)
local function archiveButton(text,i,fn)
    local button=createButton(text,Theme.btnBg,UDim2.new(0.25,-4,0,28),UDim2.new((i-1)*0.25,2,1,-118),BodyWrap)
    button.MouseButton1Click:Connect(fn)
    return button
end
local function showRecord(item)
    OUI.request=(OUI.request or 0)+1
    SubjectLabel.Text=item.name
    PortraitImg.Image=""
    Title.Text="Outfit history"
    renderItems(item.ids)
    OUI.star.Text=item.favorite and "Unfavorite" or "Favorite"
end
local function browse(stars)
    local records={}
    for _,item in ipairs(history) do
        if not stars or item.favorite then table.insert(records,item) end
    end
    if #records==0 then TotalLabel.Text=stars and "No favorites yet" or "No history yet"; return end
    local key=stars and "starIndex" or "recentIndex"
    OUI[key]=(OUI[key] or 0)%#records+1
    showRecord(records[OUI[key]])
end
archiveButton("History",1,function() browse(false) end)
archiveButton("Favorites",2,function() browse(true) end)
OUI.star=archiveButton("Favorite",3,function()
    if #OUI.currentRenderedIDs==0 then return end
    OUI.star.Text=remember(OUI.currentRenderedIDs,SubjectLabel.Text,true) and "Unfavorite" or "Favorite"
end)
archiveButton("Backup",4,function()
    local ids=getSavedIDs(backupFile)
    if ids then showRecord({name="Previous saved outfit",ids=ids}) else TotalLabel.Text="No backup yet" end
end)

local function lookup(global)
    OUI.request = (OUI.request or 0) + 1
    local request = OUI.request
    local query = PlayerInput.Text:match("^%s*(.-)%s*$")
    local function current()
        return OUI.running and request == OUI.request
    end
    -- Clear the previous selection before any lookup can yield.
    renderItems({}, "Loading outfit...")
    PortraitImg.Image = ""
    Title.Text = "Loading outfit..."
    SubjectLabel.Text = query ~= "" and query or LocalPlayer.Name
    TotalLabel.Text = "Checking avatar..."
    TotalLabel.TextColor3 = Theme.text
    local function failed(message)
        if not current() then return end
        renderItems({}, message)
        Title.Text = "No outfit selected"
        TotalLabel.Text = message
        TotalLabel.TextColor3 = Theme.red
    end
    task.spawn(function()
        if global and query ~= "" then
            local ok, userId = pcall(function() return Players:GetUserIdFromNameAsync(query) end)
            if not current() then return end
            if not ok or not userId then return failed("User not found!") end
            local desc = avatarDescription(userId)
            if not current() then return end
            if not desc then return failed("Could not load this avatar.") end
            setPortraitUserId(userId)
            Title.Text = "Roblox / " .. query
            SubjectLabel.Text = query .. "  [ID: " .. tostring(userId) .. "]"
            local ids=extractIDs(desc)
            renderItems(ids, "This outfit has no items.")
            if remember(ids,SubjectLabel.Text) then OUI.star.Text="Unfavorite" end
        else
            local target = query == "" and LocalPlayer or getPlayerFromString(query)
            if not target then return failed("Player not in this server.") end
            local ids = getAvatarIDsFromPlayer(target)
            if not current() then return end
            if #ids == 0 then return failed("No outfit available for " .. target.Name) end
            setPortraitUserId(target.UserId)
            Title.Text = query == "" and "Your outfit" or "This server / " .. target.DisplayName
            SubjectLabel.Text = target.DisplayName .. "  @" .. target.Name
            renderItems(ids)
            if remember(ids,SubjectLabel.Text) then OUI.star.Text="Unfavorite" end
        end
    end)
end
SearchBtn.MouseButton1Click:Connect(function() lookup(false) end)
GlobalBtn.MouseButton1Click:Connect(function() lookup(true) end)

CopyBtn.MouseButton1Click:Connect(function()
    if #OUI.currentRenderedIDs == 0 then return end
    local ok, result = pcall(setclipboard, table.concat(OUI.currentRenderedIDs, "\n"))
    local copied = ok and result ~= false
    CopyBtn.Text = copied and "IDs copied!" or "Copy unavailable"
    CopyBtn.BackgroundColor3 = copied and Theme.green or Theme.red
    task.wait(1.5)
    if CopyBtn.Parent then
        CopyBtn.Text = "Copy all IDs"
        CopyBtn.BackgroundColor3 = Theme.btnBg
    end
end)

UpdateBtn.MouseButton1Click:Connect(function()
    if #OUI.currentRenderedIDs == 0 or OUI.saving then return end
    OUI.saving = true
    local selected = OUI.currentRenderedIDs
    UpdateBtn.Text = "Saving outfit..."
    local saved, result = saveIDs(selected)
    OUI.saving = false
    if not OUI.running then return end
    if saved and result ~= false then
        if selected == OUI.currentRenderedIDs then Title.Text = "Saved outfit" end
    else
        UpdateBtn.Text = "Could not save outfit"
    end
    task.wait(0.6)
    if UpdateBtn.Parent then UpdateBtn.Text = "Save outfit" end
end)

if Theme.isModern then
	for _, d in ipairs(ScreenGui:GetDescendants()) do OUI.applyOutline(d) end
	task.spawn(function()
		local lastSig = ""
		while OUI.running and ScreenGui and ScreenGui.Parent do
			task.wait(0.3)
            if not OUI.running or not ScreenGui.Parent then break end
			local st = VH and VH.State
			local curS = st and st.S
			local c = st and st.currentThemeColor
			local carbTint = (VH and VH.UI and VH.UI.getCarbonTintColor) and VH.UI.getCarbonTintColor() or Color3.fromRGB(255, 255, 255)
			local sig = tostring(c) .. "|" .. tostring(carbTint) .. "|" .. tostring((not curS) or (curS.PanelCarbonBg ~= false)) .. "|" .. tostring(curS and curS.UITransparencyMode or "Classic") .. "|" .. tostring(curS and curS.UITextOutlineMode or "Black Outline") .. "|" .. tostring(curS and curS.UIFont)
			if sig ~= lastSig then
				lastSig = sig
				if c and (c.R > 0 or c.G > 0 or c.B > 0) then Theme.accent = c end
				local showCarb = (not curS) or (curS.PanelCarbonBg ~= false)
				local isGlass = curS and curS.UITransparencyMode == "See-Through"
				if MainFrame and MainFrame.Parent then
					MainFrame.BackgroundTransparency = isGlass and (showCarb and 0.14 or 0.24) or 0
				end
				for _, t in ipairs(OUI.targets) do
					if t.img and t.img.Parent then
						t.img.Visible = showCarb and (t.img.Image ~= "")
						t.img.ImageTransparency = isGlass and t.glass or t.classic
						t.img.ImageColor3 = carbTint
					end
				end
				for _, b in ipairs(OUI.accentButtons) do
					if b and b.Parent and b.BackgroundColor3 ~= Theme.green then
						b.BackgroundColor3 = Theme.accent
					end
				end
                ScrollingList.ScrollBarImageColor3 = Theme.accent
                CrestIcon.ImageColor3 = Theme.accent
                OUI.trim.BackgroundColor3 = Theme.accent
				if ScreenGui then
					if OUI.font ~= (curS and curS.UIFont) then
                        OUI.font = curS and curS.UIFont
                        for _, obj in ipairs(ScreenGui:GetDescendants()) do OUI.applyOutline(obj) end
                    end
                    OUI.refreshOutlines(curS)
				end
			end
		end
	end)
end

local function init()
    local initial = OUI.request
	local ids = getSavedIDs() or getSavedIDs(backupFile)
    if initial ~= OUI.request or not OUI.running then return end
	if ids then
		Title.Text = "Saved outfit"
		SubjectLabel.Text = "Saved outfit  [" .. tostring(#ids) .. " IDs]"
		setPortraitUserId(LocalPlayer.UserId)
		renderItems(ids)
	else
		Title.Text = "Your outfit"
		SubjectLabel.Text = LocalPlayer.DisplayName .. "  @" .. LocalPlayer.Name
		setPortraitUserId(LocalPlayer.UserId)
		local current = getAvatarIDsFromPlayer(LocalPlayer) or {}
		if initial ~= OUI.request or not OUI.running then return end
        if #current > 0 and isfile then
            local checked, existing = pcall(isfile, FILE_NAME)
            if checked and not existing then saveIDs(current) end
        end
        if initial == OUI.request then renderItems(current) end
	end
end

init()
