local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local Workspace = Services.Workspace or game:GetService("Workspace")
local RunService = Services.RunService or game:GetService("RunService")
local ProximityPromptService = nil
pcall(function() ProximityPromptService = Services.ProximityPromptService or game:GetService("ProximityPromptService") end)

local registerModule = UI.registerModule
local saveConfig = VH.Config.saveConfig

local activeToken = 0
local conns = {}
local origHoldDurations = setmetatable({}, { __mode = "k" })
local recentTriggered = setmetatable({}, { __mode = "k" })

local function applyInstantToPrompt(prompt)
    if not S.InstantPrompts or not State.uiRunning then return end
    if not prompt or not prompt.Parent or prompt.ClassName ~= "ProximityPrompt" then return end
    if origHoldDurations[prompt] == nil then
        origHoldDurations[prompt] = prompt.HoldDuration
    end
    if prompt.HoldDuration ~= 0 then
        prompt.HoldDuration = 0
    end
end

local function stopInstantPrompts()
    activeToken = activeToken + 1
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    conns = {}

    for prompt, origHold in pairs(origHoldDurations) do
        if prompt and prompt.HoldDuration == 0 then
            pcall(function() prompt.HoldDuration = origHold end)
        end
    end
    origHoldDurations = setmetatable({}, { __mode = "k" })
    recentTriggered = setmetatable({}, { __mode = "k" })
end

local function startInstantPrompts()
    stopInstantPrompts()
    local myToken = activeToken

    if ProximityPromptService then
        pcall(function()
            table.insert(conns, ProximityPromptService.PromptShown:Connect(function(prompt)
                if S.InstantPrompts and activeToken == myToken then
                    applyInstantToPrompt(prompt)
                end
            end))
        end)
        pcall(function()
            table.insert(conns, ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
                if not (S.InstantPrompts and activeToken == myToken) then return end
                applyInstantToPrompt(prompt)
                if type(fireproximityprompt) == "function" and prompt and prompt.Parent then
                    local now = os.clock()
                    local last = recentTriggered[prompt]
                    if not last or (now - last) > 0.15 then
                        recentTriggered[prompt] = now
                        pcall(fireproximityprompt, prompt)
                    end
                end
            end))
        end)
    end

    if Workspace then
        table.insert(conns, Workspace.DescendantAdded:Connect(function(desc)
            if desc.ClassName == "ProximityPrompt" and S.InstantPrompts and activeToken == myToken then
                applyInstantToPrompt(desc)
            end
        end))

        -- Incremental time-budgeted traversal so already-existing prompts update without frame spikes.
        task.spawn(function()
            local stack = Workspace:GetChildren()
            local sp = #stack
            local steps = 0
            local sliceStart = os.clock()

            while sp > 0 do
                if activeToken ~= myToken or not S.InstantPrompts or not State.uiRunning then
                    return
                end
                local node = stack[sp]
                stack[sp] = nil
                sp = sp - 1

                if node and node.Parent and not node:IsA("Terrain") then
                    if node.ClassName == "ProximityPrompt" then
                        applyInstantToPrompt(node)
                    else
                        local children = node:GetChildren()
                        for i = 1, #children do
                            sp = sp + 1
                            stack[sp] = children[i]
                        end
                    end
                end

                steps = steps + 1
                if steps % 128 == 0 and (os.clock() - sliceStart) >= 0.0015 then
                    RunService.Heartbeat:Wait()
                    sliceStart = os.clock()
                end
            end
        end)
    end
end

if Utils.registerCleanup then
    Utils.registerCleanup("InstantPrompts", function()
        stopInstantPrompts()
    end)
end

registerModule("World", "Instant Prompts", 580, 50, true, S.InstantPrompts, function(v)
    S.InstantPrompts = v
    if v then
        startInstantPrompts()
    else
        stopInstantPrompts()
    end
    saveConfig()
end)

if S.InstantPrompts then
    startInstantPrompts()
end
