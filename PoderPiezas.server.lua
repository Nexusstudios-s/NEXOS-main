-- PoderPiezas: Script (de servidor) para TU juego. Ponlo en ServerScriptService desde Roblox Studio.
-- Crea en Workspace una carpeta llamada "PiezasPoder" y mete ahi las piezas (sin Anchored).
-- Comandos en el chat (solo el dueño del juego): !girar  !quietas  !explotar  !soltar
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
if not RunService:IsServer() then return end

local carpeta = workspace:WaitForChild("PiezasPoder")
local RADIO, ALTURA, VELOCIDAD, FUERZA = 14, 3, 1.5, 120

local conexion, angulo = nil, 0

local function piezas()
	local lista = {}
	for _, p in ipairs(carpeta:GetDescendants()) do
		if p:IsA("BasePart") then table.insert(lista, p) end
	end
	return lista
end

local function esDueno(player)
	if game.CreatorType == Enum.CreatorType.Group then
		local ok, rango = pcall(player.GetRankInGroup, player, game.CreatorId)
		return ok and rango == 255
	end
	return player.UserId == game.CreatorId or RunService:IsStudio()
end

local function parar()
	if conexion then conexion:Disconnect(); conexion = nil end
end

local function girar(player)
	parar()
	conexion = RunService.Heartbeat:Connect(function(dt)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then return end
		angulo += dt * VELOCIDAD
		local lista = piezas()
		for i, p in ipairs(lista) do
			local a = angulo + (i / #lista) * math.pi * 2
			p.Anchored = true
			p.CanCollide = false
			p.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(a) * RADIO, ALTURA, math.sin(a) * RADIO))
				* CFrame.Angles(a, a, 0)
		end
	end)
end

local function quietas()
	parar()
	for _, p in ipairs(piezas()) do
		p.Anchored = true
		p.CanCollide = true
	end
end

local function soltar(impulso, centro)
	parar()
	for _, p in ipairs(piezas()) do
		p.Anchored = false
		p.CanCollide = true
		if impulso then
			local dir = (p.Position - centro) + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5) * 4
			p.AssemblyLinearVelocity = dir.Unit * FUERZA
		end
	end
end

local function conectar(player)
	player.Chatted:Connect(function(msg)
		if not esDueno(player) then return end
		msg = msg:lower()
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if msg == "!girar" then girar(player)
		elseif msg == "!quietas" then quietas()
		elseif msg == "!explotar" and root then soltar(true, root.Position)
		elseif msg == "!soltar" then soltar(false) end
	end)
end

Players.PlayerAdded:Connect(conectar)
for _, p in ipairs(Players:GetPlayers()) do conectar(p) end
