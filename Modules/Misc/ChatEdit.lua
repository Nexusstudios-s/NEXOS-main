local VH = _G.VoidHub
local Services = VH.Services
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local LP = Services.LP
local notify = Utils.notify
local registerModule = UI.registerModule
local addTextboxOption = UI.addTextboxOption
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption
local saveConfig = VH.Config.saveConfig

local activeHook = nil
local coverText = S.ChatEditCover or "."
local editedText = ""
local statusRow = nil

local disposed, pending = false, {}
Utils.registerCleanup("ChatEdit", function()
    disposed, activeHook, statusRow = true, nil, nil
    for conn in pairs(pending) do conn:Disconnect() end
    table.clear(pending)
end)

local function cloneRef(obj)
    if not obj then return nil end
    if type(cloneref) == "function" then
        local ok, r = pcall(cloneref, obj)
        if ok and r then return r end
    end
    return obj
end

local function getTcsAndChannel()
    local okT, tcs = pcall(function() return cloneRef(Services.TextChatService or game:GetService("TextChatService")) end)
    if not okT or not tcs then return nil, nil end
    local channels = tcs:FindFirstChild("TextChannels")
    if not channels then return nil, tcs end
    local ch = channels:FindFirstChild("RBXGeneral")
    if not ch then
        for _, c in ipairs(channels:GetChildren()) do
            if c:IsA("TextChannel") then
                ch = c
                break
            end
        end
    end
    return cloneRef(ch), tcs
end

local function getTextSource(channel)
    if not channel or not LP then return nil end
    for _, c in ipairs(channel:GetChildren()) do
        if c:IsA("TextSource") and c.UserId == LP.UserId then
            return cloneRef(c)
        end
    end
    return nil
end

local function getHiddenSignal(tcs, name)
    local fn = gethiddenproperty or gethiddenprop
    if type(fn) ~= "function" then return nil end
    local ok, val = pcall(fn, tcs, name)
    return (ok and val) or nil
end

local function fireChatEdit(tcs, text, messageId, source, channel)
    if type(replicatesignal) ~= "function" then return false end
    local attempts = {
        { "ClientToServerMessageReplicateSignalV2", function(sig) replicatesignal(sig, text, "b", messageId, source, channel) end },
        { "ClientToServerMessageReplicateSignalV3", function(sig) replicatesignal(sig, text, "b", messageId, source, channel, false, false) end },
        { "ClientToServerMessageReplicateSignalV3", function(sig) replicatesignal(sig, text, "b", messageId, source, channel, true, false) end },
        { "ClientToServerMessageReplicateSignalV4", function(sig) replicatesignal(sig, text, "b", messageId, source, channel, false, false, "", "") end },
        { "ClientToServerMessageReplicateSignalV4", function(sig) replicatesignal(sig, text, "b", messageId, source, channel, true, false, "", "") end },
        { "ClientToServerMessageReplicateSignal", function(sig) replicatesignal(sig, text, "", "b", messageId, source, channel) end }
    }
    for _, item in ipairs(attempts) do
        local sig = getHiddenSignal(tcs, item[1])
        if sig then
            local ok = pcall(item[2], sig)
            if ok then return true end
        end
    end
    return false
end

