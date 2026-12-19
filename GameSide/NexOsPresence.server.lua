-- Pegar en ServerScriptService de TU juego (Script normal, no LocalScript).
-- El cliente NexOs avisa por RemoteEvent; el servidor valida y dibuja la etiqueta sobre la cabeza,
-- visible para todos los jugadores. El servidor es la autoridad: el cliente no puede ocultarla.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local remote = RS:FindFirstChild("NexOsPresence") or Instance.new("RemoteEvent")
remote.Name = "NexOsPresence"
remote.Parent = RS

local TAG_TEXT = "NEXOS"
local ACCENT = Color3.fromRGB(80, 200, 220)
local announced, lastFire = {}, {}

local function buildTag(head)
	if head:FindFirstChild("NexOsTag") then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "NexOsTag"
	bb.Adornee = head
	bb.Size = UDim2.fromOffset(78, 18)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	bb.MaxDistance = 70
	bb.ResetOnSpawn = false

	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
	f.BackgroundTransparency = 0.25
	f.BorderSizePixel = 0
	f.Parent = bb
	Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
	local st = Instance.new("UIStroke", f)
	st.Color = ACCENT
	st.Thickness = 1

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(6, 6)
	dot.Position = UDim2.new(0, 8, 0.5, -3)
	dot.BackgroundColor3 = ACCENT
	dot.BorderSizePixel = 0
	dot.Parent = f
	Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -22, 1, 0)
	lbl.Position = UDim2.fromOffset(18, 0)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Text = TAG_TEXT
	lbl.Parent = f
	bb.Parent = head
end

local function apply(plr)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if head then buildTag(head) end
end

remote.OnServerEvent:Connect(function(plr, version)
	local now = os.clock()
	if lastFire[plr] and now - lastFire[plr] < 5 then return end -- anti-spam
	lastFire[plr] = now
	if typeof(version) ~= "string" or #version > 16 then return end
	announced[plr] = true
	plr:SetAttribute("NexOsUser", true)
	apply(plr)
end)

local function onChar(plr)
	plr.CharacterAdded:Connect(function(char)
		if announced[plr] then
			char:WaitForChild("Head", 5)
			apply(plr)
		end
	end)
end
for _, p in ipairs(Players:GetPlayers()) do onChar(p) end
Players.PlayerAdded:Connect(onChar)
Players.PlayerRemoving:Connect(function(p) announced[p] = nil; lastFire[p] = nil end)
