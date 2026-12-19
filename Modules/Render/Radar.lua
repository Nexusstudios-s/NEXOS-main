local VH = _G.VoidHub
local UI, S, Utils = VH.UI, VH.State.S, VH.Utils
local save = VH.Config.saveConfig
local sizeControl, rangeControl
local connections, allDrawings = {}, {}

local function release(obj)
	allDrawings[obj] = nil
	pcall(function() obj:Remove() end)
end

local function stop()
	for _, conn in ipairs(connections) do conn:Disconnect() end
	table.clear(connections)
	for obj in pairs(allDrawings) do release(obj) end
end
Utils.registerCleanup("Radar", stop)

local function setSize(value)
	S.RadarSize = math.clamp(math.round(value), 240, 720)
	if sizeControl then sizeControl.Set(S.RadarSize) end
end

local function radarBounds(w, h, size, full)
	if full then return w, h, 0, 0 end
	local side = math.min(size, w - 24, h - 24)
	return side, side, 12, h - side - 12
end

local function fail(err)
	stop()
	S.RadarActive = false
	local mod = UI.moduleButtons.Radar
	if mod then mod.SyncActive(false) end
	warn("[NexOs Radar] " .. tostring(err))
	Utils.notify("Radar unavailable. Check Drawing support.", Color3.fromRGB(239, 176, 86))
end

