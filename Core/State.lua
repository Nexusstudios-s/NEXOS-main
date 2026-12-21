local VH = _G.VoidHub or {}
local State = {}
State.networkPaused = false

State.playerCards = {}
State.consoleLogs = {}
State.consoleLogsMap = {}
State.currentSpectateTarget = nil
State.spectateIndex = 1
State.uiVisible = true
State.isFreecam = false

State.freecamConnection = nil
State.freecamInputConn = nil
State.freecamInputBeganConn = nil
State.freecamInputEndedConn = nil
State.freecamTouchConn = nil
State.freecamBasePos = nil

State.mobileFlyUp = false
State.mobileFlyDown = false
State.mobileSprintHold = false
State.mobileAimbotHold = false
State.mobileClickTpMode = false
State.mobileClickDelMode = false

local Lighting = (VH and VH.Services and VH.Services.Lighting) or game:GetService("Lighting")
State.originalAmbient = Lighting and Lighting.Ambient or Color3.fromRGB(128, 128, 128)
State.originalOutdoor = Lighting and Lighting.OutdoorAmbient or Color3.fromRGB(128, 128, 128)
State.originalClockTime = Lighting and Lighting.ClockTime or 14
State.originalFogStart = Lighting and Lighting.FogStart
State.originalFogEnd = Lighting and Lighting.FogEnd
State.originalAtmospheres = {}
State.latestFogState = nil
State.latestAtmospheres = nil
State.activeTeleportTween = nil
State.activeTeleportCleanup = nil
State.isTeleporting = false
State.teleportToken = 0
State.lastTeleportAttemptTime = 0
State.teleportRestoreCallbacks = {}
pcall(function()
    if Lighting then
        for _, descendant in ipairs(Lighting:GetDescendants()) do
            if descendant:IsA("Atmosphere") then
                State.originalAtmospheres[descendant] = { Density = descendant.Density, Haze = descendant.Haze }
            end
        end
    end
end)
State.uiRunning = true
State.networkTagsLoopActive = false
State.wasClimbing = false
State.wasWallRunning = false

State.walkFlingPreviousSpeed = nil
State.gameDefaultSpeed = nil
State.gameDefaultJumpPower = nil
State.gameDefaultUseJumpPower = nil

State.currentThemeColor = Color3.fromRGB(0, 0, 0)
State.currentThemeGradientColor = Color3.fromRGB(0, 0, 0)
State.networkTagsRunning = false
State.networkTagsPool = {}
State.activeNetworkUsersInServer = {}

State.animPresets = {
    "rbxassetid://507766666", "rbxassetid://3136051937", "rbxassetid://5554218935",
    "rbxassetid://4930450881", "rbxassetid://215384514", "rbxassetid://507768238"
}

State.visRaycastParams = RaycastParams.new()
State.visRaycastParams.FilterType = Enum.RaycastFilterType.Exclude
State.visRaycastParams.IgnoreWater = true

