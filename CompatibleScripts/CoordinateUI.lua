local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local currentPlaceId = tostring(game.PlaceId)
local SAVE_FILE = "CoordinateUI.json"
local env = getgenv and getgenv() or _G

if env._CoordinateGuiCleanup then
	pcall(env._CoordinateGuiCleanup)
	env._CoordinateGuiCleanup = nil
end

local function getGuiParent()
	local success, core = pcall(function()
		return (gethui and gethui()) or (get_hidden_gui and get_hidden_gui()) or game:GetService("CoreGui")
	end)
	if success and core then
		return core
	end
	return player:WaitForChild("PlayerGui")
end

local targetGuiParent = getGuiParent()

local function cleanAllPreviousInstances(names)
	local containers = {}
	pcall(function() if gethui then table.insert(containers, gethui()) end end)
	pcall(function() if get_hidden_gui then table.insert(containers, get_hidden_gui()) end end)
	pcall(function() table.insert(containers, game:GetService("CoreGui")) end)
	pcall(function() if player and player:FindFirstChild("PlayerGui") then table.insert(containers, player.PlayerGui) end end)

	for _, container in ipairs(containers) do
		pcall(function()
			for _, name in ipairs(names) do
				local found = container:FindFirstChild(name)
				while found do
					found:Destroy()
					found = container:FindFirstChild(name)
				end
			end
		end)
	end
end

cleanAllPreviousInstances({
	"AttackUI",
	"CoordinateUI",
	"StudioCoordinatePanel",
	"CoordinateReopenBtn"
})

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AttackUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 999999
screenGui.Parent = targetGuiParent

local isMobile = UserInputService.TouchEnabled
local uiVisible = true
local reopenButton = nil
local activeConnections = {}

local VH = _G.VoidHub or (getgenv and getgenv().VoidHub) or (shared and shared.VoidHub)
local isClassic = false
local isNexOsModern = true

if VH and VH.UI then
    if (VH.UI.themeColors and VH.UI.themeColors["Studio Classic"]) or (_G.NexOs_ScreenGui and _G.NexOs_ScreenGui:FindFirstChild("StudioTopRibbon")) then
        isClassic = true
        isNexOsModern = false
    end
end

local StudioTheme
if isNexOsModern then
    local curAccent = (VH and VH.State and VH.State.currentThemeColor) or (VH and VH.UI and VH.UI.themeColors and (VH.UI.themeColors["Red"] or VH.UI.themeColors["Galaxy"])) or Color3.fromRGB(218, 38, 38)
    StudioTheme = {
        isModern       = true,
        font           = Enum.Font.Gotham,
        fontBold       = Enum.Font.GothamBold,
        fontSemibold   = Enum.Font.GothamMedium,
        cornerRadius   = 6,
        borderSize     = 0,
        
        windowBg       = Color3.fromRGB(9, 10, 14),
        headerBg       = Color3.fromRGB(13, 14, 20),
        panelBg        = Color3.fromRGB(14, 15, 21),
        panelAlt       = Color3.fromRGB(12, 13, 18),
        insetBg        = Color3.fromRGB(9, 10, 15),
        categoryBg     = Color3.fromRGB(20, 22, 30),
        cardBg         = Color3.fromRGB(16, 17, 24),
        cardHover      = Color3.fromRGB(25, 27, 38),
        border         = Color3.fromRGB(36, 38, 48),
        borderSubtle   = Color3.fromRGB(48, 50, 62),
        text           = Color3.fromRGB(240, 242, 248),
        textMuted      = Color3.fromRGB(160, 165, 178),
        textDim        = Color3.fromRGB(115, 120, 132),
        
        blue           = curAccent,
        blueHover      = Color3.fromRGB(math.clamp(math.floor(curAccent.R * 255 + 25), 0, 255), math.clamp(math.floor(curAccent.G * 255 + 25), 0, 255), math.clamp(math.floor(curAccent.B * 255 + 25), 0, 255)),
        green          = Color3.fromRGB(46, 204, 113),
        greenHover     = Color3.fromRGB(56, 218, 125),
        red            = Color3.fromRGB(218, 38, 38),
        redHover       = Color3.fromRGB(238, 58, 58),
        yellow         = Color3.fromRGB(241, 196, 15),
        purple         = Color3.fromRGB(141, 47, 196),
        btnBg          = Color3.fromRGB(32, 32, 36),
        btnHover       = Color3.fromRGB(44, 44, 50),
        btnPressed     = curAccent,
        tabActive      = Color3.fromRGB(26, 26, 30),
        tabInactive    = Color3.fromRGB(18, 18, 20),
        Product        = curAccent,
        Gamepass       = Color3.fromRGB(141, 47, 196),
        Bulk           = Color3.fromRGB(241, 196, 15),
    }
