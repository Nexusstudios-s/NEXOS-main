--== VoidHub · Combat / Fling ==--

local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local moduleButtons = UI.moduleButtons

local getHRP = Utils.getHRP
local registerModule = UI.registerModule
local addToggleOption = UI.addToggleOption
local addSliderOption = UI.addSliderOption

local saveConfig = VH.Config.saveConfig

local KICK_ANIM_ID = "rbxassetid://136243915274013"

S.FlingActive = S.FlingActive or false
S.FlingAllActive = S.FlingAllActive or false
S.WalkFling = S.WalkFling or false
S.FlingNoclip = S.FlingNoclip ~= false
S.FlingKickActive = S.FlingKickActive or false
S.FlingKickAnim = S.FlingKickAnim ~= false
S.FlingKickRadius = S.FlingKickRadius or 12
S.FlingKickForce = S.FlingKickForce or 500
S.FlingKickAnchor = S.FlingKickAnchor == true
S.WalkFlingRadius = S.WalkFlingRadius or 7
S.FlingPower = S.FlingPower or 100000

local flingAllTarget = nil
local kickTrack = nil

local function hrpOf(plr)
	local char = plr and plr.Character
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
end

local function isAlive(hrp)
	local hum = hrp and hrp.Parent and hrp.Parent:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

local function nearestPlayer(maxDist)
	local hrp = getHRP()
	if not hrp then return nil end
	local best, bestDist = nil, nil
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local thrp = hrpOf(plr)
			if thrp and isAlive(thrp) then
				local dist = (thrp.Position - hrp.Position).Magnitude
				if dist <= (maxDist or math.huge) and (bestDist == nil or dist < bestDist) then
					best, bestDist = plr, dist
				end
			end
		end
	end
	return best
end

local function fling(hrp)
	if not isAlive(hrp) then return end
	local power = S.FlingPower or 100000
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = hrp.CFrame * CFrame.Angles(
			math.rad(math.random(-180, 180)),
			math.rad(math.random(-180, 180)),
			math.rad(math.random(-180, 180))
		)
		hrp.AssemblyAngularVelocity = Vector3.new(power, power, power)
		hrp.AssemblyLinearVelocity = Vector3.new(0, power, 0)
	end)
end

local function push(hrp, dir, force)
	if not isAlive(hrp) then return end
	pcall(function()
		hrp.AssemblyLinearVelocity = dir * force + Vector3.new(0, 120, 0)
		hrp.AssemblyAngularVelocity = Vector3.new(
			math.random(-300, 300),
			math.random(-600, 600),
			math.random(-300, 300)
		)
	end)
end

local function disableButtons(...)
	for _, name in ipairs({ ... }) do
		local btn = moduleButtons and moduleButtons[name]
		if btn and btn.SetActive then btn.SetActive(false) end
	end
end

local function applyNoclip(hrp)
	if S.FlingNoclip ~= false then hrp.CanCollide = false end
end

local function resetLocal()
	local hrp = getHRP()
	if not hrp then return end
	pcall(function()
		hrp.Anchored = false
		hrp.CanCollide = true
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		if S.LastSafePosition then hrp.CFrame = S.LastSafePosition end
	end)
	task.wait(0.05)
	if hrp:IsDescendantOf(game) then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
end

local function playKick()
	kickTrack = nil
	if S.FlingKickAnim == false then return end
	local hrp = getHRP()
	local char = hrp and hrp.Parent
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = KICK_ANIM_ID
	local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
	if not ok or not track then return end
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Action4
	track:Play(0.05)
	kickTrack = track
end

local function stopKick()
	if kickTrack then
		pcall(function() kickTrack:Stop(0.1) end)
		kickTrack = nil
	end
end

--== Fling Player ==--

registerModule("Combat", "Fling Player", 20, 30, true, S.FlingActive, function(v)
	S.FlingActive = v
	if v then
		S.FlingAllActive = false
		S.WalkFling = false
		S.FlingKickActive = false
		disableButtons("Fling All", "Walk Fling", "Fling Kick")
		stopKick()
		if not S.FlingTarget or not S.FlingTarget.Character then
			S.FlingTarget = nearestPlayer(500)
		end
	else
		S.FlingTarget = nil
		task.spawn(resetLocal)
	end
	saveConfig()
end, function(drawer)
	addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
		S.FlingNoclip = v
		saveConfig()
	end)
	addToggleOption(drawer, "Auto elegir cercano", S.FlingAutoTarget == true, function(v)
		S.FlingAutoTarget = v
		saveConfig()
	end)
end, false)

RunService.Heartbeat:Connect(function()
	if not S.FlingActive then return end
	local hrp = getHRP()
	if not hrp then return end
	applyNoclip(hrp)

	if S.FlingAutoTarget or not S.FlingTarget or not S.FlingTarget.Character then
		S.FlingTarget = nearestPlayer(500)
	end

	local target = S.FlingTarget
	local thrp = target and hrpOf(target)
	if thrp then fling(thrp) end
end)