State.S = {
    WalkSpeed = 16, JumpPower = 50, InfJump = false, BHop = false, BHopAutoStrafe = false,
    AirWalk = false, AirWalkVerticalSpeed = 10, NoClip = false, Fly = false, FlySpeed = 60, BlinkDistance = 25,
    BlinkDirection = "Camera Look", BlinkKey = Enum.KeyCode.Unknown,
    GhostMode = false, GhostOpacity = 55, GhostCFrame = nil, GhostDummy = nil,
    ESPBoxes = false, ESPTracers = false, ESPNames = false, ESPHealth = false, ESPDistances = false,
    ESPTeamCheck = false, ESPIgnoreFriends = false, ESPTransparency = 0.8, ESPDistanceColor = false, SkeletonESP = false, Chams = false, ChamsColor = "Team Color", ESPBoxStyle = "Full",
    LineOfSight = false, LineOfSightTeamCheck = false, LineOfSightFriendCheck = false, LineOfSightLength = 30,
    UltraInstinct = false, UltraInstinctRadius = 12, UltraInstinctAntiClip = false, UltraInstinctSolidGround = false, UltraInstinctTeamCheck = false, UltraInstinctCooldown = 0, UltraInstinctOnlyApproaching = false,
    OverheadInfo = false, OverheadTeamCheck = false, OverheadMaxDistance = 300,
    AimbotActive = false, AimbotTeamCheck = false, AimbotIgnoreFriends = false, AimbotNPCs = true, AimbotFOV = 220, AimbotSmooth = 5, AimbotPart = "Head", AimbotMethod = "Auto", AimbotDebug = false, AimbotPrediction = 0, AimbotSticky = true,
    AimbotVisibility = false, AimbotShowFOV = false, SilentAim = false, NoRecoil = false,
    AimlockActive = false, AimlockSmooth = 1.5,
    FlingTarget = nil, FlingActive = false, FlingAllActive = false, WalkFling = false, FlingNoclip = true,
    FollowTarget = nil, FollowActive = false,
    InstantPrompts = false, AntiVoid = false, AntiVoidY = -500,
    ToastEnabled = true, ToastChatEnabled = false, AutoReinject = true, SaveTempSessionOnTeleport = true, UIAnimations = true,
    AutoplayBot = false, AutoplayShoot = true, AutoplayReload = true, AutoplayRange = 150, AutoplayReloadInterval = 10, AutoplayTargetMode = "Closest", AutoplayTeamCheck = true, AutoplayFriendCheck = true, AutoplayPartRandomizer = "Head",
    Float = false, WaterWalk = false, TallAnim = false, Spin = false, SpinSpeed = 15,
    GravityEnabled = false, CustomGravity = 196.2, ForceWalkSpeed = false, ForceJumpPower = false,
    AntiAFK = false, GhostTeleportToEnd = false,
    GodMode = false, KillAura = false, KillAuraRange = 15, AutoClicker = false, AutoClickerDelay = 2, AutoClickerInterval = 0.1, AutoInteract = false,
    AutoInteractRadius = 15, ToolMagnet = false, AutoJump = false, SavedWaypointCF = nil, AntiFling = false, AntiFlingDistance = 35, AntiFlingAbsorb = true,
    DisabledModules = {}, DisabledModuleStyle = "Invisible", DisableModeWarningShown = false, SaveConfigBetweenTeleports = false, FlingContinuous = true, WalkFlingSpeed = 32, WallWalk = false, WallWalkKey = Enum.KeyCode.Unknown, WallWalkShowButton = false, MapXrayTransparency = 50, ESPNameFormat = "Both", CameraMaxZoomEnabled = false, UltraInstinctWalkBackward = false, UltraInstinctDetectNPCs = true, UltraInstinctDetectProjectiles = true, UltraInstinctDetectTools = true, ChatHideOnModules = true, ModuleBinds = {}, ClickDeleteModifier = "LeftAlt", SprintKey = Enum.KeyCode.LeftShift, AutoClickerKey = Enum.KeyCode.Unknown, KillAuraKey = Enum.KeyCode.Unknown, TriggerbotKey = Enum.KeyCode.Unknown, ClickTeleportKey = Enum.KeyCode.Unknown, ClickDeleteKey = Enum.KeyCode.Unknown, FreecamKey = Enum.KeyCode.Unknown, AirSwimKey = Enum.KeyCode.Unknown, FlyBypassKey = Enum.KeyCode.Unknown, EmoteHubKey = Enum.KeyCode.Comma, AnimPickerKey = Enum.KeyCode.Comma, ModuleDisableMode = false,
    SkyboxChangerActive = false, SkyboxMode = "All Same", SkyboxAsset = "", SkyboxFPS = 15,
    SkyboxFt = "", SkyboxBk = "", SkyboxLf = "", SkyboxRt = "", SkyboxUp = "", SkyboxDn = "",
    Climb = false, ClimbSpeed = 25, ClimbMantle = true, WallRun = false, FlyBypass = false, FlyBypassVersion = "V2", FlightAnimSet = "Flight Pack", FlyBypassAutoNoclip = true, FlyBypassShiftBoost = true, InstantRespawn = false,
    PathfindingWalk = false, CustomIdleAnim = false, CustomIdleID = "rbxassetid://507766666",
    JoinLeaveToasts = true, ServerAgeHUD = false,
    HideNametags = false, ShowNamesHideRoblox = true, CustomNametag = false, CustomNametagText = "WeAreSkidding",
    RandomizeUIText = false, CustomUIText = "", UISpoofObjects = {}, SpoofConn = nil,
    SessionSpoofName = "Guest_" .. math.random(1000, 9999),
    MapXray = false, NoFog = false, NoBlur = false, ClearVision = false, FullBright = false, TimeCycle = false, TimeCycleSpeed = 1,
    TimeOfDay = 14, CameraMaxZoom = 128, ViewModelFOV = 70,
    ClickDelete = false, CameraFOV = 70, ForceShiftLock = false, ESPColor = "Red", AntiAnchor = false,
    No3DRender = false, No3DRenderDisableCover = false, No3DRenderCustomCover = "", No3DRenderCapFPS = true, No3DRenderTargetFPS = 15, No3DRenderReduceQuality = true, FPSCap = 144, ClickTeleport = false, SprintEnabled = false, SprintSpeed = 35,
    HeadSitActive = false, HeadSitTargetPlayer = nil, HeadSitHeightOffset = 0, AirSwim = false, AirSwimSpeed = 35, AirSwimCameraRelative = true, HatDropScatter = false,
    ReturnByDeath = false, ReturnByDeathSound = true, ReturnByDeathVolume = 2, ReturnByDeathCustomId = "", ReturnByDeathPresetIdx = 1,
    NoParticles = false,
    AudioVisualizer = false, AudioVisualizerMode = 1, AudioVisualizerThemeIdx = 1, AudioVisualizerSensitivity = 1.0, AudioVisMusicOnly = true, AudioVisIncludeSFX = false, AudioVisIncludeVoices = false, AudioVisIncludeFootsteps = false, LoadingScreenMode = "Normal",
    ViewportESP = false, ViewportESPKey = Enum.KeyCode.P, ViewportESPSkipTeam = false, ViewportESPAmbient = "Natural", ViewportESPLightColor = "White", ViewportESPOpacity = 100,
    UIFont = "RobotoBold", UIScale = 1.0, UIAutoScale = true,
    UISoundEnabled = true, UISoundVolume = 0.45, UITransparencyMode = "Classic", UIStyleChosen = false, PanelCarbonBg = true, CarbonTintEnabled = false, CarbonTintHex = "#FFFFFF", UITextOutlineMode = "Black Outline", ShowMobileToggle = true, ForceMobileToggle = false,
    ShowSupportPrompt = true, TutorialCompleted = false, TutorialLanguage = "EN", UILanguage = "EN", LanguageChosen = false, ShowTutorialOnStart = false,
    OptifineZoomEnabled = false, OptifineZoomMode = "Hold Key", OptifineZoomKey = Enum.KeyCode.C, OptifineZoomFOV = 18, OptifineZoomSmoothness = 14, OptifineZoomSmoothCam = true, OptifineZoomScroll = true, OptifineZoomReach = 0,
    MobileFloatingBindsEnabled = false, MobileBindsAutoShow = false, MobileBindsUserOverride = nil, MobileAutoOpenFieldUI = true, MobilePromptRememberMode = "ask", DeltaKeyboardRemembered = false, MobileFloatingRemembered = nil, MobileBindScale = 1.0, MobileBindOpacity = 0.88, MobileOptionOpacity = 0.48, MobileBindLock = false, MobileBindShape = "Pill", MobileBinds = {},
    CheckpointAutoSpawn = false, CheckpointShowMarkers = true, CheckpointsData = nil,
    PlayerLogsEnabled = false,
    MusicNovolineLyrics = true,
    RewindActive = false, RewindLength = 60, RewindSpeed = 1, RewindKey = Enum.KeyCode.Unknown, RewindShowButtons = true,
    UltraShadersActive = false, ShaderFollowMapTime = true, ShaderOverrideSky = true, ShaderDynamicExposure = true,
    ShaderDynamicAmbience = true, ShaderSunRays = true, ShaderDOF = true, ShaderMaterialEnhance = true, ShaderAtmoHaze = true,
    ShaderLook = "Classic", ShaderContrast = 20, ShaderSaturation = 14,
    SkyPushActive = false, SkyPushSpeed = 34, SkyPushHeight = 36, SkyPushContinuous = false, SkyPushFollow = true,
    SkyPushShowHUD = false, SkyPushLiftKey = Enum.KeyCode.E, SkyPushProneKey = Enum.KeyCode.X, SkyPushTargetName = "",
    AdonisBypassed = false,
    AnnoyActive = false, AnnoyTargetName = "", AnnoyRadius = 3, AnnoyInterval = 0.05,
    AntiKnockbackActive = false, AntiKnockbackCapMult = 1.6, AntiKnockbackMaxY = 90,
    AntiTripActive = false,
    BackpackCarryActive = false, BackpackCarryTargetName = "",
    BlackholeActive = false, BlackholeHeight = 10, BlackholeSpinSpeed = 45, BlackholePullStrength = 4,
    ChatEditCover = ".",
    DashActive = false, DashPower = 1.0, DashKey = Enum.KeyCode.X,
    DriftActive = false, DriftSpeed = 1.0,
    FakeoutDuration = 0.5,
    NilCharActive = false,
    NPCESPActive = false, NPCESPMaxDistance = 450, NPCESPGlowCount = 12, NPCESPShowHealth = true,
    ShoulderSit2Active = false, ShoulderSit2TargetName = "", ShoulderSit2Side = "Center",
    VCBoosterActive = false, VCBoosterGain = 3.0,
    AntiSit = false, GraphicsReducer = false, AutoRejoin = false, MusicPlayerActive = false, RobloxVersion = false, RobloxVersionScaleX = 0, RobloxVersionOffsetX = 18, RobloxVersionScaleY = 1, RobloxVersionOffsetY = -18, NetworkChat = false, NetworkTags = false, ShowNetworkUsersHUD = true, ShowNetworkHeadTags = true, FreecamSpeed = 40, SpectateTPMethod = "Normal TP", SpectateTweenSpeed = 100, TracerOrigin = "Bottom",
    LagReducePotatoMode = true, LagReduceShadows = true, LagReduceDecals = true, LagReduceParticles = true, LagReduceEffects = true,
    FloatBody = nil, WaterPlat = nil, WaterRaycastParams = nil, TallWalkTrack = nil, TallIdleTrack = nil,
    CustomIdleTrack = nil, TallRunningConn = nil, GodModeConn = nil,
    OriginalLightingEffects = {}, OriginalFogStart = nil, OriginalFogEnd = nil, LatestFogState = nil, OriginalAtmospheres = {},
    Connections = {}, ChatConnections = {}, ESPPool = {}, OverheadPool = {}, AirWalkPlat = nil,
    LastSafePosition = nil, ChatHistory = {}, FavoriteMaps = {},
    FlyKey = Enum.KeyCode.Unknown, NoClipKey = Enum.KeyCode.Unknown, BHopKey = Enum.KeyCode.Unknown,
    InfJumpKey = Enum.KeyCode.Unknown, GhostKey = Enum.KeyCode.Unknown,
    JumpStrengthKey = Enum.KeyCode.Unknown, WalkFlingKey = Enum.KeyCode.Unknown,
    ThemeColor = "Galaxy", ThemeGradientStyle = "Linear Gradient", ThemeGradientAngle = "Horizontal (0°)", CustomThemeHex = "#8D2FC4", GalaxyBgStyle = "Deep Space (Black)", GalaxyCustomBgHex = "#080810", TextAnimationStyle = "Static", HUDWatermark = true, HUDCoords = true, HUDArrayList = true, HUDArrayListTransparent = false, HUDArrayListOutside = true,
    MacroKey = Enum.KeyCode.Unknown, MacroText = "WeAreSkidding On Top!", UIToggleKey = Enum.KeyCode.RightControl,
    AimbotHoldMode = "Always", AimbotHoldKey = Enum.KeyCode.Unknown, GrabPlayerKey = Enum.KeyCode.G, GrabPlayerRange = 30, GrabPlayerDist = 4, GrabPlayerTarget = "Crosshair", GrabPlayerMode = "In Front", HUDArrayListX = 12, HUDArrayListY = 140, HUDArrayListManualX = false,
    TriggerbotActive = false, TriggerbotTeamCheck = true, TriggerbotIgnoreFriends = false, TriggerbotDelay = 0.05,
    PanicKey = Enum.KeyCode.End, UserIDGrabKey = Enum.KeyCode.K,
    EulaAccepted = false,
    currentOptionsModule = "",
    OutOfViewIndicators = false, OutOfViewIndicatorRadius = 200, OutOfViewTeamCheck = false, OutOfViewMaxDistance = 300, OutOfViewSize = 10,
    RadarActive = false, RadarSize = 320, RadarRange = 150, RadarOpacity = 74,
    MinimapActive = false, MinimapFPS = 60, MinimapKey = Enum.KeyCode.Unknown,
    AutoplayBotKey = Enum.KeyCode.Unknown,
    FirePromptsFilter = "", FirePromptsDistance = 500,
    FireCDFilter = "", FireCDDistance = 500,
    FireTouchinterestsActive = false, FireTouchFilter = "", FireTouchDistance = 100,
    ESPPreviewActive = false, ESPPreviewKey = Enum.KeyCode.Unknown,
    PaperDollActive = false, PaperDollLight = "Classic", PaperDollFit = true, PaperDollViewMode = "Front", PaperDollOnlyMoving = false,
    PaperDollScale = 1.0, PaperDollX = 16, PaperDollY = -20, PaperDollKey = Enum.KeyCode.Unknown,
    ConfigSchemaVersion = 5
}