else
    StudioTheme = {
        isModern       = false,
        font           = Enum.Font.SourceSans,
        fontBold       = Enum.Font.SourceSansBold,
        fontSemibold   = Enum.Font.SourceSansSemibold,
        cornerRadius   = 0,
        borderSize     = 1,
        
        windowBg       = Color3.fromRGB(37, 37, 38),
        headerBg       = Color3.fromRGB(45, 45, 48),
        panelBg        = Color3.fromRGB(42, 42, 45),
        panelAlt       = Color3.fromRGB(32, 32, 34),
        insetBg        = Color3.fromRGB(26, 26, 28),
        categoryBg     = Color3.fromRGB(50, 50, 54),
        cardBg         = Color3.fromRGB(44, 44, 48),
        cardHover      = Color3.fromRGB(56, 56, 62),
        border         = Color3.fromRGB(20, 20, 22),
        borderSubtle   = Color3.fromRGB(55, 55, 58),
        text           = Color3.fromRGB(225, 225, 228),
        textMuted      = Color3.fromRGB(160, 160, 165),
        textDim        = Color3.fromRGB(115, 115, 120),
        blue           = Color3.fromRGB(0, 122, 204),
        blueHover      = Color3.fromRGB(28, 140, 224), 
        green          = Color3.fromRGB(76, 175, 80),
        greenHover     = Color3.fromRGB(92, 195, 96),  
        red            = Color3.fromRGB(215, 60, 60),
        redHover       = Color3.fromRGB(235, 75, 75),   
        yellow         = Color3.fromRGB(230, 180, 50),
        purple         = Color3.fromRGB(160, 120, 220),
        btnBg          = Color3.fromRGB(50, 50, 54),
        btnHover       = Color3.fromRGB(65, 65, 70),
        btnPressed     = Color3.fromRGB(0, 122, 204),
        tabActive      = Color3.fromRGB(40, 40, 42),
        tabInactive    = Color3.fromRGB(30, 30, 32),
        Product        = Color3.fromRGB(0, 122, 204),
        Gamepass       = Color3.fromRGB(160, 120, 220),
        Bulk           = Color3.fromRGB(230, 180, 50),
    }
end
local Design = VH and VH.UI and VH.UI.Design
if Design then Design.palette(StudioTheme) end

local ThemeFont = StudioTheme.font or Enum.Font.Gotham
local ThemeFontSemibold = StudioTheme.fontSemibold or Enum.Font.GothamMedium
local ThemeFontBold = StudioTheme.fontBold or Enum.Font.GothamBold

local CTheme = {
	CARBON_URL = "https://i.imgur.com/y7SdbnI.png",
	CARBON_PATHS = { "NexOs_Assets/carbon_bg.png", "NexOs/NexOs_Assets/carbon_bg.png", "NexOsCLASSIC/NexOs_Assets/carbon_bg.png", "carbon_bg.png" },
	targets = {},
	running = true,
	assetCache = nil,
}
function CTheme.getCarbonAsset()
	if CTheme.assetCache then return CTheme.assetCache end
	if getcustomasset and isfile and readfile then
		for _, p in ipairs(CTheme.CARBON_PATHS) do
			local ok, ex = pcall(isfile, p)
			if ok and ex then
				local okA, uri = pcall(getcustomasset, p)
				if okA and uri then CTheme.assetCache = uri; return uri end
			end
		end
	end
	if writefile and getcustomasset and game.HttpGet then
		local ok, raw = pcall(function() return game:HttpGet(CTheme.CARBON_URL, true) end)
		if ok and raw and #raw > 200 then
			pcall(function() if makefolder and not isfolder("NexOs_Assets") then makefolder("NexOs_Assets") end end)
			pcall(writefile, "NexOs_Assets/carbon_bg.png", raw)
			local okA, uri = pcall(getcustomasset, "NexOs_Assets/carbon_bg.png")
			if okA and uri then CTheme.assetCache = uri; return uri end
		end
	end
	return nil
end
-- Only update text when the outline style or its actual accent changes.
CTheme.outlineLabels = setmetatable({}, { __mode = "k" })
function CTheme.refreshOutlines(settings)
    local mode = (settings and settings.UITextOutlineMode) or "Black Outline"
    if mode == CTheme.lastOutline and mode ~= "Match Theme" and mode ~= "Match Menu Theme" then return end
    CTheme.lastOutline = mode
    for label in pairs(CTheme.outlineLabels) do
        if label.Parent then CTheme.applyOutline(label) end
    end
end

function CTheme.applyOutline(obj)
    if obj and (obj:IsA("TextLabel") or obj:IsA("TextButton")) then CTheme.outlineLabels[obj] = true end
	if not StudioTheme.isModern or not obj or (not obj:IsA("TextLabel") and not obj:IsA("TextButton")) then return end
	local curS = VH and VH.State and VH.State.S
	local mode = (curS and curS.UITextOutlineMode) or "Black Outline"
	pcall(function()
		if mode == "None" or mode == "None (No Outline)" then
			obj.TextStrokeTransparency = 1
		elseif mode == "Match Theme" or mode == "Match Menu Theme" then
			obj.TextStrokeColor3 = StudioTheme.blue
			obj.TextStrokeTransparency = 0.45
		else
			obj.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			obj.TextStrokeTransparency = 0.28
		end
	end)
