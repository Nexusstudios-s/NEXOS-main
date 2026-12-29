-- Diagnostico de las animaciones de vuelo "Poder" y "Super Heroes".
-- Ejecutalo en tu executor, dentro del juego, con personaje R15. Copia lo que salga.
local Players = game:GetService("Players")
local Market = game:GetService("MarketplaceService")

local sets = {
    { "Poder",        { Idle = "114896536947600", Move = "137711476245728", Fast = "86646168646038" } },
    { "Super Heroes", { Idle = "76104734849360",  Move = "120035967009813", Fast = "83197813917117" } },
}

local lines = {}
local function log(s) table.insert(lines, s); print(s) end

local char = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
local hum = char:WaitForChild("Humanoid")
local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
log("Rig: " .. hum.RigType.Name)

local function testLoad(animId)
    local anim = Instance.new("Animation")
    anim.AnimationId = animId
    local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
    if not ok then return "ERROR " .. tostring(track) end
    local t0 = os.clock()
    while track.Length <= 0 and os.clock() - t0 < 6 do task.wait(0.1) end
    local len = track.Length
    track:Destroy()
    return len > 0 and string.format("OK (%.2fs)", len) or "NO CARGA"
end

for _, entry in ipairs(sets) do
    for _, slot in ipairs({ "Idle", "Move", "Fast" }) do
        local id = entry[2][slot]
        log(("== %s / %s / %s"):format(entry[1], slot, id))

        local ok, info = pcall(function() return Market:GetProductInfo(tonumber(id)) end)
        log(ok and ("  nombre: %s | tipo: %s"):format(tostring(info.Name), tostring(info.AssetTypeId))
            or ("  info: " .. tostring(info)))

        log("  directo: " .. testLoad("rbxassetid://" .. id))

        local got, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
        if not got then
            log("  GetObjects: " .. tostring(objs))
        else
            for _, obj in ipairs(objs) do
                local all = obj:GetDescendants()
                table.insert(all, 1, obj)
                for _, d in ipairs(all) do
                    if d:IsA("Animation") then
                        log(("  interno: %s -> %s"):format(d.AnimationId, testLoad(d.AnimationId)))
                    end
                end
            end
        end
    end
end

if setclipboard then setclipboard(table.concat(lines, "\n")); print("Resultado copiado al portapapeles") end