State.serverStatsLabels = { region = nil, ping = nil, players = nil, age = nil }
State.rowRegion = { SetValue = function(self, val) if State.serverStatsLabels.region then State.serverStatsLabels.region.Text = tostring(val) end end }
State.rowPing = { SetValue = function(self, val) if State.serverStatsLabels.ping then State.serverStatsLabels.ping.Text = tostring(val) end end }
State.rowPlayers = { SetValue = function(self, val) if State.serverStatsLabels.players then State.serverStatsLabels.players.Text = tostring(val) end end }
State.rowAge = { SetValue = function(self, val) if State.serverStatsLabels.age then State.serverStatsLabels.age.Text = tostring(val) end end }

State.spectateStatsLabels = { name = nil, hp = nil, team = nil }
State.specNameRow = {
    SetValue = function(self, val) if State.spectateStatsLabels.name then State.spectateStatsLabels.name.Text = tostring(val) end end,
    SetColor = function(self, col) if State.spectateStatsLabels.name then State.spectateStatsLabels.name.TextColor3 = col end end
}
State.specHpRow = { SetValue = function(self, val) if State.spectateStatsLabels.hp then State.spectateStatsLabels.hp.Text = tostring(val) end end }
State.specTeamRow = { SetValue = function(self, val) if State.spectateStatsLabels.team then State.spectateStatsLabels.team.Text = tostring(val) end end }