end
function CTheme.attachCarbon(parent, yOff, zIdx, classicT, glassT)
	if not parent or not StudioTheme.isModern then return nil end
	local img = Instance.new("ImageLabel")
	img.Name = "CarbonBg"
	img.Size = UDim2.new(1, 0, 1, -(yOff or 0))
	img.Position = UDim2.new(0, 0, 0, yOff or 0)
	img.BackgroundTransparency = 1
	img.BorderSizePixel = 0
	img.ScaleType = Enum.ScaleType.Crop
	img.ImageColor3 = Color3.fromRGB(255, 255, 255)
	local curS = VH and VH.State and VH.State.S
	local isGlass = curS and curS.UITransparencyMode == "See-Through"
	img.ImageTransparency = isGlass and (glassT or 0.24) or (classicT or 0.04)
	img.ZIndex = zIdx or 1
	img.Visible = false
	img.Parent = parent
	Instance.new("UICorner", img).CornerRadius = UDim.new(0, 8)
	table.insert(CTheme.targets, { img = img, classic = classicT or 0.04, glass = glassT or 0.24 })
	task.spawn(function()
		local asset = CTheme.getCarbonAsset()
		if asset and img and img.Parent then
			img.Image = asset
			local sNow = VH and VH.State and VH.State.S
			local gNow = sNow and sNow.UITransparencyMode == "See-Through"
			img.Visible = (not sNow) or (sNow.PanelCarbonBg ~= false)
			img.ImageTransparency = gNow and (glassT or 0.24) or (classicT or 0.04)
		end
	end)
	return img
end
if StudioTheme.isModern and screenGui then
	for _, d in ipairs(screenGui:GetDescendants()) do CTheme.applyOutline(d) end
	screenGui.DescendantAdded:Connect(CTheme.applyOutline)
end


local TITLE_H = 26
local RIBBON_H = 34
local FOOTER_H = 22
local BTN_H = 20
local ROW_H = 50

local MIN_W, MIN_H = 620, 260
local MAX_W, MAX_H = 920, 540

local filters = {}
local currentFilterId = currentPlaceId
local nextAlternateIndex = 1
local rowRefs = {}
local scrollIndex = 1

local function clamp(v, minV, maxV)
	return math.max(minV, math.min(maxV, v))
end

local function roundPos(n)
	return math.floor(n + 0.5)
end

local function canFileIO()
	return type(writefile) == "function"
		and type(readfile) == "function"
		and type(isfile) == "function"
end

local function normalizeEntry(entry, fallbackIndex)
	if type(entry) ~= "table" then
		entry = {}
	end

	local name = tostring(entry.name or ("Waypoint " .. tostring(fallbackIndex)))
	local pos = entry.pos

	if type(pos) ~= "table" then
		pos = {0, 0, 0}
	end

	return {
		name = name,
		pos = {
			tonumber(pos[1]) or 0,
			tonumber(pos[2]) or 0,
			tonumber(pos[3]) or 0,
		}
	}
end

local function normalizeDatabase(decoded)
	local result = {}
	if type(decoded) ~= "table" then
		return result
	end

	for placeId, list in pairs(decoded) do
		if type(list) == "table" then
			result[tostring(placeId)] = {}
			for i, entry in ipairs(list) do
				table.insert(result[tostring(placeId)], normalizeEntry(entry, i))
			end
		end
	end

	return result
end

local function saveDatabase()
	if not canFileIO() then
		return
	end

	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(filters)
	end)

	if ok and encoded then
		pcall(function()
			writefile(SAVE_FILE, encoded)
		end)
	end
end

local function loadDatabase()
	if not canFileIO() then
		return {}
	end

	local ok, data = pcall(function()
		if isfile(SAVE_FILE) then
			return readfile(SAVE_FILE)
		end
		return nil
	end)

	if not ok or not data or data == "" then
		return {}
	end

	local decodedOk, decoded = pcall(function()
		return HttpService:JSONDecode(data)
	end)

	if not decodedOk then
		return {}
	end

	return normalizeDatabase(decoded)
end

filters = loadDatabase()

local function ensureFilterExists(filterId)
	filterId = tostring(filterId or ""):gsub("%s+", "")
	if filterId == "" then
		filterId = currentPlaceId
	end
	if not filters[filterId] then
		filters[filterId] = {}
	end
	return filters[filterId]
end

if not filters[currentPlaceId] or #filters[currentPlaceId] == 0 then
	filters[currentPlaceId] = {
		{ name = "Spawn Area", pos = {0, 5, 0} },
		{ name = "Waypoint 2", pos = {500, 10, 500} },
	}
	saveDatabase()
end

local function setButtonState(btn, bg, fg)
	if btn and btn.Parent then
		btn.BackgroundColor3 = bg
		if fg then btn.TextColor3 = fg end
	end
end

local function addDesktopHover(btn, normalBg, hoverBg, normalFg, hoverFg)
	if isMobile then return end
	btn.MouseEnter:Connect(function()
		setButtonState(btn, hoverBg, hoverFg or StudioTheme.text)
	end)
	btn.MouseLeave:Connect(function()
		setButtonState(btn, normalBg, normalFg or StudioTheme.text)
	end)
end

local function makeStudioButton(parent, text, w, h, bg, fg)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, h or BTN_H)
	b.BackgroundColor3 = bg or StudioTheme.btnBg
	b.Text = text
	b.TextColor3 = fg or StudioTheme.text
	b.TextSize = 12
	b.Font = ThemeFontSemibold
	b.AutoButtonColor = false
	b.BorderSizePixel = StudioTheme.borderSize or (StudioTheme.isModern and 0 or 1)
	b.BorderColor3 = StudioTheme.border
	if StudioTheme.isModern then
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
	end
	b.Parent = parent

	local defaultBg = bg or StudioTheme.btnBg
	local hoverBg = (bg == StudioTheme.blue and StudioTheme.blueHover)
		or (bg == StudioTheme.red and StudioTheme.redHover)
		or (bg == StudioTheme.green and StudioTheme.greenHover)
		or StudioTheme.btnHover
	if Design and StudioTheme.isModern then
		Design.button(b, defaultBg, hoverBg)
	else
		addDesktopHover(b, defaultBg, hoverBg, fg or StudioTheme.text, fg or StudioTheme.text)
	
	end
	return b
