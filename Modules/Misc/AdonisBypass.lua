local VH = _G.VoidHub
local State = VH.State
local S = State.S
local Utils = VH.Utils
local UI = VH.UI

local notify = Utils.notify
local registerModule = UI.registerModule
local addButtonOption = UI.addButtonOption
local addInfoRowOption = UI.addInfoRowOption

local bypassApplied = false
local statusRow = nil

local function runAdonisBypass()
    if bypassApplied then
        notify("Adonis Bypass is already active!", Color3.fromRGB(50, 195, 75))
        return
    end

    task.spawn(function()
        local ok, resultMsg = pcall(function()
            local getgcFn = getgc or (debug and debug.getgc)
            local hookFn = hookfunction
            local renv = getrenv and getrenv() or nil
            local debugInfo = (renv and renv.debug and renv.debug.info) or (debug and debug.info)
            local newcclosureFn = newcclosure

            if type(getgcFn) ~= "function" or type(hookFn) ~= "function" or type(debugInfo) ~= "function" or type(newcclosureFn) ~= "function" then
                return "UNSUPPORTED"
            end

            local okGc, gc = pcall(getgcFn, true)
            if not okGc or type(gc) ~= "table" then
                return "GC_FAILED"
            end

            local detectedMeth = nil
            local killMeth = nil

            for _, value in ipairs(gc) do
                if type(value) == "table" then
                    local detected = rawget(value, "Detected")
                    local kill = rawget(value, "Kill")

                    if type(detected) == "function" and not detectedMeth then
                        detectedMeth = detected
                        hookFn(detectedMeth, function()
                            return true
                        end)
                    end

                    if rawget(value, "Variables") and rawget(value, "Process") and type(kill) == "function" and not killMeth then
                        killMeth = kill
                        hookFn(killMeth, function() end)
                    end
                end
            end

            if detectedMeth then
                local envTbl = (getgenv and getgenv()) or _G
                if not envTbl._orig_debug_info then
                    envTbl._orig_debug_info = (debug and debug.info) or debugInfo
                end
                local origHook
                origHook = hookFn(debugInfo, newcclosureFn(function(...)
                    local funcArg = ...
                    if funcArg == detectedMeth then
                        return coroutine.yield(coroutine.running())
                    end
                    return origHook(...)
                end))
                return "OK"
            end

            return "NOT_FOUND"
        end)

        if not ok then
            if statusRow then statusRow:SetValue("Error") end
            notify("Adonis Bypass failed: " .. tostring(resultMsg), Color3.fromRGB(218, 38, 38))
        elseif resultMsg == "OK" then
            bypassApplied = true
            S.AdonisBypassed = true
            if statusRow then statusRow:SetValue("Bypassed") end
            notify("Adonis Anti-Cheat Bypassed!", Color3.fromRGB(50, 195, 75))
        elseif resultMsg == "NOT_FOUND" then
            if statusRow then statusRow:SetValue("No Adonis Found") end
            notify("Adonis not detected in this game.", Color3.fromRGB(241, 196, 15))
        elseif resultMsg == "UNSUPPORTED" then
            if statusRow then statusRow:SetValue("Unsupported Exec") end
            notify("Executor missing hookfunction/getgc/newcclosure!", Color3.fromRGB(218, 38, 38))
        else
            if statusRow then statusRow:SetValue("Failed") end
            notify("Adonis Bypass could not scan GC.", Color3.fromRGB(218, 38, 38))
        end
    end)
end

registerModule("Misc", "Adonis Bypass", 720, 50, false, false, runAdonisBypass, function(drawer)
    statusRow = addInfoRowOption(drawer, "Status", bypassApplied and "Bypassed" or "Ready")
    addButtonOption(drawer, "Run Adonis Bypass", runAdonisBypass)
end, false)