State.rowHomeFPS = { SetValue = function() end }
State.rowHomePing = { SetValue = function() end }
State.rowHomeRegion = { SetValue = function() end }

State.activeChatFeed = nil
State.rowHomeChatFeed = { AddEntry = function(self, text, color) if State.activeChatFeed then State.activeChatFeed:AddEntry(text, color) end end }
State.activeConsoleFeed = nil
State.rowConsoleFeed = {
    Clear = function(self) if State.activeConsoleFeed then State.activeConsoleFeed:Clear() end end,
    AddEntry = function(self, text, color) if State.activeConsoleFeed then State.activeConsoleFeed:AddEntry(text, color) end end
}

State.fpsCount, State.lastFpsTick, State.lastPingTick, State.pingVal = 0, tick(), tick(), 0
State.flingAllTarget, State.flingAllTime = nil, 0
State.lastCameraYaw = nil
State.lastAirVelocity = nil

State.updateGameDefaults = function(targetHum)
    pcall(function()
        local char = VH.Services.LP and VH.Services.LP.Character
        local hum = targetHum or (char and (char:FindFirstChildOfClass("Humanoid") or char:FindFirstChild("Humanoid")))
        if hum then
            local S = State.S
            local isSpeedModified = S and (S.ForceWalkSpeed or S.TallAnim or S.SprintEnabled or S.BHop or S.WalkFling or S.DriftActive)
            local isJumpModified = S and (S.ForceJumpPower or S.TallAnim)

            if not isSpeedModified then
                State.gameDefaultSpeed = hum.WalkSpeed
                if S and (not S.WalkSpeed or S.WalkSpeed < hum.WalkSpeed) then
                    S.WalkSpeed = hum.WalkSpeed
                end
            end
            if not isJumpModified then
                State.gameDefaultJumpPower = hum.JumpPower
                State.gameDefaultUseJumpPower = hum.UseJumpPower
                if S and (not S.JumpPower or S.JumpPower < hum.JumpPower) then
                    S.JumpPower = hum.JumpPower
                end
            end
        end
    end)