end

local function makeStudioTextBox(parent, text, width, height, placeholder, fontCode)
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, width or 60, 0, height or BTN_H)
	box.BackgroundColor3 = StudioTheme.insetBg
	box.Text = text or ""
	box.PlaceholderText = placeholder or ""
	box.PlaceholderColor3 = StudioTheme.textDim
	box.TextColor3 = StudioTheme.text
	box.TextSize = 12
	box.Font = fontCode and Enum.Font.Code or ThemeFont
	box.ClearTextOnFocus = false
	box.BorderSizePixel = 1
	box.BorderColor3 = StudioTheme.border
	box.Parent = parent
	return box
end

local panel = Instance.new("Frame")
panel.Name = "StudioCoordinatePanel"
panel.Size = UDim2.new(0, 660, 0, 290)
panel.Position = UDim2.new(0.5, -330, 0.5, -145)
panel.BackgroundColor3 = StudioTheme.windowBg
if StudioTheme.isModern then
    panel.BorderSizePixel = 0
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
    local s = Instance.new("UIStroke", panel)
    s.Color = StudioTheme.border
    s.Thickness = 1.2
else
    panel.BorderSizePixel = 1
    panel.BorderColor3 = StudioTheme.border
end
panel.Active = true
panel.ClipsDescendants = true
panel.Parent = screenGui
CTheme.attachCarbon(panel, TITLE_H, 1, 0.04, 0.24)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(MIN_W, MIN_H)
sizeConstraint.MaxSize = Vector2.new(MAX_W, MAX_H)
sizeConstraint.Parent = panel

local titleBar = Instance.new("Frame")
titleBar.Name = "StudioTitleBar"
titleBar.Size = UDim2.new(1, 0, 0, TITLE_H)
titleBar.BackgroundColor3 = StudioTheme.headerBg
titleBar.BorderSizePixel = StudioTheme.isModern and 0 or 1
titleBar.BorderColor3 = StudioTheme.border
titleBar.Parent = panel
if Design then Design.companion(panel, titleBar, StudioTheme, true) end
if StudioTheme.isModern then
	Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0, 8)
	local tbFill = Instance.new("Frame")
	tbFill.Size = UDim2.new(1, 0, 0, 8); tbFill.Position = UDim2.new(0, 0, 1, -8)
	tbFill.BackgroundColor3 = StudioTheme.headerBg; tbFill.BorderSizePixel = 0; tbFill.ZIndex = 1; tbFill.Parent = titleBar
end

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, -60, 1, 0)
title.Position = UDim2.new(0, 8, 0, 0)
title.Text = "Properties - Waypoints & Coordinates"
title.TextColor3 = StudioTheme.text
title.TextSize = 13
title.Font = ThemeFontSemibold
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.ZIndex = 2
title.Parent = titleBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = StudioTheme.isModern and UDim2.new(0, 22, 0, 18) or UDim2.new(0, 26, 1, 0)
closeBtn.Position = StudioTheme.isModern and UDim2.new(1, -26, 0, 4) or UDim2.new(1, -26, 0, 0)
closeBtn.BackgroundColor3 = StudioTheme.headerBg
closeBtn.BorderSizePixel = 0
closeBtn.Text = "X"
closeBtn.TextColor3 = StudioTheme.textMuted
closeBtn.Font = ThemeFontBold
closeBtn.TextSize = 12
closeBtn.ZIndex = 2
closeBtn.Parent = titleBar
if StudioTheme.isModern then
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 4)
end

closeBtn.MouseEnter:Connect(function()
	closeBtn.BackgroundColor3 = StudioTheme.red
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
end)
closeBtn.MouseLeave:Connect(function()
	closeBtn.BackgroundColor3 = StudioTheme.headerBg
	closeBtn.TextColor3 = StudioTheme.textMuted
end)

-- Standalone copies can run without the NexOs UI module.
local bindPointer = (VH and VH.UI and VH.UI.bindPointer) or function(handle, service, begin, move, finish)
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

local startPosition
bindPointer(titleBar, UserInputService, function()
    startPosition = panel.Position
end, function(_, delta)
    panel.Position = startPosition + UDim2.fromOffset(delta.X, delta.Y)
end)

local content = Instance.new("Frame")
content.Size = UDim2.new(1, -8, 1, -(TITLE_H + FOOTER_H + 8))
content.Position = UDim2.new(0, 4, 0, TITLE_H + 4)
content.BackgroundTransparency = 1
content.Parent = panel

local ribbon = Instance.new("Frame")
ribbon.Name = "StudioRibbon"
ribbon.Size = UDim2.new(1, 0, 0, RIBBON_H)
ribbon.BackgroundColor3 = StudioTheme.panelAlt
ribbon.BackgroundTransparency = StudioTheme.isModern and 0.24 or 0
ribbon.BorderSizePixel = StudioTheme.isModern and 0 or 1
ribbon.BorderColor3 = StudioTheme.border
ribbon.Parent = content

local filterLabel = Instance.new("TextLabel")
filterLabel.BackgroundTransparency = 1
filterLabel.Size = UDim2.new(0, 52, 0, 22)
filterLabel.Position = UDim2.new(0, 6, 0, 6)
filterLabel.Text = "Place ID:"
filterLabel.TextColor3 = StudioTheme.textMuted
filterLabel.TextSize = 12
filterLabel.Font = ThemeFontSemibold
filterLabel.TextXAlignment = Enum.TextXAlignment.Left
filterLabel.Parent = ribbon

