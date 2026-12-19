local VH = _G.VoidHub
local State = VH.State
local S = State.S
local UI = VH.UI

local registerModule = UI.registerModule

local addSliderOption = UI.addSliderOption
local addDropdownOption = UI.addDropdownOption
local addButtonOption = UI.addButtonOption

local saveConfig = VH.Config.saveConfig
local ESPSync = VH.ESPSync

-- Both surfaces use the same eight line segments in screen coordinates.
local extraStyles = {"Split diamond", "Focus", "Side rails", "Chevron"}
local boxStyles = {"Full", "Corners", "3D Box", "Brackets", "Tech Hex", "Top-Bottom"}
local frames = {styles = boxStyles, preview = {"Follow module"}, custom = {}}
for _, name in ipairs(extraStyles) do
    frames.custom[name] = true
    table.insert(frames.preview, name)
end
for _, name in ipairs(boxStyles) do table.insert(frames.preview, name) end
for _, name in ipairs(extraStyles) do table.insert(boxStyles, name) end

function frames.draw(style, x, y, w, h, color, lines, paint)
    local right, bottom = x + w, y + h
    local cx, cy = x + w / 2, y + h / 2
    local d = math.min(w * 0.18, h * 0.12, 15)
    local function line(i, ax, ay, bx, by, weight)
        paint(lines[i], Vector2.new(ax, ay), Vector2.new(bx, by), color, weight or 1.5)
    end
    if style == "Split diamond" then
        for i = 0, 3 do
            local sx, sy = i % 2 == 0 and -1 or 1, i < 2 and -1 or 1
            local dx, dy = sx * w / 2, sy * h / 2
            line(i*2+1, cx, cy+dy, cx+dx*0.38, cy+dy*0.62, 2)
            line(i*2+2, cx+dx*0.62, cy+dy*0.38, cx+dx, cy)
        end
    elseif style == "Focus" then
        line(1, cx-d, y, cx+d, y, 2)
        line(2, cx-d, bottom, cx+d, bottom, 2)
        line(3, x, cy-d, x, cy+d, 2)
        line(4, right, cy-d, right, cy+d, 2)
        line(5, x, y+d, x+d, y)
        line(6, right-d, y, right, y+d)
        line(7, right, bottom-d, right-d, bottom)
        line(8, x+d, bottom, x, bottom-d)
    elseif style == "Side rails" then
        for i = 0, 1 do
            local edge, sign = i == 0 and x or right, i == 0 and 1 or -1
            local k = i*4
            line(k+1, edge, y, edge, cy-d, 1)
            line(k+2, edge, cy+d, edge, bottom, 1)
            line(k+3, edge, cy-d/2, edge, cy+d/2, 3)
            line(k+4, edge, cy, edge+sign*d/2, cy, 1)
        end
    elseif style == "Chevron" then
        for i = 0, 1 do
            local edge, sign = i == 0 and y or bottom, i == 0 and 1 or -1
            local k, inset = i*4, edge+sign*d/2
            line(k+1, x, inset, cx-d, inset, 1)
            line(k+2, cx-d, inset, cx, edge, 2)
            line(k+3, cx, edge, cx+d, inset, 2)
            line(k+4, cx+d, inset, right, inset, 1)
        end
    else
        return false
    end
    return true
end

function frames.paintStroke(stroke, a, b, color, width)
    stroke.From, stroke.To = a, b
    stroke.Color, stroke.Thickness = color, width
    stroke.Transparency, stroke.Visible = 1, true
end

VH.boxFrames = frames
local colorOptions = {"Team Color", "Red", "Green", "Blue", "Yellow", "Cyan", "White"}

local transparencySliderObj = nil
local colorDropdownObj = nil
local boxStyleDropdownObj = nil

registerModule("Render", "ESP Box Outlines", 440, 50, true, S.ESPBoxes, function(v)
    if ESPSync then
        ESPSync:Set("ESPBoxes", v, "ESPBoxOutlines")
    else
        S.ESPBoxes = v
        saveConfig()
    end
end, function(drawer)
    transparencySliderObj = addSliderOption(drawer, "Box Transparency (%)", 0, 100, (S.ESPTransparency or 0.8) * 100, function(v)
        if ESPSync then
            ESPSync:Set("ESPTransparency", v / 100, "ESPBoxOutlines")
        else
            S.ESPTransparency = v / 100
            saveConfig()
        end
    end)
    colorDropdownObj = addDropdownOption(drawer, "ESP Scheme Color", colorOptions, table.find(colorOptions, S.ESPColor) or 1, function(_, opt)
        if ESPSync then
            ESPSync:Set("ESPColor", opt, "ESPBoxOutlines")
        else
            S.ESPColor = opt
            saveConfig()
        end
    end)
    boxStyleDropdownObj = addDropdownOption(drawer, "ESP Box Style", boxStyles, table.find(boxStyles, S.ESPBoxStyle) or 1, function(_, opt)
        S.PreviewFrameStyle = frames.preview[1]
        if ESPSync then
            ESPSync:Set("ESPBoxStyle", opt, "ESPBoxOutlines")
        else
            S.ESPBoxStyle = opt
            saveConfig()
        end
        if VH.followBoxStyle then VH.followBoxStyle() end
    end)
    if addButtonOption then
        addButtonOption(drawer, "Open ESP Preview", function()
            if VH.openESPPreview then
                pcall(VH.openESPPreview)
            elseif UI.moduleButtons["ESP Preview"] and UI.moduleButtons["ESP Preview"].SetActive then
                UI.moduleButtons["ESP Preview"].SetActive(true)
            end
        end)
    end
end, false)

if ESPSync then
    ESPSync:Register("ESPTransparency", function(val, source)
        if source ~= "ESPBoxOutlines" and transparencySliderObj and transparencySliderObj.Set then
            transparencySliderObj.Set(math.round((val or 0.8) * 100))
        end
    end)

    ESPSync:Register("ESPColor", function(val, source)
        if source ~= "ESPBoxOutlines" and colorDropdownObj and colorDropdownObj.Set then
            colorDropdownObj.Set(val or "Team Color")
        end
    end)

    ESPSync:Register("ESPBoxStyle", function(val, source)
        if source ~= "ESPBoxOutlines" and boxStyleDropdownObj and boxStyleDropdownObj.Set then
            boxStyleDropdownObj.Set(val or "Full")
        end
    end)

    ESPSync:Register("ESPBoxes", function(val, source)
        if source ~= "ESPBoxOutlines" and UI.moduleButtons and UI.moduleButtons["ESP Box Outlines"] and UI.moduleButtons["ESP Box Outlines"].SetActive then
            local item = UI.moduleButtons["ESP Box Outlines"]
            if item.SyncActive then item.SyncActive(val) else item.SetActive(val) end
        end
    end)
end