local function start()
	setSize(tonumber(S.RadarSize) or 320)
	S.RadarRange = math.clamp(tonumber(S.RadarRange) or 150, 60, 550)
	S.RadarOpacity = math.clamp(tonumber(S.RadarOpacity) or 74, 20, 100)
	assert(Drawing and Drawing.new, "Drawing unavailable")
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local Workspace = game:GetService("Workspace")

	local LocalPlayer = Players.LocalPlayer

	local CONFIG = {
		REGION_SCAN_RADIUS = 550,
		MIN_VIEW_RADIUS = 60,
		MAX_VIEW_RADIUS = 550,
		FAR_THRESHOLD_STUDS = 165,

		PULSE_INTERVAL = 1.75,
		WAVE_DURATION = 1.10,
		ECHO_PERSIST_TIME = 2.6,

		MAP_SCAN_INTERVAL = 0.35,
		GEOMETRY_RENDER_HZ = 30,
		MAX_STRUCTURES = 135,
		LINE_POOL_SIZE = 720,

		SLICE_2D_MIN_Y = -3.5,
		SLICE_2D_MAX_Y = 13.0,
		SLICE_3D_MIN_Y = -50.0,
		SLICE_3D_MAX_Y = 110.0,
	}

	local COLORS = {
		PITCH_BLACK = Color3.fromRGB(10, 11, 16),
		FRAME_BORDER = UI.PALETTE.Border,
		RETICLE_DIM = Color3.fromRGB(22, 36, 46),
		RETICLE_MID = Color3.fromRGB(34, 54, 68),
		RETICLE_TICK = Color3.fromRGB(115, 150, 172),
		WAVE_BEAM = VH.State.currentThemeColor or Color3.fromRGB(155, 126, 255),

		STRUCT_2D_EDGE = Color3.fromRGB(54, 155, 188),
		STRUCT_3D_TOP = Color3.fromRGB(64, 188, 226),
		STRUCT_3D_PILLAR = Color3.fromRGB(28, 86, 108),
		STRUCT_LIT = Color3.fromRGB(175, 252, 255),
		FLOOR_GRID = Color3.fromRGB(16, 46, 58),

		TARGET_LOS = Color3.fromRGB(0, 255, 127),
		TARGET_NLOS = Color3.fromRGB(255, 32, 58),
		TARGET_FAR = Color3.fromRGB(0, 225, 255),
		NAME_TEXT = Color3.fromRGB(242, 248, 255),
		SELF_COLOR = Color3.fromRGB(245, 250, 255),

		BTN_BG = UI.PALETTE.BgPanel,
		BTN_ACTIVE_BG = Color3.fromRGB(35, 36, 49),
	}

	local currentMode: "2D" | "3D" | "IMMERSIVE" = "3D"
	local visible = false

	local currentTiltAlpha = 1.0
	local panelSize = S.RadarSize
	local targetViewRadius = S.RadarRange
	local currentViewRadius = targetViewRadius

	local function newDraw(kind: string, props: {[string]: any}): any
		local obj = Drawing.new(kind)
		allDrawings[obj] = true
		for k, v in pairs(props) do
			obj[k] = v
		end
		obj.Visible = false
		return obj
	end

	local INSIDE, LEFT, RIGHT, BOTTOM, TOP = 0, 1, 2, 4, 8

	local function computeOutCode(x: number, y: number, xmin: number, ymin: number, xmax: number, ymax: number): number
		local code = INSIDE
		if x < xmin then
			code = bit32.bor(code, LEFT)
		elseif x > xmax then
			code = bit32.bor(code, RIGHT)
		end
		if y < ymin then
			code = bit32.bor(code, TOP)
		elseif y > ymax then
			code = bit32.bor(code, BOTTOM)
		end
		return code
	end

	local function clipLine2D(
		x0: number, y0: number, x1: number, y1: number,
		xmin: number, ymin: number, xmax: number, ymax: number
	): (boolean, number, number, number, number)
		local out0 = computeOutCode(x0, y0, xmin, ymin, xmax, ymax)
		local out1 = computeOutCode(x1, y1, xmin, ymin, xmax, ymax)

		while true do
			if bit32.bor(out0, out1) == 0 then
				return true, x0, y0, x1, y1
			elseif bit32.band(out0, out1) ~= 0 then
				return false, 0, 0, 0, 0
			else
				local x, y = 0, 0
				local outOut = out1 > out0 and out1 or out0

				if bit32.band(outOut, BOTTOM) ~= 0 then
					x = x0 + (x1 - x0) * (ymax - y0) / (y1 - y0)
					y = ymax
				elseif bit32.band(outOut, TOP) ~= 0 then
					x = x0 + (x1 - x0) * (ymin - y0) / (y1 - y0)
					y = ymin
				elseif bit32.band(outOut, RIGHT) ~= 0 then
					y = y0 + (y1 - y0) * (xmax - x0) / (x1 - x0)
					x = xmax
				elseif bit32.band(outOut, LEFT) ~= 0 then
					y = y0 + (y1 - y0) * (xmin - x0) / (x1 - x0)
					x = xmin
				end

				if outOut == out0 then
					x0, y0 = x, y
					out0 = computeOutCode(x0, y0, xmin, ymin, xmax, ymax)
				else
					x1, y1 = x, y
					out1 = computeOutCode(x1, y1, xmin, ymin, xmax, ymax)
				end
			end
		end
	end

	local bgQuad = newDraw("Square", {
		Filled = true,
		Color = COLORS.PITCH_BLACK,
		Transparency = 0.94,
		ZIndex = 1,
		Visible = true,
	})

	local borderBox = newDraw("Square", {
		Filled = false,
		Color = COLORS.FRAME_BORDER,
		Thickness = 1,
		Transparency = 1,
		ZIndex = 15,
		Visible = true,
	})

	local hAxisLine = newDraw("Line", {
		Color = COLORS.RETICLE_DIM,
		Thickness = 1,
		Transparency = 0.85,
		ZIndex = 2,
		Visible = true,
	})

	local vAxisLine = newDraw("Line", {
		Color = COLORS.RETICLE_DIM,
		Thickness = 1,
		Transparency = 0.85,
		ZIndex = 2,
		Visible = true,
	})

	local RING_RATIOS = {0.25, 0.50, 0.75, 0.98}
	local RING_SEGMENTS = 48
	local ringLines: {{any}} = {}
	for rIdx = 1, #RING_RATIOS do
		ringLines[rIdx] = {}
		for sIdx = 1, RING_SEGMENTS do
			ringLines[rIdx][sIdx] = newDraw("Line", {
				Color = COLORS.RETICLE_MID,
				Thickness = 1,
				Transparency = 0.7,
				ZIndex = 2,
				Visible = true,
			})
		end
	end

	local waveLines: {any} = {}
	for sIdx = 1, RING_SEGMENTS do
		waveLines[sIdx] = newDraw("Line", {
			Color = COLORS.WAVE_BEAM,
			Thickness = 1.5,
			Transparency = 0.8,
			ZIndex = 5,
			Visible = false,
		})
	end

	local retH = newDraw("Line", { Color = COLORS.WAVE_BEAM, Thickness = 1, Transparency = 0.55, ZIndex = 14, Visible = false })
	local retV = newDraw("Line", { Color = COLORS.WAVE_BEAM, Thickness = 1, Transparency = 0.55, ZIndex = 14, Visible = false })

	local zoomTrackLine = newDraw("Line", { Color = COLORS.RETICLE_DIM, Thickness = 2, Transparency = 0.9, ZIndex = 14, Visible = true })
	local zoomFillLine = newDraw("Line", { Color = COLORS.WAVE_BEAM, Thickness = 2, Transparency = 0.9, ZIndex = 15, Visible = true })

	type ModeButton = {
		mode: string,
		label: string,
		bg: any,
		stroke: any,
		text: any,
		x: number,
		y: number,
		w: number,
		h: number,
	}

	local modeButtons: {ModeButton} = {}
	local buttonDefs: {{mode: string, label: string, w: number}} = {
		{ mode = "-", label = "-", w = 30 },
		{ mode = "+", label = "+", w = 30 },
		{ mode = "2D", label = "2D", w = 34 },
		{ mode = "3D", label = "3D", w = 34 },
		{ mode = "IMMERSIVE", label = "FULL", w = 46 },
	}

	for _, def in ipairs(buttonDefs) do
		local bg = newDraw("Square", {
			Filled = true,
			Color = COLORS.BTN_BG,
			Transparency = 0.92,
			ZIndex = 18,
			Visible = true,
		})
		local stroke = newDraw("Square", {
			Filled = false,
			Color = COLORS.FRAME_BORDER,
			Thickness = 1,
			Transparency = 1,
			ZIndex = 19,
			Visible = true,
		})
		local txt = newDraw("Text", {
			Text = def.label,
			Size = 13,
			Font = Drawing.Fonts and Drawing.Fonts.Monospace or 2,
			Center = true,
			Outline = true,
			OutlineColor = COLORS.PITCH_BLACK,
			Color = COLORS.RETICLE_TICK,
			Transparency = 1,
			ZIndex = 20,
			Visible = true,
		})

		table.insert(modeButtons, {
			mode = def.mode,
			label = def.label,
			bg = bg,
			stroke = stroke,
			text = txt,
			x = 0,
			y = 0,
			w = def.w,
			h = UserInputService.TouchEnabled and 32 or 23,
		})
	end

	local function setRadarMode(newMode: "2D" | "3D" | "IMMERSIVE")
		currentMode = newMode
		for _, btn in ipairs(modeButtons) do
			local active = (btn.mode == currentMode)
			btn.bg.Color = active and COLORS.BTN_ACTIVE_BG or COLORS.BTN_BG
			btn.stroke.Color = active and COLORS.WAVE_BEAM or COLORS.FRAME_BORDER
			btn.text.Color = active and COLORS.WAVE_BEAM or COLORS.RETICLE_TICK
		end
	end
	setRadarMode("3D")

	local linePool: {any} = {}
	local lineVisible: {boolean} = {}
	local lineX1: {number} = {}
	local lineY1: {number} = {}
	local lineX2: {number} = {}
	local lineY2: {number} = {}
	local lineColor: {Color3} = {}
	local lineAlpha: {number} = {}
	local lineThick: {number} = {}

	for i = 1, CONFIG.LINE_POOL_SIZE do
		linePool[i] = newDraw("Line", {
			Color = COLORS.STRUCT_3D_TOP,
			Thickness = 1,
			Transparency = 0.8,
			ZIndex = 4,
			Visible = false,
		})
		lineVisible[i] = false
		lineX1[i] = -9999
		lineY1[i] = -9999
		lineX2[i] = -9999
		lineY2[i] = -9999
		lineColor[i] = COLORS.STRUCT_3D_TOP
		lineAlpha[i] = -1
		lineThick[i] = 1
	end

	local activeLines = 0
	local prevActiveLines = 0

	local function flushUnusedLines()
		for i = activeLines + 1, prevActiveLines do
			if lineVisible[i] then
				lineVisible[i] = false
				linePool[i].Visible = false
			end
		end
		prevActiveLines = activeLines
	end

	local function emitClippedLine(
		rawX1: number, rawY1: number, rawX2: number, rawY2: number,
		color: Color3, opacity: number, thickness: number,
		xmin: number, ymin: number, xmax: number, ymax: number
	)
		if opacity <= 0.05 or activeLines >= CONFIG.LINE_POOL_SIZE then
			return
		end

		local ok, x1, y1, x2, y2 = clipLine2D(rawX1, rawY1, rawX2, rawY2, xmin, ymin, xmax, ymax)
		if not ok then
			return
		end

		local dx = x2 - x1
		local dy = y2 - y1
		if (dx * dx + dy * dy) < 2.25 then
			return
		end

		activeLines += 1
		local idx = activeLines
		local ln = linePool[idx]

		if not lineVisible[idx] then
			lineVisible[idx] = true
			ln.Visible = true
		end

		if math.abs(x1 - lineX1[idx]) > 0.75 or math.abs(y1 - lineY1[idx]) > 0.75 then
			lineX1[idx] = x1
			lineY1[idx] = y1
			ln.From = Vector2.new(x1, y1)
		end

		if math.abs(x2 - lineX2[idx]) > 0.75 or math.abs(y2 - lineY2[idx]) > 0.75 then
			lineX2[idx] = x2
			lineY2[idx] = y2
			ln.To = Vector2.new(x2, y2)
		end

		if lineColor[idx] ~= color then
			lineColor[idx] = color
			ln.Color = color
		end

		if math.abs(opacity - lineAlpha[idx]) > 0.04 then
			lineAlpha[idx] = opacity
			ln.Transparency = opacity
		end

		if lineThick[idx] ~= thickness then
			lineThick[idx] = thickness
			ln.Thickness = thickness
		end
	end

	local function projectWindow(relPos: Vector3, cosTilt: number, sinTilt: number, viewRadius: number, cx: number, cy: number, vpSize: number): Vector2
		local diameter = viewRadius * 2
		local depthFactor = 1.0 - (relPos.Z / diameter) * (0.24 * sinTilt)
		local normX = (relPos.X / diameter) * depthFactor
		local normY = ((relPos.Z * cosTilt - relPos.Y * sinTilt) / diameter) * depthFactor
		return Vector2.new(cx + normX * vpSize, cy + normY * vpSize)
	end

	local function projectCamSpace(camPt: Vector3, halfFovTan: number, aspect: number, vpW: number, vpH: number): Vector2
		local depth = math.max(-camPt.Z, 0.65)
		local ndcX = camPt.X / (depth * halfFovTan * aspect)
		local ndcY = camPt.Y / (depth * halfFovTan)
		return Vector2.new(
			(0.5 + ndcX * 0.5) * vpW,
			(0.5 - ndcY * 0.5) * vpH
		)
	end

	local function emitImmersiveSegment3D(
		c1: Vector3, c2: Vector3,
		color: Color3, opacity: number, thickness: number,
		halfFovTan: number, aspect: number, vpW: number, vpH: number
	)
		local d1 = -c1.Z
		local d2 = -c2.Z
		local nearPlane = 0.75

		if d1 <= nearPlane and d2 <= nearPlane then
			return
		end

		local p1 = c1
		local p2 = c2
		if d1 < nearPlane then
			p1 = c1:Lerp(c2, (nearPlane - d1) / (d2 - d1))
		elseif d2 < nearPlane then
			p2 = c2:Lerp(c1, (nearPlane - d2) / (d1 - d2))
		end

		local s1 = projectCamSpace(p1, halfFovTan, aspect, vpW, vpH)
		local s2 = projectCamSpace(p2, halfFovTan, aspect, vpW, vpH)
		emitClippedLine(s1.X, s1.Y, s2.X, s2.Y, color, opacity, thickness, 0, 0, vpW, vpH)
	end

	local sharedOverlapParams = OverlapParams.new()
	sharedOverlapParams.FilterType = Enum.RaycastFilterType.Exclude
	sharedOverlapParams.RespectCanCollide = false

	local sharedRaycastParams = RaycastParams.new()
	sharedRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
	sharedRaycastParams.IgnoreWater = true

	local characterExcludeCache: {Instance} = {}
	local regionalParts: {BasePart} = {}
	local lastRegionalScan = 0

	local function rebuildCharacterCache()
		table.clear(characterExcludeCache)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then
				table.insert(characterExcludeCache, plr.Character)
			end
		end
		sharedOverlapParams.FilterDescendantsInstances = characterExcludeCache
		sharedRaycastParams.FilterDescendantsInstances = characterExcludeCache
	end

	local function scanWholeRegion(localRoot: BasePart)
		rebuildCharacterCache()

		local raw = Workspace:GetPartBoundsInRadius(localRoot.Position, CONFIG.REGION_SCAN_RADIUS, sharedOverlapParams)
		local candidates: {{part: BasePart, score: number}} = {}

		local rootPos = localRoot.Position
		local rootY = rootPos.Y
		local is2DOnly = (currentMode == "2D")
		local minY = rootY + (is2DOnly and CONFIG.SLICE_2D_MIN_Y or CONFIG.SLICE_3D_MIN_Y)
		local maxY = rootY + (is2DOnly and CONFIG.SLICE_2D_MAX_Y or CONFIG.SLICE_3D_MAX_Y)

		for _, part in ipairs(raw) do
			if not part:IsA("BasePart") or not part.CanCollide or part.Transparency >= 0.88 then
				continue
			end
			if part.Size.X > 900 and part.Size.Z > 900 and part.Size.Y < 8 then
				continue
			end

			local sz = part.Size
			local maxDim = math.max(sz.X, sz.Y, sz.Z)
			if maxDim < 2.6 then
				continue
			end

			local dist = (part.Position - rootPos).Magnitude

			if dist < 35 and maxDim < 4.2 then
				continue
			end
			if dist > 165 and maxDim < 8.5 then
				continue
			end

			local cf = part.CFrame
			local halfH =
				math.abs(cf.RightVector.Y) * sz.X * 0.5 +
				math.abs(cf.UpVector.Y) * sz.Y * 0.5 +
				math.abs(cf.LookVector.Y) * sz.Z * 0.5

			if (part.Position.Y + halfH) >= minY and (part.Position.Y - halfH) <= maxY then
				table.insert(candidates, { part = part, score = dist - (maxDim * 1.4) })
			end
		end

		table.sort(candidates, function(a, b)
			return a.score < b.score
		end)

		table.clear(regionalParts)
		local limit = math.min(#candidates, CONFIG.MAX_STRUCTURES)
		for i = 1, limit do
			regionalParts[i] = candidates[i].part
		end
	end

	local function renderArchitecture(
		localRoot: BasePart,
		refCF: CFrame,
		camCF: CFrame,
		halfFovTan: number,
		aspect: number,
		vpX: number,
		vpY: number,
		vpW: number,
		vpH: number,
		cosTilt: number,
		sinTilt: number,
		viewRadius: number,
		waveRadius: number,
		waveActive: boolean
	)
		activeLines = 0
		local rootPos = localRoot.Position
		local waveBand = viewRadius * 0.13

		if currentMode == "IMMERSIVE" then

			local floorY = rootPos.Y - 3.0
			local step = 20
			local span = 80
			local snapX = math.floor(rootPos.X / step) * step
			local snapZ = math.floor(rootPos.Z / step) * step

			for off = -span, span, step do
				local gx = snapX + off
				local gz = snapZ + off

				local z1 = camCF:PointToObjectSpace(Vector3.new(gx, floorY, snapZ - span))
				local z2 = camCF:PointToObjectSpace(Vector3.new(gx, floorY, snapZ + span))
				emitImmersiveSegment3D(z1, z2, COLORS.FLOOR_GRID, 0.42, 1, halfFovTan, aspect, vpW, vpH)

				local x1 = camCF:PointToObjectSpace(Vector3.new(snapX - span, floorY, gz))
				local x2 = camCF:PointToObjectSpace(Vector3.new(snapX + span, floorY, gz))
				emitImmersiveSegment3D(x1, x2, COLORS.FLOOR_GRID, 0.42, 1, halfFovTan, aspect, vpW, vpH)
			end

			for _, part in ipairs(regionalParts) do
				if not part or not part.Parent then
					continue
				end

				local worldCenter = part.Position
				local dist = (worldCenter - rootPos).Magnitude
				if dist > viewRadius * 1.25 then
					continue
				end

				local camCenter = camCF:PointToObjectSpace(worldCenter)
				local depth = -camCenter.Z
				local boundR = part.Size.Magnitude * 0.5
				if depth < -boundR then
					continue
				end
				if depth > boundR then
					local maxHoriz = (depth + boundR) * halfFovTan * aspect + boundR
					if math.abs(camCenter.X) > maxHoriz then
						continue
					end
				end

				local hx = camCF:VectorToObjectSpace(part.CFrame.RightVector * (part.Size.X * 0.5))
				local hy = camCF:VectorToObjectSpace(part.CFrame.UpVector * (part.Size.Y * 0.5))
				local hz = camCF:VectorToObjectSpace(part.CFrame.LookVector * (part.Size.Z * 0.5))

				local t1 = camCenter + hx + hy + hz
				local t2 = camCenter - hx + hy + hz
				local t3 = camCenter - hx + hy - hz
				local t4 = camCenter + hx + hy - hz

				local b1 = camCenter + hx - hy + hz
				local b2 = camCenter - hx - hy + hz
				local b3 = camCenter - hx - hy - hz
				local b4 = camCenter + hx - hy - hz

				local rangeFade = math.clamp(dist / (viewRadius * 1.2), 0, 1) * 0.48
				local distWave = math.abs(dist - waveRadius)
				local isLit = waveActive and distWave < waveBand
				local boost = isLit and (1 - distWave / waveBand) * 0.42 or 0

				local topCol = isLit and COLORS.STRUCT_LIT or COLORS.STRUCT_3D_TOP
				local topAlpha = math.clamp(0.76 - rangeFade + boost, 0.08, 0.96)
				local pilAlpha = math.clamp(0.56 - rangeFade + boost * 0.6, 0.08, 0.90)

				emitImmersiveSegment3D(t1, t2, topCol, topAlpha, 1, halfFovTan, aspect, vpW, vpH)
				emitImmersiveSegment3D(t2, t3, topCol, topAlpha, 1, halfFovTan, aspect, vpW, vpH)
				emitImmersiveSegment3D(t3, t4, topCol, topAlpha, 1, halfFovTan, aspect, vpW, vpH)
				emitImmersiveSegment3D(t4, t1, topCol, topAlpha, 1, halfFovTan, aspect, vpW, vpH)

				emitImmersiveSegment3D(t1, b1, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, halfFovTan, aspect, vpW, vpH)
				emitImmersiveSegment3D(t2, b2, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, halfFovTan, aspect, vpW, vpH)
				emitImmersiveSegment3D(t3, b3, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, halfFovTan, aspect, vpW, vpH)
				emitImmersiveSegment3D(t4, b4, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, halfFovTan, aspect, vpW, vpH)

				if dist <= 135 then
					emitImmersiveSegment3D(b1, b2, COLORS.STRUCT_3D_PILLAR, pilAlpha * 0.85, 1, halfFovTan, aspect, vpW, vpH)
					emitImmersiveSegment3D(b2, b3, COLORS.STRUCT_3D_PILLAR, pilAlpha * 0.85, 1, halfFovTan, aspect, vpW, vpH)
					emitImmersiveSegment3D(b3, b4, COLORS.STRUCT_3D_PILLAR, pilAlpha * 0.85, 1, halfFovTan, aspect, vpW, vpH)
					emitImmersiveSegment3D(b4, b1, COLORS.STRUCT_3D_PILLAR, pilAlpha * 0.85, 1, halfFovTan, aspect, vpW, vpH)
				end
			end
		else

			local cx = vpX + vpW * 0.5
			local cy = vpY + vpH * 0.5
			local xmin, ymin, xmax, ymax = vpX, vpY, vpX + vpW, vpY + vpH
			local is3D = (currentMode == "3D")
			local pillarCutoff = viewRadius * 1.05

			for _, part in ipairs(regionalParts) do
				if not part or not part.Parent then
					continue
				end

				local relCenter = refCF:PointToObjectSpace(part.Position)
				local horizDist = math.sqrt(relCenter.X * relCenter.X + relCenter.Z * relCenter.Z)
				if horizDist > viewRadius * 1.32 then
					continue
				end

				local rangeFade = math.clamp(horizDist / (viewRadius * 1.25), 0, 1) * 0.45
				local distWave = math.abs(horizDist - waveRadius)
				local isLit = waveActive and distWave < waveBand
				local boost = isLit and (1 - distWave / waveBand) * 0.38 or 0

				local edgeCol = isLit and COLORS.STRUCT_LIT or (is3D and COLORS.STRUCT_3D_TOP or COLORS.STRUCT_2D_EDGE)
				local topAlpha = math.clamp(0.72 - rangeFade + boost, 0.08, 0.96)

				local hx = refCF:VectorToObjectSpace(part.CFrame.RightVector * (part.Size.X * 0.5))
				local hy = refCF:VectorToObjectSpace(part.CFrame.UpVector * (part.Size.Y * 0.5))
				local hz = refCF:VectorToObjectSpace(part.CFrame.LookVector * (part.Size.Z * 0.5))

				local t1 = projectWindow(relCenter + hx + hy + hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)
				local t2 = projectWindow(relCenter - hx + hy + hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)
				local t3 = projectWindow(relCenter - hx + hy - hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)
				local t4 = projectWindow(relCenter + hx + hy - hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)

				emitClippedLine(t1.X, t1.Y, t2.X, t2.Y, edgeCol, topAlpha, 1, xmin, ymin, xmax, ymax)
				emitClippedLine(t2.X, t2.Y, t3.X, t3.Y, edgeCol, topAlpha, 1, xmin, ymin, xmax, ymax)
				emitClippedLine(t3.X, t3.Y, t4.X, t4.Y, edgeCol, topAlpha, 1, xmin, ymin, xmax, ymax)
				emitClippedLine(t4.X, t4.Y, t1.X, t1.Y, edgeCol, topAlpha, 1, xmin, ymin, xmax, ymax)

				if is3D and horizDist <= pillarCutoff then
					local pilAlpha = math.clamp(0.46 - rangeFade + boost * 0.5, 0.08, 0.88)
					local b1 = projectWindow(relCenter + hx - hy + hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)
					local b2 = projectWindow(relCenter - hx - hy + hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)
					local b3 = projectWindow(relCenter - hx - hy - hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)
					local b4 = projectWindow(relCenter + hx - hy - hz, cosTilt, sinTilt, viewRadius, cx, cy, vpW)

					emitClippedLine(t1.X, t1.Y, b1.X, b1.Y, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, xmin, ymin, xmax, ymax)
					emitClippedLine(t2.X, t2.Y, b2.X, b2.Y, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, xmin, ymin, xmax, ymax)
					emitClippedLine(t3.X, t3.Y, b3.X, b3.Y, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, xmin, ymin, xmax, ymax)
					emitClippedLine(t4.X, t4.Y, b4.X, b4.Y, COLORS.STRUCT_3D_PILLAR, pilAlpha, 1, xmin, ymin, xmax, ymax)
				end
			end
		end

		flushUnusedLines()
	end

	type RigSnapshot = {
		head: Vector3,
		neck: Vector3,
		pelvis: Vector3,
		lShoulder: Vector3,
		rShoulder: Vector3,
		lHand: Vector3,
		rHand: Vector3,
		lHip: Vector3,
		rHip: Vector3,
		lFoot: Vector3,
		rFoot: Vector3,
		lookDir: Vector3,
	}

	local function captureCharacterRig(char: Model, root: BasePart): RigSnapshot
		local cf = root.CFrame
		local headPart = char:FindFirstChild("Head") :: BasePart?
		local torsoPart = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
		local lowerTorso = char:FindFirstChild("LowerTorso") :: BasePart?

		local lArm = (char:FindFirstChild("LeftHand") or char:FindFirstChild("LeftLowerArm") or char:FindFirstChild("Left Arm")) :: BasePart?
		local rArm = (char:FindFirstChild("RightHand") or char:FindFirstChild("RightLowerArm") or char:FindFirstChild("Right Arm")) :: BasePart?
		local lLeg = (char:FindFirstChild("LeftFoot") or char:FindFirstChild("LeftLowerLeg") or char:FindFirstChild("Left Leg")) :: BasePart?
		local rLeg = (char:FindFirstChild("RightFoot") or char:FindFirstChild("RightLowerLeg") or char:FindFirstChild("Right Leg")) :: BasePart?

		local headPos = headPart and headPart.Position or (cf.Position + Vector3.new(0, 2.2, 0))
		local neckPos = torsoPart and (torsoPart.Position + torsoPart.CFrame.UpVector * 0.7) or (cf.Position + Vector3.new(0, 1.35, 0))
		local pelvisPos = lowerTorso and lowerTorso.Position or (cf.Position - Vector3.new(0, 0.35, 0))

		local rightVec = torsoPart and torsoPart.CFrame.RightVector or cf.RightVector
		local lShoulder = neckPos - rightVec * 1.15
		local rShoulder = neckPos + rightVec * 1.15
		local lHip = pelvisPos - rightVec * 0.55
		local rHip = pelvisPos + rightVec * 0.55

		return {
			head = headPos,
			neck = neckPos,
			pelvis = pelvisPos,
			lShoulder = lShoulder,
			rShoulder = rShoulder,
			lHand = lArm and lArm.Position or (lShoulder - Vector3.new(0, 1.7, 0)),
			rHand = rArm and rArm.Position or (rShoulder - Vector3.new(0, 1.7, 0)),
			lHip = lHip,
			rHip = rHip,
			lFoot = lLeg and lLeg.Position or (lHip - Vector3.new(0, 2.3, 0)),
			rFoot = rLeg and rLeg.Position or (rHip - Vector3.new(0, 2.3, 0)),
			lookDir = cf.LookVector,
		}
	end

	type PlayerVisuals = {
		headCircle: any,
		outerRing: any,

		bones: {any},

		pointerShaft: any,
		pointerTip1: any,
		pointerTip2: any,
		bearingTip1: any,
		bearingTip2: any,
		nameText: any,
		statusText: any,
		rig: RigSnapshot?,
		lastDetectedTime: number,
		occlusionLayers: number,
		detectedInCycle: boolean,
	}

	local playerVisuals: {[Player]: PlayerVisuals} = {}
	local activeCycle = -1

	local function getOrCreatePlayerVisuals(player: Player): PlayerVisuals
		if playerVisuals[player] then
			return playerVisuals[player]
		end

		local headCircle = newDraw("Circle", {
			Radius = 7,
			NumSides = 24,
			Filled = true,
			Color = COLORS.TARGET_LOS,
			Transparency = 1,
			ZIndex = 10,
			Visible = false,
		})

		local outerRing = newDraw("Circle", {
			Radius = 11,
			NumSides = 24,
			Filled = false,
			Thickness = 1.5,
			Color = COLORS.TARGET_LOS,
			Transparency = 1,
			ZIndex = 11,
			Visible = false,
		})

		local bones: {any} = {}
		for _ = 1, 8 do
			table.insert(bones, newDraw("Line", {
				Color = COLORS.TARGET_LOS,
				Thickness = 2,
				Transparency = 1,
				ZIndex = 9,
				Visible = false,
			}))
		end

		local pointerShaft = newDraw("Line", { Color = COLORS.TARGET_LOS, Thickness = 1.5, Transparency = 1, ZIndex = 12, Visible = false })
		local pointerTip1 = newDraw("Line", { Color = COLORS.TARGET_LOS, Thickness = 1.5, Transparency = 1, ZIndex = 12, Visible = false })
		local pointerTip2 = newDraw("Line", { Color = COLORS.TARGET_LOS, Thickness = 1.5, Transparency = 1, ZIndex = 12, Visible = false })
		local bearingTip1 = newDraw("Line", { Color = COLORS.TARGET_FAR, Thickness = 2, Transparency = 1, ZIndex = 13, Visible = false })
		local bearingTip2 = newDraw("Line", { Color = COLORS.TARGET_FAR, Thickness = 2, Transparency = 1, ZIndex = 13, Visible = false })

		local fontEnum = Drawing.Fonts and Drawing.Fonts.Monospace or 2
		local nameText = newDraw("Text", {
			Text = player.DisplayName,
			Size = 13,
			Font = fontEnum,
			Center = false,
			Outline = true,
			OutlineColor = COLORS.PITCH_BLACK,
			Color = COLORS.NAME_TEXT,
			Transparency = 1,
			ZIndex = 13,
			Visible = false,
		})

		local statusText = newDraw("Text", {
			Text = ">>>> VISIBLE",
			Size = 12,
			Font = fontEnum,
			Center = false,
			Outline = true,
			OutlineColor = COLORS.PITCH_BLACK,
			Color = COLORS.TARGET_LOS,
			Transparency = 1,
			ZIndex = 13,
			Visible = false,
		})

		local pv: PlayerVisuals = {
			headCircle = headCircle,
			outerRing = outerRing,
			bones = bones,
			pointerShaft = pointerShaft,
			pointerTip1 = pointerTip1,
			pointerTip2 = pointerTip2,
			bearingTip1 = bearingTip1,
			bearingTip2 = bearingTip2,
			nameText = nameText,
			statusText = statusText,
			rig = nil,
			lastDetectedTime = 0,
			occlusionLayers = 0,
			detectedInCycle = false,
		}

		playerVisuals[player] = pv
		return pv
	end

	local function hidePlayerVisuals(pv: PlayerVisuals)
		pv.headCircle.Visible = false
		pv.outerRing.Visible = false
		pv.pointerShaft.Visible = false
		pv.pointerTip1.Visible = false
		pv.pointerTip2.Visible = false
		pv.bearingTip1.Visible = false
		pv.bearingTip2.Visible = false
		pv.nameText.Visible = false
		pv.statusText.Visible = false
		for _, b in ipairs(pv.bones) do
			b.Visible = false
		end
	end

	table.insert(connections, Players.PlayerRemoving:Connect(function(player: Player)
		local pv = playerVisuals[player]
		if pv then
			for key, item in pairs(pv) do
				if key == "bones" then
					for _, bone in ipairs(item) do release(bone) end
				elseif allDrawings[item] then
					release(item)
				end
			end
			playerVisuals[player] = nil
		end
	end))

	local selfHead = newDraw("Circle", { Radius = 5, NumSides = 20, Filled = true, Color = COLORS.SELF_COLOR, ZIndex = 12, Visible = true })
	local selfShoulders = newDraw("Line", { Color = COLORS.SELF_COLOR, Thickness = 2.5, ZIndex = 11, Visible = true })
	local selfHeading = newDraw("Line", { Color = COLORS.WAVE_BEAM, Thickness = 1.5, ZIndex = 12, Visible = true })

	local function checkOcclusionFast(localChar: Model, targetChar: Model, localRoot: BasePart, targetRoot: BasePart): number
		local localHead = localChar:FindFirstChild("Head") :: BasePart?
		local targetHead = targetChar:FindFirstChild("Head") :: BasePart?
		local origin = localHead and localHead.Position or localRoot.Position
		local dest = targetHead and targetHead.Position or targetRoot.Position

		local hit1 = Workspace:Raycast(origin, dest - origin, sharedRaycastParams)
		if not hit1 then
			return 0
		end
		local nextOrigin = hit1.Position + (dest - origin).Unit * 0.35
		local rem = dest - nextOrigin
		if rem.Magnitude > 0.5 and Workspace:Raycast(nextOrigin, rem, sharedRaycastParams) then
			return 2
		end
		return 1
	end

	local left, top, width, height = 0, 0, 0, 0
	table.insert(connections, UserInputService.InputBegan:Connect(function(input, processed)
		if not visible or processed or UserInputService:GetFocusedTextBox() then return end
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local pos = touch and input.Position or UserInputService:GetMouseLocation()
		for _, btn in ipairs(modeButtons) do
			if btn.bg.Visible and pos.X >= btn.x and pos.X <= btn.x + btn.w and pos.Y >= btn.y and pos.Y <= btn.y + btn.h then
				if btn.mode == "+" or btn.mode == "-" then
					local base = math.min(S.RadarSize, width)
					setSize(btn.mode == "+" and math.max(S.RadarSize, base + 32) or base - 32)
					save()
				else
					setRadarMode(btn.mode)
					lastRegionalScan = 0
				end
				UI.playSound("click")
				return
			end
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input, processed)
		if processed or not visible or input.UserInputType ~= Enum.UserInputType.MouseWheel or currentMode == "IMMERSIVE" then return end
		local pos = UserInputService:GetMouseLocation()
		if pos.X < left or pos.Y < top or pos.X > left + width or pos.Y > top + height then return end
		S.RadarRange = math.clamp(S.RadarRange - input.Position.Z * 30, CONFIG.MIN_VIEW_RADIUS, CONFIG.MAX_VIEW_RADIUS)
		if rangeControl then rangeControl.Set(S.RadarRange) end
	end))

	local lastGeoRenderTime = 0
	local geoInterval = 1 / CONFIG.GEOMETRY_RENDER_HZ

	local function setBoneLine(bone: any, p1: Vector2, p2: Vector2, col: Color3, alpha: number, thick: number, xmin: number, ymin: number, xmax: number, ymax: number)
		local ok, x1, y1, x2, y2 = clipLine2D(p1.X, p1.Y, p2.X, p2.Y, xmin, ymin, xmax, ymax)
		if ok then
			bone.Visible = true
			bone.From = Vector2.new(x1, y1)
			bone.To = Vector2.new(x2, y2)
			bone.Color = col
			bone.Transparency = alpha
			bone.Thickness = thick
		else
			bone.Visible = false
		end
	end

	local function render(dt)
		local Camera = Workspace.CurrentCamera
		local localChar = LocalPlayer.Character
		local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")
		if not Camera or not localRoot or math.min(Camera.ViewportSize.X, Camera.ViewportSize.Y) < 226 then
			if visible then
				for obj in pairs(allDrawings) do obj.Visible = false end
				table.clear(lineVisible)
				lastGeoRenderTime, lastRegionalScan = 0, 0
				visible = false
			end
			return
		end
		visible = true
		local now = os.clock()
		local screenW, screenH = Camera.ViewportSize.X, Camera.ViewportSize.Y
		local full = currentMode == "IMMERSIVE"
		local limit = math.min(screenW, screenH) - 24
		panelSize += (math.min(S.RadarSize, limit) - panelSize) * (S.UIAnimations == false and 1 or 1 - math.exp(-18 * dt))
		local windowBasePx = math.min(limit, math.round(panelSize))
		targetViewRadius = S.RadarRange
		local targetTilt = (currentMode == "3D") and 1.0 or 0.0
		currentTiltAlpha += (targetTilt - currentTiltAlpha) * math.min(dt * 12, 1)
		currentViewRadius += (targetViewRadius - currentViewRadius) * math.min(dt * 14, 1)

		local vpW, vpH, vpX, vpY = radarBounds(screenW, screenH, windowBasePx, full)
		left, top, width, height = vpX, vpY, vpW, vpH
		local cx = vpX + vpW * 0.5
		local cy = vpY + vpH * 0.5

		bgQuad.Visible = true
		bgQuad.Position = Vector2.new(vpX, vpY)
		bgQuad.Size = Vector2.new(vpW, vpH)
		bgQuad.Transparency = (currentMode == "IMMERSIVE") and S.RadarOpacity / 100 or 0.94

		borderBox.Visible = true
		borderBox.Position = Vector2.new(vpX, vpY)
		borderBox.Size = Vector2.new(vpW, vpH)

		local cursorX = vpX + vpW - 7
		local btnY = vpY + 7
		for i = #modeButtons, 1, -1 do
			local btn = modeButtons[i]
			if full and (btn.mode == "+" or btn.mode == "-") then
				btn.bg.Visible, btn.stroke.Visible, btn.text.Visible = false, false, false
				continue
			end
			cursorX -= btn.w
			btn.x = cursorX
			btn.y = btnY

			btn.bg.Visible = true
			btn.bg.Position = Vector2.new(btn.x, btn.y)
			btn.bg.Size = Vector2.new(btn.w, btn.h)

			btn.stroke.Visible = true
			btn.stroke.Position = Vector2.new(btn.x, btn.y)
			btn.stroke.Size = Vector2.new(btn.w, btn.h)

			btn.text.Visible = true
			btn.text.Position = Vector2.new(btn.x + btn.w * 0.5, btn.y + (btn.h - 14) * 0.5)

			cursorX -= 4
		end

		local zoomX = vpX + 12
		local zoomTop = cy - 65
		local zoomBot = cy + 65
		zoomTrackLine.Visible = true
		zoomTrackLine.From = Vector2.new(zoomX, zoomTop)
		zoomTrackLine.To = Vector2.new(zoomX, zoomBot)

		local zoomRatio = math.clamp(1 - ((currentViewRadius - CONFIG.MIN_VIEW_RADIUS) / (CONFIG.MAX_VIEW_RADIUS - CONFIG.MIN_VIEW_RADIUS)), 0.08, 1)
		zoomFillLine.Visible = true
		zoomFillLine.From = Vector2.new(zoomX, zoomBot)
		zoomFillLine.To = Vector2.new(zoomX, zoomBot - (130 * zoomRatio))

		local inImmersive = (currentMode == "IMMERSIVE")
		local tiltRad = currentTiltAlpha * math.rad(46)
		local cosTilt = math.cos(tiltRad)
		local sinTilt = math.sin(tiltRad)

		hAxisLine.Visible = not inImmersive
		vAxisLine.Visible = not inImmersive
		selfHead.Visible = not inImmersive
		selfShoulders.Visible = not inImmersive
		selfHeading.Visible = not inImmersive
		retH.Visible = inImmersive
		retV.Visible = inImmersive

		if inImmersive then
			retH.From = Vector2.new(cx - 8, cy)
			retH.To = Vector2.new(cx + 8, cy)
			retV.From = Vector2.new(cx, cy - 8)
			retV.To = Vector2.new(cx, cy + 8)
		else
			hAxisLine.From = Vector2.new(vpX, cy)
			hAxisLine.To = Vector2.new(vpX + vpW, cy)
			vAxisLine.From = Vector2.new(cx, vpY)
			vAxisLine.To = Vector2.new(cx, vpY + vpH)

			selfHead.Position = Vector2.new(cx, cy)
			selfShoulders.From = Vector2.new(cx - 10, cy)
			selfShoulders.To = Vector2.new(cx + 10, cy)
			selfHeading.From = Vector2.new(cx, cy - 5)
			selfHeading.To = Vector2.new(cx, cy - 22)
		end

		if now - lastRegionalScan >= CONFIG.MAP_SCAN_INTERVAL then
			lastRegionalScan = now
			scanWholeRegion(localRoot)
		end

		local cycleId = math.floor(now / CONFIG.PULSE_INTERVAL)
		local timeInCycle = now % CONFIG.PULSE_INTERVAL
		if cycleId ~= activeCycle then
			activeCycle = cycleId
			for _, pv in pairs(playerVisuals) do
				pv.detectedInCycle = false
			end
		end

		local waveActive = timeInCycle <= CONFIG.WAVE_DURATION
		local waveProgress = math.clamp(timeInCycle / CONFIG.WAVE_DURATION, 0, 1)
		local currentWaveRadius = waveProgress * currentViewRadius

		local halfVp = vpW * 0.5
		local stepAngle = (math.pi * 2) / RING_SEGMENTS

		for rIdx, ratio in ipairs(RING_RATIOS) do
			local rx = halfVp * ratio
			local ry = rx * cosTilt
			for sIdx = 1, RING_SEGMENTS do
				local ln = ringLines[rIdx][sIdx]
				if inImmersive then
					ln.Visible = false
				else
					local a1 = (sIdx - 1) * stepAngle
					local a2 = sIdx * stepAngle
					ln.Visible = true
					ln.From = Vector2.new(cx + math.cos(a1) * rx, cy + math.sin(a1) * ry)
					ln.To = Vector2.new(cx + math.cos(a2) * rx, cy + math.sin(a2) * ry)
				end
			end
		end

		for sIdx = 1, RING_SEGMENTS do
			local ln = waveLines[sIdx]
			if not inImmersive and waveActive then
				local rx = halfVp * waveProgress
				local ry = rx * cosTilt
				local a1 = (sIdx - 1) * stepAngle
				local a2 = sIdx * stepAngle
				ln.Visible = true
				ln.Transparency = 0.85 * (1 - waveProgress)
				ln.From = Vector2.new(cx + math.cos(a1) * rx, cy + math.sin(a1) * ry)
				ln.To = Vector2.new(cx + math.cos(a2) * rx, cy + math.sin(a2) * ry)
			else
				ln.Visible = false
			end
		end

		local camCF = Camera.CFrame
		local halfFovTan = math.tan(math.rad(Camera.FieldOfView * 0.5))
		local aspect = vpW / vpH

		local camLook = camCF.LookVector
		local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
		flatLook = (flatLook.Magnitude > 0.001) and flatLook.Unit or localRoot.CFrame.LookVector
		local refCF = CFrame.lookAt(localRoot.Position, localRoot.Position + flatLook)

		if now - lastGeoRenderTime >= geoInterval then
			lastGeoRenderTime = now
			renderArchitecture(localRoot, refCF, camCF, halfFovTan, aspect, vpX, vpY, vpW, vpH, cosTilt, sinTilt, currentViewRadius, currentWaveRadius, waveActive)
		end

		local xmin, ymin, xmax, ymax = vpX, vpY, vpX + vpW, vpY + vpH

		for _, targetPlayer in ipairs(Players:GetPlayers()) do
			if targetPlayer == LocalPlayer then
				continue
			end

			local pv = getOrCreatePlayerVisuals(targetPlayer)
			local targetChar = targetPlayer.Character
			local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart") :: BasePart?
			local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")

			if targetChar and targetRoot and targetHum and targetHum.Health > 0 then
				local diff = targetRoot.Position - localRoot.Position
				local horizDist = math.sqrt(diff.X * diff.X + diff.Z * diff.Z)

				if not pv.detectedInCycle
					and horizDist <= CONFIG.REGION_SCAN_RADIUS
					and (currentWaveRadius >= horizDist or horizDist > currentViewRadius) then

					pv.detectedInCycle = true
					pv.lastDetectedTime = now
					pv.rig = captureCharacterRig(targetChar, targetRoot)
					pv.occlusionLayers = checkOcclusionFast(localChar, targetChar, localRoot, targetRoot)
				end
			end

			local age = now - pv.lastDetectedTime
			local rig = pv.rig
			if not rig or pv.lastDetectedTime <= 0 or age > CONFIG.ECHO_PERSIST_TIME then
				hidePlayerVisuals(pv)
				continue
			end

			local alpha = 1 - (age / CONFIG.ECHO_PERSIST_TIME)
			local totalDist = (rig.pelvis - localRoot.Position).Magnitude
			local distRounded = math.floor(totalDist)
			local isHidden = pv.occlusionLayers > 0
			local isFar = totalDist >= CONFIG.FAR_THRESHOLD_STUDS

			local headScreen: Vector2
			local isEdgeClamped = false
			local bearingRad = 0

			if inImmersive then
				local camHead = camCF:PointToObjectSpace(rig.head)
				local depth = -camHead.Z

				if depth > 0.75 then
					local rawScreen = projectCamSpace(camHead, halfFovTan, aspect, vpW, vpH)
					if rawScreen.X < 28 or rawScreen.X > vpW - 28 or rawScreen.Y < 28 or rawScreen.Y > vpH - 28 then
						isEdgeClamped = true
						bearingRad = math.atan2(rawScreen.Y - cy, rawScreen.X - cx)
						headScreen = Vector2.new(
							math.clamp(cx + math.cos(bearingRad) * (cx - 34), 32, vpW - 32),
							math.clamp(cy + math.sin(bearingRad) * (cy - 34), 32, vpH - 32)
						)
					else
						headScreen = rawScreen
					end
				else
					isEdgeClamped = true
					bearingRad = math.atan2(-camHead.Y, camHead.X)
					headScreen = Vector2.new(
						math.clamp(cx + math.cos(bearingRad) * (cx - 34), 32, vpW - 32),
						math.clamp(cy + math.sin(bearingRad) * (cy - 34), 32, vpH - 32)
					)
				end
			else
				local relHead = refCF:PointToObjectSpace(rig.head)
				local horizDist = math.sqrt(relHead.X * relHead.X + relHead.Z * relHead.Z)
				local rawScreen = projectWindow(relHead, cosTilt, sinTilt, currentViewRadius, cx, cy, vpW)
				isEdgeClamped = horizDist > currentViewRadius * 0.96

				if isEdgeClamped then
					bearingRad = math.atan2(rawScreen.Y - cy, rawScreen.X - cx)
					local edgeR = (vpW * 0.5) - 26
					headScreen = Vector2.new(
						cx + math.cos(bearingRad) * edgeR,
						cy + math.sin(bearingRad) * edgeR
					)
				else
					headScreen = Vector2.new(
						math.clamp(rawScreen.X, xmin + 22, xmax - 22),
						math.clamp(rawScreen.Y, ymin + 22, ymax - 22)
					)
				end
			end

			local statusColor: Color3
			local statusTag: string
			if isHidden and (isFar or isEdgeClamped) then
				statusColor = COLORS.TARGET_NLOS
				statusTag = string.format(">>>> HIDDEN · FAR [%dm]", distRounded)
			elseif isHidden then
				statusColor = COLORS.TARGET_NLOS
				statusTag = string.format(">>>> HIDDEN [%dm]", distRounded)
			elseif isFar or isEdgeClamped then
				statusColor = COLORS.TARGET_FAR
				statusTag = string.format(">>>> FAR [%dm]", distRounded)
			else
				statusColor = COLORS.TARGET_LOS
				statusTag = string.format(">>>> VISIBLE [%dm]", distRounded)
			end

			local headRadius = inImmersive and math.clamp(190 / math.max(totalDist, 12), 4, 14) or 6
			pv.headCircle.Visible = true
			pv.headCircle.Position = headScreen
			pv.headCircle.Radius = headRadius
			pv.headCircle.Color = statusColor
			pv.headCircle.Transparency = alpha

			pv.outerRing.Visible = true
			pv.outerRing.Position = headScreen
			pv.outerRing.Radius = headRadius + (isHidden and (4 + math.sin(now * 8) * 2) or 3)
			pv.outerRing.Color = statusColor
			pv.outerRing.Transparency = alpha * 0.85

			for _, b in ipairs(pv.bones) do
				b.Visible = false
			end

			if not isEdgeClamped then
				if currentMode == "2D" then

					local pHead = projectWindow(refCF:PointToObjectSpace(rig.head), cosTilt, sinTilt, currentViewRadius, cx, cy, vpW)
					local pLSh = projectWindow(refCF:PointToObjectSpace(rig.lShoulder), cosTilt, sinTilt, currentViewRadius, cx, cy, vpW)
					local pRSh = projectWindow(refCF:PointToObjectSpace(rig.rShoulder), cosTilt, sinTilt, currentViewRadius, cx, cy, vpW)
					local pLook = projectWindow(refCF:PointToObjectSpace(rig.head + rig.lookDir * 4.5), cosTilt, sinTilt, currentViewRadius, cx, cy, vpW)

					setBoneLine(pv.bones[1], pLSh, pRSh, statusColor, alpha, 2.5, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[2], pHead, pLook, COLORS.NAME_TEXT, alpha * 0.9, 1.5, xmin, ymin, xmax, ymax)
				else

					local function projJoint(wPos: Vector3): Vector2
						if inImmersive then
							local cPt = camCF:PointToObjectSpace(wPos)
							return projectCamSpace(cPt, halfFovTan, aspect, vpW, vpH)
						else
							return projectWindow(refCF:PointToObjectSpace(wPos), cosTilt, sinTilt, currentViewRadius, cx, cy, vpW)
						end
					end

					local jHead = projJoint(rig.head)
					local jNeck = projJoint(rig.neck)
					local jPelvis = projJoint(rig.pelvis)
					local jLSh = projJoint(rig.lShoulder)
					local jRSh = projJoint(rig.rShoulder)
					local jLHand = projJoint(rig.lHand)
					local jRHand = projJoint(rig.rHand)
					local jLHip = projJoint(rig.lHip)
					local jRHip = projJoint(rig.rHip)
					local jLFoot = projJoint(rig.lFoot)
					local jRFoot = projJoint(rig.rFoot)

					local thick = inImmersive and 2 or 1.5
					setBoneLine(pv.bones[1], jHead, jNeck, statusColor, alpha, thick, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[2], jNeck, jPelvis, statusColor, alpha, thick + 0.5, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[3], jLSh, jRSh, statusColor, alpha, thick, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[4], jLSh, jLHand, statusColor, alpha * 0.9, thick, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[5], jRSh, jRHand, statusColor, alpha * 0.9, thick, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[6], jLHip, jRHip, statusColor, alpha, thick, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[7], jLHip, jLFoot, statusColor, alpha * 0.9, thick, xmin, ymin, xmax, ymax)
					setBoneLine(pv.bones[8], jRHip, jRFoot, statusColor, alpha * 0.9, thick, xmin, ymin, xmax, ymax)
				end
			end

			if isFar or isEdgeClamped then
				local tipDist = headRadius + 13
				local tipX = headScreen.X + math.cos(bearingRad) * tipDist
				local tipY = headScreen.Y + math.sin(bearingRad) * tipDist
				local wingLen = 6
				local aLeft = bearingRad + math.rad(145)
				local aRight = bearingRad - math.rad(145)

				pv.bearingTip1.Visible = true
				pv.bearingTip1.From = Vector2.new(tipX, tipY)
				pv.bearingTip1.To = Vector2.new(tipX + math.cos(aLeft) * wingLen, tipY + math.sin(aLeft) * wingLen)
				pv.bearingTip1.Color = statusColor
				pv.bearingTip1.Transparency = alpha

				pv.bearingTip2.Visible = true
				pv.bearingTip2.From = Vector2.new(tipX, tipY)
				pv.bearingTip2.To = Vector2.new(tipX + math.cos(aRight) * wingLen, tipY + math.sin(aRight) * wingLen)
				pv.bearingTip2.Color = statusColor
				pv.bearingTip2.Transparency = alpha
			else
				pv.bearingTip1.Visible = false
				pv.bearingTip2.Visible = false
			end

			local flipLeft = headScreen.X > cx
			local dirSign = flipLeft and -1 or 1
			local startX = headScreen.X + dirSign * (headRadius + 6)
			local endX = startX + dirSign * 14

			pv.pointerShaft.Visible = true
			pv.pointerShaft.From = Vector2.new(startX, headScreen.Y)
			pv.pointerShaft.To = Vector2.new(endX, headScreen.Y)
			pv.pointerShaft.Color = statusColor
			pv.pointerShaft.Transparency = alpha

			pv.pointerTip1.Visible = true
			pv.pointerTip1.From = Vector2.new(startX, headScreen.Y)
			pv.pointerTip1.To = Vector2.new(startX + dirSign * 5, headScreen.Y - 3)
			pv.pointerTip1.Color = statusColor
			pv.pointerTip1.Transparency = alpha

			pv.pointerTip2.Visible = true
			pv.pointerTip2.From = Vector2.new(startX, headScreen.Y)
			pv.pointerTip2.To = Vector2.new(startX + dirSign * 5, headScreen.Y + 3)
			pv.pointerTip2.Color = statusColor
			pv.pointerTip2.Transparency = alpha

			local compact = vpW < 350
			if compact then statusTag = statusTag:gsub(">>>> ", "") end
			local span = compact and 100 or 145
			local textAnchorX = math.clamp(flipLeft and (endX - span) or (endX + 4), xmin + 4, xmax - span - 4)
			pv.nameText.Visible = true
			local name = targetPlayer.DisplayName
			local stopAt = utf8.offset(name, compact and 12 or 18)
			pv.nameText.Text = stopAt and name:sub(1, stopAt - 1) or name
			pv.nameText.Position = Vector2.new(textAnchorX, headScreen.Y - 12)
			pv.nameText.Transparency = alpha

			pv.statusText.Visible = true
			pv.statusText.Text = flipLeft and string.gsub(statusTag, ">>>>", "<<<<") or statusTag
			pv.statusText.Position = Vector2.new(textAnchorX, headScreen.Y + 1)
			pv.statusText.Color = statusColor
			pv.statusText.Transparency = alpha
		end
	end
	table.insert(connections, RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(render, dt)
		if not ok then fail(err) end
	end))
end

UI.registerModule("Render", "Radar", 440, 50, true, false, function(enabled)
	stop()
	S.RadarActive = enabled
	if enabled then
		local ok, err = pcall(start)
		if not ok then fail(err) end
	end
	save()
end, function(drawer)
	sizeControl = UI.addSliderOption(drawer, "Radar size (px)", 240, 720, S.RadarSize, function(v)
		setSize(v)
		save()
	end, 320)
	rangeControl = UI.addSliderOption(drawer, "Radar range (studs)", 60, 550, S.RadarRange, function(v)
		S.RadarRange = v
		save()
	end, 150)
	UI.addSliderOption(drawer, "Full screen opacity (%)", 20, 100, S.RadarOpacity, function(v)
		S.RadarOpacity = v
		save()
	end, 74)
	UI.addButtonOption(drawer, "Reset radar size", function()
		setSize(320)
		save()
	end)
end, false)