local filterBox = makeStudioTextBox(ribbon, currentFilterId, 120, 22, "Target PlaceId", true)
filterBox.Position = UDim2.new(0, 60, 0, 6)

local currentGameBtn = makeStudioButton(ribbon, "Current", 64, 22, StudioTheme.btnBg, StudioTheme.text)
currentGameBtn.Position = UDim2.new(0, 186, 0, 6)

local divider1 = Instance.new("Frame")
divider1.Size = UDim2.new(0, 1, 0, 20)
divider1.Position = UDim2.new(0, 256, 0, 7)
divider1.BackgroundColor3 = StudioTheme.borderSubtle
divider1.BorderSizePixel = 0
divider1.Parent = ribbon

local addCoordBtn = makeStudioButton(ribbon, "+ Waypoint", 88, 22, StudioTheme.blue, Color3.fromRGB(255, 255, 255))
addCoordBtn.Position = UDim2.new(0, 264, 0, 6)

local alternateBtn = makeStudioButton(ribbon, "Cycle Next", 76, 22, StudioTheme.btnBg, StudioTheme.yellow)
alternateBtn.Position = UDim2.new(0, 358, 0, 6)

local infoLabel = Instance.new("TextLabel")
infoLabel.BackgroundTransparency = 1
infoLabel.Size = UDim2.new(1, -450, 0, 22)
infoLabel.Position = UDim2.new(0, 444, 0, 6)
infoLabel.Text = ""
infoLabel.TextColor3 = StudioTheme.textMuted
infoLabel.TextSize = 12
infoLabel.Font = ThemeFont
infoLabel.TextXAlignment = Enum.TextXAlignment.Right
infoLabel.Parent = ribbon

local categoryBar = Instance.new("Frame")
categoryBar.Size = UDim2.new(1, 0, 0, 20)
categoryBar.Position = UDim2.new(0, 0, 0, RIBBON_H + 3)
categoryBar.BackgroundColor3 = StudioTheme.panelBg
categoryBar.BackgroundTransparency = StudioTheme.isModern and 0.24 or 0
categoryBar.BorderSizePixel = StudioTheme.isModern and 0 or 1
categoryBar.BorderColor3 = StudioTheme.border
categoryBar.Parent = content

local catArrow = Instance.new("TextLabel")
catArrow.BackgroundTransparency = 1
catArrow.Size = UDim2.new(0, 16, 1, 0)
catArrow.Position = UDim2.new(0, 4, 0, 0)
catArrow.Text = "v"
catArrow.TextColor3 = StudioTheme.textMuted
catArrow.TextSize = 10
catArrow.Font = ThemeFontBold
catArrow.Parent = categoryBar

local catTitle = Instance.new("TextLabel")
catTitle.BackgroundTransparency = 1
catTitle.Size = UDim2.new(1, -24, 1, 0)
catTitle.Position = UDim2.new(0, 18, 0, 0)
catTitle.Text = "Active Waypoints Table"
catTitle.TextColor3 = StudioTheme.text
catTitle.TextSize = 11
catTitle.Font = ThemeFontBold
catTitle.TextXAlignment = Enum.TextXAlignment.Left
catTitle.Parent = categoryBar

local listViewport = Instance.new("Frame")
listViewport.Name = "StudioListViewport"
listViewport.Size = UDim2.new(1, 0, 1, -(RIBBON_H + 26))
listViewport.Position = UDim2.new(0, 0, 0, RIBBON_H + 25)
listViewport.BackgroundColor3 = StudioTheme.insetBg
listViewport.BackgroundTransparency = StudioTheme.isModern and 0.38 or 0
listViewport.BorderSizePixel = StudioTheme.isModern and 0 or 1
listViewport.BorderColor3 = StudioTheme.border
listViewport.ClipsDescendants = true
listViewport.Parent = content
if StudioTheme.isModern then
	Instance.new("UICorner", listViewport).CornerRadius = UDim.new(0, 6)
	local vs = Instance.new("UIStroke", listViewport); vs.Color = StudioTheme.border; vs.Thickness = 1
end

local rowsHolder = Instance.new("Frame")
rowsHolder.Size = UDim2.new(1, 0, 1, 0)
rowsHolder.BackgroundTransparency = 1
rowsHolder.Parent = listViewport

local listLayout = Instance.new("UIListLayout")
listLayout.FillDirection = Enum.FillDirection.Vertical
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 4)
listLayout.Parent = rowsHolder

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 4)
padding.PaddingBottom = UDim.new(0, 4)
padding.PaddingLeft = UDim.new(0, 4)
padding.PaddingRight = UDim.new(0, 4)
padding.Parent = rowsHolder

local scrollUpBtn = makeStudioButton(listViewport, "^", 20, 18, StudioTheme.headerBg, StudioTheme.text)
scrollUpBtn.Position = UDim2.new(1, -23, 0, 3)

local scrollDownBtn = makeStudioButton(listViewport, "v", 20, 18, StudioTheme.headerBg, StudioTheme.text)
scrollDownBtn.Position = UDim2.new(1, -23, 0, 23)