local function hookCoverMessage(cover)
    if disposed then return false end
    if type(replicatesignal) ~= "function" then
        if statusRow then statusRow:SetValue("No replicatesignal") end
        notify("ChatEdit: Executor lacks replicatesignal — a stronger executor is required!", Color3.fromRGB(218, 38, 38))
        return false
    end

    local channel, tcs = getTcsAndChannel()
    if not channel then
        if statusRow then statusRow:SetValue("No RBXGeneral") end
        notify("ChatEdit: TextChatService channel not found!", Color3.fromRGB(218, 38, 38))
        return false
    end

    local source = getTextSource(channel)
    if not source then
        if statusRow then statusRow:SetValue("No TextSource") end
        notify("ChatEdit: Local TextSource not found!", Color3.fromRGB(218, 38, 38))
        return false
    end

    local msgText = (type(cover) == "string" and cover ~= "") and cover or "."
    local captured = nil
    local conn = tcs.MessageReceived:Connect(function(msg)
        if captured then return end
        local src = msg.TextSource
        if src and LP and src.UserId == LP.UserId and msg.Text == msgText then
            captured = msg
        end
    end)

    pending[conn] = true
    local okSend = pcall(function()
        channel:SendAsync(msgText)
    end)
    if disposed then return false end
    if not okSend then
        pending[conn] = nil
        conn:Disconnect()
        if statusRow then statusRow:SetValue("Send Failed") end
        notify("ChatEdit: Failed to send cover message!", Color3.fromRGB(218, 38, 38))
        return false
    end

    local t0 = os.clock()
    while not disposed and os.clock() - t0 < 4 do
        if captured and captured.MessageId and captured.MessageId ~= "" and captured.Status ~= Enum.TextChatMessageStatus.Sending then
            break
        end
        task.wait(0.05)
    end
    conn:Disconnect()
    pending[conn] = nil
    if disposed then return false end

    if not captured or not captured.MessageId or captured.MessageId == "" then
        if statusRow then statusRow:SetValue("No MessageId") end
        notify("ChatEdit: Could not capture MessageId from cover!", Color3.fromRGB(218, 38, 38))
        return false
    end

    if captured.TextSource then
        source = cloneRef(captured.TextSource)
    end

    activeHook = {
        id = captured.MessageId,
        source = source,
        channel = channel,
        tcs = tcs,
        cover = msgText
    }

    task.wait(0.6)
    if disposed then return false end
    if statusRow then statusRow:SetValue("Hooked!") end
    notify("ChatEdit hooked cover message! Now press Apply.", Color3.fromRGB(50, 195, 75))
    return true
end

local function applyChatEdit(payload)
    if disposed then return end
    if type(payload) ~= "string" or payload == "" then
        notify("ChatEdit: Enter edited text first!", Color3.fromRGB(241, 196, 15))
        return false
    end
    if not activeHook then
        notify("ChatEdit: Hook a cover message first!", Color3.fromRGB(241, 196, 15))
        return false
    end
    local okFire = fireChatEdit(activeHook.tcs, payload, activeHook.id, activeHook.source, activeHook.channel)
    if not okFire then
        notify("ChatEdit: replicatesignal edit failed on this game.", Color3.fromRGB(218, 38, 38))
        return false
    end
    notify("ChatEdit applied!", Color3.fromRGB(50, 195, 75))
    return true
end

registerModule("Misc", "Chat Edit", 720, 50, false, false, nil, function(drawer)
    local hasRep = (type(replicatesignal) == "function")
    statusRow = addInfoRowOption(drawer, "Hook Status", hasRep and (activeHook and "Hooked!" or "Ready") or "Need Strong Exec")
    if not hasRep then
        notify("ChatEdit requires a stronger executor with replicatesignal support.", Color3.fromRGB(241, 196, 15))
    end

    addTextboxOption(drawer, "Cover Message", coverText, function(txt)
        coverText = (txt and txt ~= "") and txt or "."
        S.ChatEditCover = coverText
        saveConfig()
    end)

    addTextboxOption(drawer, "Edited Message", "New text to replace...", function(txt)
        editedText = txt or ""
    end)

    addButtonOption(drawer, "Hook Cover Message", function()
        task.spawn(hookCoverMessage, coverText)
    end)

    addButtonOption(drawer, "Apply Edit to Hooked", function()
        task.spawn(applyChatEdit, editedText)
    end)

    addButtonOption(drawer, "Send Cover + Auto Edit", function()
        task.spawn(function()
            if editedText == "" then
                notify("ChatEdit: Enter edited text first!", Color3.fromRGB(241, 196, 15))
                return
            end
            if not activeHook or activeHook.cover ~= coverText then
                local ok = hookCoverMessage(coverText)
                if not ok then return end
            end
            applyChatEdit(editedText)
        end)
    end)
end, true, 295, 264)