end

pcall(function()
    if VH.Services.LP then
        local watchers = {}
        local generation = 0
        function State.releaseHumanoidWatchers()
            generation += 1
            for _, conn in ipairs(watchers) do conn:Disconnect() end
            table.clear(watchers)
        end
        local function bindHum(char)
            if not State.uiRunning or not char or char ~= VH.Services.LP.Character then return end
            State.releaseHumanoidWatchers()
            local token = generation
            local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
            if hum and State.uiRunning and generation == token and char == VH.Services.LP.Character then
                State.updateGameDefaults(hum)
                pcall(function()
                    watchers[1] = hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                        if token ~= generation or not State.uiRunning then return end
                        local S = State.S
                        local isSpeedModified = S and (S.ForceWalkSpeed or S.TallAnim or S.SprintEnabled or S.BHop or S.WalkFling or S.DriftActive)
                        if not isSpeedModified then
                            State.gameDefaultSpeed = hum.WalkSpeed
                            if State.S then
                                State.S.WalkSpeed = hum.WalkSpeed
                            end
                            if State.onGameSpeedChanged then
                                pcall(State.onGameSpeedChanged, hum.WalkSpeed)
                            end
                        end
                    end)
                    watchers[2] = hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
                        if token ~= generation or not State.uiRunning then return end
                        local S = State.S
                        local isJumpModified = S and (S.ForceJumpPower or S.TallAnim)
                        if not isJumpModified then
                            State.gameDefaultJumpPower = hum.JumpPower
                            State.gameDefaultUseJumpPower = hum.UseJumpPower
                            if State.S then
                                State.S.JumpPower = hum.JumpPower
                            end
                            if State.onGameJumpChanged then
                                pcall(State.onGameJumpChanged, hum.JumpPower)
                            end
                        end
                    end)
                end)
            end
        end

        if VH.Services.LP.Character then
            task.spawn(bindHum, VH.Services.LP.Character)
        end
        table.insert(State.S.Connections, VH.Services.LP.CharacterAdded:Connect(bindHum))
        table.insert(State.S.Connections, VH.Services.LP.CharacterRemoving:Connect(State.releaseHumanoidWatchers))
    end
end)

VH.ESPSync = {
    listeners = {},
    Register = function(self, key, callback)
        if not self.listeners[key] then
            self.listeners[key] = {}
        end
        table.insert(self.listeners[key], callback)
        return function()
            local idx = table.find(self.listeners[key], callback)
            if idx then table.remove(self.listeners[key], idx) end
        end
    end,
    Set = function(self, key, value, source)
        State.S[key] = value
        if value == false and VH.Cleanup and VH.Cleanup.hideModuleESP then
            pcall(VH.Cleanup.hideModuleESP, key)
        end
        if VH.Config and VH.Config.saveConfig then
            pcall(VH.Config.saveConfig)
        end
        if self.listeners[key] then
            for _, cb in ipairs(self.listeners[key]) do
                pcall(cb, value, source)
            end
        end
    end
}
State.ESPSync = VH.ESPSync

VH.State = State
return State