local footer = Instance.new("Frame")
footer.Name = "StudioFooter"
footer.Size = UDim2.new(1, 0, 0, FOOTER_H)
footer.Position = UDim2.new(0, 0, 1, -FOOTER_H)
footer.BackgroundColor3 = StudioTheme.headerBg
footer.BackgroundTransparency = 0
footer.BorderSizePixel = StudioTheme.isModern and 0 or 1
footer.BorderColor3 = StudioTheme.border
footer.Parent = panel
if StudioTheme.isModern then
	Instance.new("UICorner", footer).CornerRadius = UDim.new(0, 8)
	local ftFill = Instance.new("Frame")
	ftFill.Size = UDim2.new(1, 0, 0, 8); ftFill.Position = UDim2.new(0, 0, 0, 0)
	ftFill.BackgroundColor3 = StudioTheme.headerBg; ftFill.BorderSizePixel = 0; ftFill.ZIndex = 1; ftFill.Parent = footer
end

local saveStatus = Instance.new("TextLabel")
saveStatus.BackgroundTransparency = 1
saveStatus.Size = UDim2.new(1, -40, 1, 0)
saveStatus.Position = UDim2.new(0, 8, 0, 0)
saveStatus.Text = canFileIO() and ("Database: " .. SAVE_FILE .. " (Active)") or "File save unavailable in this executor"
saveStatus.TextColor3 = StudioTheme.textDim
saveStatus.TextSize = 11
saveStatus.Font = ThemeFont
saveStatus.TextXAlignment = Enum.TextXAlignment.Left
saveStatus.ZIndex = 2
saveStatus.Parent = footer

local resizeGrip = Instance.new("TextButton")
resizeGrip.Size = UDim2.new(0, 18, 0, 18)
resizeGrip.AnchorPoint = Vector2.new(1, 1)
resizeGrip.Position = StudioTheme.isModern and UDim2.new(1, -4, 1, -2) or UDim2.new(1, -1, 1, -1)
resizeGrip.BackgroundColor3 = StudioTheme.headerBg
resizeGrip.BackgroundTransparency = StudioTheme.isModern and 1 or 0
resizeGrip.BorderSizePixel = 0
resizeGrip.Text = "//"
resizeGrip.TextColor3 = StudioTheme.textDim
resizeGrip.TextSize = 11
resizeGrip.Font = ThemeFontBold
resizeGrip.ZIndex = 3
resizeGrip.Parent = panel

local startSize
bindPointer(resizeGrip, UserInputService, function()
    startSize = Vector2.new(panel.Size.X.Offset, panel.Size.Y.Offset)
end, function(_, delta)
    local fit = panel:FindFirstChild("ViewportFit")
    delta = delta / (fit and fit.Scale or 1)
    panel.Size = UDim2.fromOffset(clamp(startSize.X + delta.X, MIN_W, MAX_W),
        clamp(startSize.Y + delta.Y, MIN_H, MAX_H))
end)

local function getActiveList()
	return ensureFilterExists(currentFilterId)
end

local function getVisibleCapacity()
	local fit = panel:FindFirstChild("ViewportFit")
	local usableHeight = math.max(0, listViewport.AbsoluteSize.Y / (fit and fit.Scale or 1) - 8)
	return math.max(1, math.floor(usableHeight / (ROW_H + 4)))
end

local function getCurrentHRP()
	local char = player.Character or player.CharacterAdded:Wait()
	return char:FindFirstChild("HumanoidRootPart")
end

local function teleportToEntry(entry)
	local hrp = getCurrentHRP()
	if not hrp then return end
	hrp.CFrame = CFrame.new(entry.pos[1], entry.pos[2], entry.pos[3])
end