--== Walk Fling ==--

registerModule("Combat", "Walk Fling", 20, 40, true, S.WalkFling, function(v)
	S.WalkFling = v
	if v then
		S.FlingActive = false
		S.FlingAllActive = false
		S.FlingKickActive = false
		S.FlingTarget = nil
		disableButtons("Fling Player", "Fling All", "Fling Kick")
		stopKick()
	else
		task.spawn(resetLocal)
	end
	saveConfig()
end, function(drawer)
	addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
		S.FlingNoclip = v
		saveConfig()
	end)
	if addSliderOption then
		pcall(addSliderOption, drawer, "Radio", 3, 25, S.WalkFlingRadius or 7, function(v)
			S.WalkFlingRadius = v
			saveConfig()
		end)
	end
end, false)

RunService.Heartbeat:Connect(function()
	if not S.WalkFling then return end
	local hrp = getHRP()
	if not hrp then return end
	applyNoclip(hrp)

	local myPos = hrp.Position
	local radius = S.WalkFlingRadius or 7

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local thrp = hrpOf(plr)
			if thrp and isAlive(thrp) and (thrp.Position - myPos).Magnitude <= radius then
				fling(thrp)
			end
		end
	end
end)

--== Fling All ==--

registerModule("Combat", "Fling All", 20, 50, true, S.FlingAllActive, function(v)
	S.FlingAllActive = v
	if v then
		S.FlingActive = false
		S.WalkFling = false
		S.FlingKickActive = false
		S.FlingTarget = nil
		disableButtons("Fling Player", "Walk Fling", "Fling Kick")
		stopKick()
	else
		flingAllTarget = nil
		task.spawn(resetLocal)
	end
	saveConfig()
end, function(drawer)
	addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
		S.FlingNoclip = v
		saveConfig()
	end)
end, false)

RunService.Heartbeat:Connect(function()
	if not S.FlingAllActive then return end
	local hrp = getHRP()
	if not hrp then return end
	applyNoclip(hrp)

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local thrp = hrpOf(plr)
			if thrp then fling(thrp) end
		end
	end
end)

--== Fling Kick ==--

registerModule("Combat", "Fling Kick", 20, 70, true, S.FlingKickActive, function(v)
	S.FlingKickActive = v
	if v then
		S.FlingActive = false
		S.FlingAllActive = false
		S.WalkFling = false
		S.FlingTarget = nil
		disableButtons("Fling Player", "Fling All", "Walk Fling")
		task.spawn(playKick)
	else
		stopKick()
		task.spawn(resetLocal)
	end
	saveConfig()
end, function(drawer)
	addToggleOption(drawer, "Fling Noclip", S.FlingNoclip ~= false, function(v)
		S.FlingNoclip = v
		saveConfig()
	end)
	addToggleOption(drawer, "Animación de patada", S.FlingKickAnim ~= false, function(v)
		S.FlingKickAnim = v
		if not v then
			stopKick()
		elseif S.FlingKickActive then
			task.spawn(playKick)
		end
		saveConfig()
	end)
	addToggleOption(drawer, "Anclar al patear", S.FlingKickAnchor == true, function(v)
		S.FlingKickAnchor = v
		local hrp = getHRP()
		if hrp and S.FlingKickActive then hrp.Anchored = v end
		saveConfig()
	end)
	if addSliderOption then
		pcall(addSliderOption, drawer, "Radio", 5, 40, S.FlingKickRadius or 12, function(v)
			S.FlingKickRadius = v
			saveConfig()
		end)
		pcall(addSliderOption, drawer, "Fuerza", 100, 2000, S.FlingKickForce or 500, function(v)
			S.FlingKickForce = v
			saveConfig()
		end)
	end
end, false)

RunService.Heartbeat:Connect(function()
	if not S.FlingKickActive then return end
	local hrp = getHRP()
	if not hrp then return end

	applyNoclip(hrp)
	if S.FlingKickAnchor then hrp.Anchored = true end

	local myPos = hrp.Position
	local radius = S.FlingKickRadius or 12
	local force = S.FlingKickForce or 500

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local thrp = hrpOf(plr)
			if thrp and thrp.Parent then
				local delta = thrp.Position - myPos
				local dist = delta.Magnitude
				if dist <= radius then
					local dir = dist > 0.25 and delta.Unit or Vector3.new(0, 1, 0)
					push(thrp, dir, force)
				end
			end
		end
	end
end)

--== Respawn ==--

LocalPlayer.CharacterAdded:Connect(function(char)
	char:WaitForChild("HumanoidRootPart", 5)
	if S.FlingKickActive then
		task.wait(0.2)
		playKick()
	end
end)