local function updateInfo()
	local list = getActiveList()
	local capacity = getVisibleCapacity()
	local maxStart = math.max(1, #list - capacity + 1)

	scrollIndex = clamp(scrollIndex, 1, maxStart)
	infoLabel.Text = string.format("Filter: %s  |  Entries: %d", currentFilterId, #list)
	scrollUpBtn.Visible = #list > capacity
	scrollDownBtn.Visible = #list > capacity
end

local function saveRow(row)
	row.entry.name = row.nameBox.Text ~= "" and row.nameBox.Text or "Waypoint"
	row.entry.pos = {
		tonumber(row.xBox.Text) or 0,
		tonumber(row.yBox.Text) or 0,
		tonumber(row.zBox.Text) or 0,
	}
end

local function saveAllRows()
	for _, row in ipairs(rowRefs) do
		saveRow(row)
	end
	saveDatabase()
end

local function rebuildRows()
	for _, row in ipairs(rowRefs) do
		if row.frame and row.frame.Parent then
			row.frame:Destroy()
		end
	end
	table.clear(rowRefs)

	local list = getActiveList()
	local capacity = getVisibleCapacity()
	local maxStart = math.max(1, #list - capacity + 1)
	scrollIndex = clamp(scrollIndex, 1, maxStart)

	local lastIndex = math.min(#list, scrollIndex + capacity - 1)

	for i = scrollIndex, lastIndex do
		local entry = list[i]
		local isAlt = (i % 2 == 0)

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, ROW_H)
		row.BackgroundColor3 = isAlt and StudioTheme.panelBg or StudioTheme.windowBg
		row.BorderSizePixel = 1
		row.BorderColor3 = StudioTheme.border
		row.Parent = rowsHolder

		local ind = Instance.new("Frame")
		ind.Size = UDim2.new(0, 3, 1, 0)
		ind.BackgroundColor3 = StudioTheme.blue
		ind.BorderSizePixel = 0
		ind.Parent = row

		local nameTag = Instance.new("TextLabel")
		nameTag.BackgroundTransparency = 1
		nameTag.Size = UDim2.new(0, 38, 0, 20)
		nameTag.Position = UDim2.new(0, 8, 0, 3)
		nameTag.Text = "Name:"
		nameTag.TextColor3 = StudioTheme.textMuted
		nameTag.TextSize = 11
		nameTag.Font = ThemeFontSemibold
		nameTag.TextXAlignment = Enum.TextXAlignment.Left
		nameTag.Parent = row

		local nameBox = makeStudioTextBox(row, entry.name, 140, 20, "Waypoint Name", false)
		nameBox.Position = UDim2.new(0, 48, 0, 3)

		local renameBtn = makeStudioButton(row, "Rename", 54, 20, StudioTheme.btnBg, StudioTheme.text)
		renameBtn.Position = UDim2.new(0, 194, 0, 3)

		local xLbl = Instance.new("TextLabel")
		xLbl.BackgroundTransparency = 1
		xLbl.Size = UDim2.new(0, 14, 0, 20)
		xLbl.Position = UDim2.new(0, 8, 0, 26)
		xLbl.Text = "X:"
		xLbl.TextColor3 = StudioTheme.textDim
		xLbl.TextSize = 11
		xLbl.Font = ThemeFontBold
		xLbl.Parent = row

		local xBox = makeStudioTextBox(row, tostring(entry.pos[1]), 50, 20, "0", true)
		xBox.Position = UDim2.new(0, 24, 0, 26)

		local yLbl = Instance.new("TextLabel")
		yLbl.BackgroundTransparency = 1
		yLbl.Size = UDim2.new(0, 14, 0, 20)
		yLbl.Position = UDim2.new(0, 80, 0, 26)
		yLbl.Text = "Y:"
		yLbl.TextColor3 = StudioTheme.textDim
		yLbl.TextSize = 11
		yLbl.Font = ThemeFontBold
		yLbl.Parent = row

		local yBox = makeStudioTextBox(row, tostring(entry.pos[2]), 50, 20, "0", true)
		yBox.Position = UDim2.new(0, 96, 0, 26)

		local zLbl = Instance.new("TextLabel")
		zLbl.BackgroundTransparency = 1
		zLbl.Size = UDim2.new(0, 14, 0, 20)
		zLbl.Position = UDim2.new(0, 152, 0, 26)
		zLbl.Text = "Z:"
		zLbl.TextColor3 = StudioTheme.textDim
		zLbl.TextSize = 11
		zLbl.Font = ThemeFontBold
		zLbl.Parent = row

		local zBox = makeStudioTextBox(row, tostring(entry.pos[3]), 50, 20, "0", true)
		zBox.Position = UDim2.new(0, 168, 0, 26)

		local currentBtn = makeStudioButton(row, "Get Pos", 58, 20, StudioTheme.btnBg, StudioTheme.text)
		currentBtn.Position = UDim2.new(0, 224, 0, 26)

		local tpBtn = makeStudioButton(row, "Teleport", 62, 20, StudioTheme.blue, Color3.fromRGB(255, 255, 255))
		tpBtn.Position = UDim2.new(0, 288, 0, 26)

		local delBtn = makeStudioButton(row, "Delete", 52, 20, StudioTheme.btnBg, StudioTheme.red)
		delBtn.Position = UDim2.new(0, 356, 0, 26)

		local rowRef = {
			frame = row,
			entry = entry,
			nameBox = nameBox,
			xBox = xBox,
			yBox = yBox,
			zBox = zBox,
		}

		for _, box in ipairs({nameBox, xBox, yBox, zBox}) do
			box.FocusLost:Connect(function()
				saveRow(rowRef)
				saveDatabase()
				updateInfo()
			end)
		end

		renameBtn.Activated:Connect(function()
			saveRow(rowRef)
			entry.name = nameBox.Text ~= "" and nameBox.Text or ("Waypoint " .. i)
			nameBox.Text = entry.name
			saveDatabase()
			updateInfo()
		end)

		currentBtn.Activated:Connect(function()
			local hrp = getCurrentHRP()
			if not hrp then return end
			xBox.Text = tostring(roundPos(hrp.Position.X))
			yBox.Text = tostring(roundPos(hrp.Position.Y))
			zBox.Text = tostring(roundPos(hrp.Position.Z))
			saveRow(rowRef)
			saveDatabase()
			updateInfo()
		end)

		tpBtn.Activated:Connect(function()
			saveRow(rowRef)
			saveDatabase()
			teleportToEntry(entry)
		end)

		delBtn.Activated:Connect(function()
			table.remove(list, i)
			if nextAlternateIndex > #list then
				nextAlternateIndex = 1
			end
			saveDatabase()
			rebuildRows()
		end)

		table.insert(rowRefs, rowRef)
	end

	updateInfo()
end

local function loadFilter(filterId)
	saveAllRows()
	currentFilterId = tostring(filterId or ""):gsub("%s+", "")
	if currentFilterId == "" then
		currentFilterId = currentPlaceId
	end
	filterBox.Text = currentFilterId
	ensureFilterExists(currentFilterId)
	scrollIndex = 1
	if nextAlternateIndex > #getActiveList() then
		nextAlternateIndex = 1
	end
	rebuildRows()
end

currentGameBtn.Activated:Connect(function()
	loadFilter(currentPlaceId)
end)

filterBox.FocusLost:Connect(function()
	local typed = tostring(filterBox.Text or ""):gsub("%s+", "")
	if typed == "" then
		typed = currentPlaceId
	end
	loadFilter(typed)
end)

addCoordBtn.Activated:Connect(function()
	saveAllRows()
	local list = getActiveList()
	table.insert(list, {
		name = "Waypoint " .. tostring(#list + 1),
		pos = {0, 0, 0},
	})
	saveDatabase()
	rebuildRows()
end)

alternateBtn.Activated:Connect(function()
	saveAllRows()
	local list = getActiveList()
	if #list == 0 then return end

	if nextAlternateIndex > #list then
		nextAlternateIndex = 1
	end

	local entry = list[nextAlternateIndex]
	teleportToEntry(entry)

	nextAlternateIndex = nextAlternateIndex + 1
	if nextAlternateIndex > #list then
		nextAlternateIndex = 1
	end
end)

scrollUpBtn.Activated:Connect(function()
	local capacity = getVisibleCapacity()
	local list = getActiveList()
	if #list <= capacity then return end
	scrollIndex = math.max(1, scrollIndex - 1)
	rebuildRows()
end)

scrollDownBtn.Activated:Connect(function()
	local capacity = getVisibleCapacity()
	local list = getActiveList()
	if #list <= capacity then return end
	local maxStart = math.max(1, #list - capacity + 1)
	scrollIndex = math.min(maxStart, scrollIndex + 1)
	rebuildRows()
end)

listViewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	rebuildRows()
end)

loadFilter(currentPlaceId)

local function showGui()
	screenGui.Enabled = true
	uiVisible = true
	if reopenButton then
		reopenButton.Visible = false
	end
end

local reopenLayer = Instance.new("ScreenGui")
reopenLayer.Name = "CoordinateReopenLayer"
reopenLayer.ResetOnSpawn = false
reopenLayer.DisplayOrder = screenGui.DisplayOrder
reopenLayer.Parent = targetGuiParent
screenGui.Destroying:Connect(function() reopenLayer:Destroy() end)

local function hideGui()
	screenGui.Enabled = false
	uiVisible = false

	if isMobile then
		if not reopenButton or not reopenButton.Parent then
			reopenButton = makeStudioButton(reopenLayer, "P", 28, 28, StudioTheme.headerBg, StudioTheme.text)
			reopenButton.Name = "CoordinateReopenBtn"
			reopenButton.Size = UDim2.new(0, 28, 0, 28)
			reopenButton.Position = UDim2.new(1, -34, 1, -34)
			reopenButton.AnchorPoint = Vector2.new(1, 1)
			reopenButton.ZIndex = 400

			local startPos, moved
			bindPointer(reopenButton, UserInputService, function()
				startPos, moved = reopenButton.Position, false
			end, function(_, delta)
				if delta.Magnitude > 6 then moved = true end
				if moved then reopenButton.Position = startPos + UDim2.fromOffset(delta.X, delta.Y) end
			end, function(cancelled)
				if not cancelled and not moved then showGui() end
			end)
		else
			reopenButton.Visible = true
		end
	end
end

closeBtn.Activated:Connect(hideGui)

if not isMobile then
	local keyConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.RightShift then
			if uiVisible then
				hideGui()
			else
				showGui()
			end
		end
	end)
	table.insert(activeConnections, keyConn)
end

if StudioTheme.isModern then
	task.spawn(function()
		local lastSig = ""
		while CTheme.running and screenGui and screenGui.Parent do
			task.wait(0.3)
			local st = VH and VH.State
			local curS = st and st.S
			local c = st and st.currentThemeColor
			local carbTint = (VH and VH.UI and VH.UI.getCarbonTintColor) and VH.UI.getCarbonTintColor() or Color3.fromRGB(255, 255, 255)
			local sig = tostring(c) .. "|" .. tostring(carbTint) .. "|" .. tostring((not curS) or (curS.PanelCarbonBg ~= false)) .. "|" .. tostring(curS and curS.UITransparencyMode or "Classic") .. "|" .. tostring(curS and curS.UITextOutlineMode or "Black Outline")
			if sig ~= lastSig then
				lastSig = sig
				if c and (c.R > 0 or c.G > 0 or c.B > 0) then StudioTheme.blue = c end
				local showCarb = (not curS) or (curS.PanelCarbonBg ~= false)
				local isGlass = curS and curS.UITransparencyMode == "See-Through"
				if panel and panel.Parent then
					panel.BackgroundTransparency = isGlass and (showCarb and 0.14 or 0.24) or 0
				end
				for _, t in ipairs(CTheme.targets) do
					if t.img and t.img.Parent then
						t.img.Visible = showCarb and (t.img.Image ~= "")
						t.img.ImageTransparency = isGlass and t.glass or t.classic
						t.img.ImageColor3 = carbTint
					end
				end
				if screenGui then
					CTheme.refreshOutlines(curS)
				end
			end
		end
	end)
end

env._CoordinateGuiCleanup = function()
	reopenLayer:Destroy()
	CTheme.running = false
	for _, conn in ipairs(activeConnections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(activeConnections)
	cleanAllPreviousInstances({
		"AttackUI",
		"CoordinateUI",
		"StudioCoordinatePanel",
		"CoordinateReopenBtn"
	})
end
