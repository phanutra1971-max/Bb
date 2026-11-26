--[[
    MINI WAR PRO SERVER - WAR COMMAND CENTER
    Client-side dashboard / quality-of-life panel.

    Features:
      * Live player/server overview
      * Own plot and building scanner
      * Storage/resource/farm/construction monitor
      * Own army/NPC health monitor
      * Capture-point overview
      * Local camera / graphics / sound options

    This script only reads replicated game state and changes local visuals.
    It does NOT fire game remotes, alter server-owned stats, grant items/cash,
    force captures, or attack other players.
]]

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local GUI_NAME = "MiniWarWarCommandCenter"
local alive = true
local currentPage = "OVERVIEW"
local minimized = false
local panelVisible = true
local lowGraphics = false
local muted = false
local originalShadows = Lighting.GlobalShadows
local originalVolume = SoundService.Volume
local originalFogEnd = Lighting.FogEnd
local originalEnvironmentDiffuse = Lighting.EnvironmentDiffuseScale
local originalEnvironmentSpecular = Lighting.EnvironmentSpecularScale

local oldGui
pcall(function() oldGui = CoreGui:FindFirstChild(GUI_NAME) end)
if oldGui then oldGui:Destroy() end
oldGui = PlayerGui:FindFirstChild(GUI_NAME)
if oldGui then oldGui:Destroy() end

local function readValue(object, key)
    if not object then return nil end
    local ok, result = pcall(function() return object:GetAttribute(key) end)
    if ok and result ~= nil then return result end
    local child = object:FindFirstChild(key)
    if child and child:IsA("ValueBase") then
        return child.Value
    end
    return nil
end

local function numberValue(value, fallback)
    local n = tonumber(value)
    if n == nil then return fallback or 0 end
    return n
end

local function formatNumber(value)
    local n = numberValue(value, 0)
    local sign = n < 0 and "-" or ""
    n = math.floor(math.abs(n) + 0.5)
    local s = tostring(n)
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    out = out:gsub("^,", "")
    return sign .. out
end

local function shortTime(seconds)
    seconds = math.max(0, math.floor(numberValue(seconds, 0)))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 then return string.format("%02d:%02d:%02d", h, m, s) end
    return string.format("%02d:%02d", m, s)
end

local function getCharacterRoot()
    local character = LocalPlayer.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function findOwnPlot()
    local militaryMap = Workspace:FindFirstChild("MilitaryMap")
    local plots = militaryMap and militaryMap:FindFirstChild("PlayerPlots")
    if not plots then return nil end

    -- The scan data shows ownership on the plot's GeneralPrompt.
    for _, plot in ipairs(plots:GetChildren()) do
        local directPlot = plot:FindFirstChild("Plot") or plot
        local buildings = directPlot:FindFirstChild("Buildings", true)
        if buildings then
            local residence = buildings:FindFirstChild("GeneralResidence", true)
            local prompt = residence and residence:FindFirstChild("GeneralPrompt", true)
            if prompt then
                local owner = readValue(prompt, "Owner")
                local ownerId = readValue(prompt, "OwnerUserId")
                if owner == LocalPlayer.Name or tonumber(ownerId) == LocalPlayer.UserId then
                    return plot
                end
            end
        end

        local owner = readValue(plot, "Owner") or readValue(directPlot, "Owner")
        local ownerId = readValue(plot, "OwnerUserId") or readValue(directPlot, "OwnerUserId")
        if owner == LocalPlayer.Name or tonumber(ownerId) == LocalPlayer.UserId then
            return plot
        end
    end
    return nil
end

local function getBuildingsFolder(plot)
    if not plot then return nil end
    local directPlot = plot:FindFirstChild("Plot") or plot
    return directPlot:FindFirstChild("Buildings", true)
end

local snapshot = {
    plot = nil,
    buildings = {},
    units = {},
    capturePoints = {},
    lastScan = 0,
    errorText = nil,
}

local function scanWorld()
    local now = os.clock()
    if now - snapshot.lastScan < 2 then return end
    snapshot.lastScan = now

    local ok, err = pcall(function()
        if not snapshot.plot or not snapshot.plot.Parent or now % 10 < 2 then
            snapshot.plot = findOwnPlot()
        end

        snapshot.buildings = {}
        local buildingsFolder = getBuildingsFolder(snapshot.plot)
        if buildingsFolder then
            for _, building in ipairs(buildingsFolder:GetChildren()) do
                table.insert(snapshot.buildings, building)
            end
        end

        snapshot.units = {}
        local npcFolder = Workspace:FindFirstChild("LocalNpcs")
        if npcFolder then
            for _, npc in ipairs(npcFolder:GetChildren()) do
                local owner = readValue(npc, "owner") or readValue(npc, "Owner")
                if owner == LocalPlayer.Name then
                    table.insert(snapshot.units, npc)
                end
            end
        end

        snapshot.capturePoints = {}
        local tagged = CollectionService:GetTagged("CapturePoint")
        for _, point in ipairs(tagged) do
            if point and point.Parent then
                table.insert(snapshot.capturePoints, point)
            end
        end
        snapshot.errorText = nil
    end)
    if not ok then snapshot.errorText = tostring(err) end
end

local function buildingKind(building)
    local kind = tostring(readValue(building, "type") or "")
    if kind == "Farm" or kind == "GemMine" or readValue(building, "GrownResource") ~= nil
        or readValue(building, "NextCropYield") ~= nil then
        return "Farm"
    end
    if kind == "Military" then return "Military" end
    if kind == "Storage" or readValue(building, "StoredItems") ~= nil then return "Storage" end
    if kind == "Construction" or readValue(building, "buildingCompletionTime") ~= nil then return "Construction" end
    if kind == "House" then return "House" end
    return kind ~= "" and kind or "Other"
end

local function getBuildingStats()
    scanWorld()
    local stats = {
        total = #snapshot.buildings,
        farm = 0, military = 0, storage = 0, construction = 0, house = 0, other = 0,
        storageTotal = 0, storageCapacity = 0, storedResources = {},
        farmCapacity = 0, farmStored = 0, farmReady = 0, farmCount = 0,
        nextCrop = nil, constructionCount = 0, constructionNext = nil,
        militaryCooldowns = {},
    }

    for _, building in ipairs(snapshot.buildings) do
        local kind = buildingKind(building)
        if kind == "Farm" then
            stats.farm = stats.farm + 1
            stats.farmCount = stats.farmCount + 1
            local cap = numberValue(readValue(building, "MaxCapacity"), 0)
            local collected = numberValue(readValue(building, "ResourcesToCollect"), 0)
            stats.farmCapacity = stats.farmCapacity + cap
            stats.farmStored = stats.farmStored + collected
            if collected > 0 then stats.farmReady = stats.farmReady + 1 end
            local nextYield = numberValue(readValue(building, "NextCropYield"), 0)
            if nextYield > 0 and (not stats.nextCrop or nextYield < stats.nextCrop) then
                stats.nextCrop = nextYield
            end
        elseif kind == "Military" then
            stats.military = stats.military + 1
            local fireTime = numberValue(readValue(building, "NextFireTime"), 0)
            if fireTime > os.time() then
                table.insert(stats.militaryCooldowns, {
                    name = building.Name,
                    time = fireTime,
                })
            end
        elseif kind == "Storage" then
            stats.storage = stats.storage + 1
            stats.storageTotal = stats.storageTotal + numberValue(readValue(building, "StoredItems"), 0)
            for key, value in pairs(building:GetAttributes()) do
                if type(value) == "number" and key ~= "id" then
                    if key ~= "StoredItems" then
                        stats.storedResources[key] = (stats.storedResources[key] or 0) + value
                    end
                end
            end
        elseif kind == "Construction" then
            stats.construction = stats.construction + 1
            stats.constructionCount = stats.constructionCount + 1
            local doneAt = numberValue(readValue(building, "buildingCompletionTime"), 0)
            if doneAt > os.time() and (not stats.constructionNext or doneAt < stats.constructionNext) then
                stats.constructionNext = doneAt
            end
        elseif kind == "House" then
            stats.house = stats.house + 1
        else
            stats.other = stats.other + 1
        end
    end
    table.sort(stats.militaryCooldowns, function(a, b) return a.time < b.time end)
    return stats
end

local function getUnitStats()
    scanWorld()
    local totalHP, maxHP = 0, 0
    local typeCounts = {}
    local list = {}
    for _, unit in ipairs(snapshot.units) do
        local hp = numberValue(readValue(unit, "HP"), 0)
        local max = numberValue(readValue(unit, "MaxHP"), 0)
        totalHP = totalHP + hp
        maxHP = maxHP + max
        local name = tostring(readValue(unit, "configName") or unit.Name)
        typeCounts[name] = (typeCounts[name] or 0) + 1
        table.insert(list, {name = name, hp = hp, max = max})
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return {count = #snapshot.units, hp = totalHP, maxHP = maxHP, types = typeCounts, list = list}
end

local function getCaptureStats()
    scanWorld()
    local root = getCharacterRoot()
    local result = {total = #snapshot.capturePoints, owned = 0, nearby = {}, closest = nil}
    for _, point in ipairs(snapshot.capturePoints) do
        local owner = tostring(readValue(point, "Owner") or "Neutral")
        if owner == LocalPlayer.Name then result.owned = result.owned + 1 end
        local position
        if point:IsA("BasePart") then
            position = point.Position
        elseif point:IsA("Model") then
            local pp = point.PrimaryPart or point:FindFirstChildWhichIsA("BasePart", true)
            position = pp and pp.Position
        else
            local part = point:FindFirstChildWhichIsA("BasePart", true)
            position = part and part.Position
        end
        if root and position then
            local distance = (root.Position - position).Magnitude
            table.insert(result.nearby, {name = point.Name, owner = owner, distance = distance,
                progress = readValue(point, "ClaimProgress")})
        end
    end
    table.sort(result.nearby, function(a, b) return a.distance < b.distance end)
    result.closest = result.nearby[1]
    return result
end

local function getTopPlayers()
    local rows = {}
    for _, player in ipairs(Players:GetPlayers()) do
        table.insert(rows, {
            name = player.DisplayName ~= "" and player.DisplayName or player.Name,
            military = numberValue(readValue(player, "Military"), 0),
            conquered = numberValue(readValue(player, "ConqueredCount"), 0),
            civilians = numberValue(readValue(player, "Civilian"), 0),
        })
    end
    table.sort(rows, function(a, b)
        if a.conquered ~= b.conquered then return a.conquered > b.conquered end
        return a.military > b.military
    end)
    return rows
end

--============================================================
-- GUI
--============================================================
local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999

local parented = pcall(function() gui.Parent = CoreGui end)
if not parented or not gui.Parent then gui.Parent = PlayerGui end

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.fromOffset(680, 520)
main.Position = UDim2.new(0.5, -340, 0.5, -260)
main.BackgroundColor3 = Color3.fromRGB(13, 18, 29)
main.BorderSizePixel = 0
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(52, 110, 160)
mainStroke.Thickness = 1.5

local function makeLabel(parent, text, size, color, font)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Text = text or ""
    label.TextColor3 = color or Color3.fromRGB(225, 235, 248)
    label.TextSize = size or 13
    label.Font = font or Enum.Font.Gotham
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Parent = parent
    return label
end

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 42)
header.BackgroundColor3 = Color3.fromRGB(20, 33, 52)
header.BorderSizePixel = 0
header.Parent = main
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)
local title = makeLabel(header, "⚔  WAR COMMAND CENTER  |  MINI WAR PRO", 15,
    Color3.fromRGB(115, 210, 255), Enum.Font.GothamBold)
title.Position = UDim2.fromOffset(14, 0)
title.Size = UDim2.new(1, -110, 1, 0)

local function makeButton(parent, text, size, position, color)
    local button = Instance.new("TextButton")
    button.Text = text
    button.Size = size
    button.Position = position
    button.BackgroundColor3 = color or Color3.fromRGB(35, 61, 86)
    button.TextColor3 = Color3.fromRGB(240, 247, 255)
    button.TextSize = 12
    button.Font = Enum.Font.GothamBold
    button.AutoButtonColor = true
    button.BorderSizePixel = 0
    button.Parent = parent
    Instance.new("UICorner", button).CornerRadius = UDim.new(0, 7)
    return button
end

local minimizeBtn = makeButton(header, "—", UDim2.fromOffset(34, 28), UDim2.new(1, -78, 0, 7), Color3.fromRGB(45, 73, 96))
local closeBtn = makeButton(header, "×", UDim2.fromOffset(30, 28), UDim2.new(1, -38, 0, 7), Color3.fromRGB(115, 48, 58))

local nav = Instance.new("Frame")
nav.Name = "Navigation"
nav.Position = UDim2.fromOffset(10, 50)
nav.Size = UDim2.new(1, -20, 0, 34)
nav.BackgroundTransparency = 1
nav.Parent = main
local navLayout = Instance.new("UIListLayout", nav)
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Padding = UDim.new(0, 6)

local content = Instance.new("ScrollingFrame")
content.Name = "Content"
content.Position = UDim2.fromOffset(10, 92)
content.Size = UDim2.new(1, -20, 1, -102)
content.BackgroundColor3 = Color3.fromRGB(18, 27, 41)
content.BorderSizePixel = 0
content.ScrollBarThickness = 5
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = main
Instance.new("UICorner", content).CornerRadius = UDim.new(0, 9)
local contentPadding = Instance.new("UIPadding", content)
contentPadding.PaddingTop = UDim.new(0, 9)
contentPadding.PaddingBottom = UDim.new(0, 10)
contentPadding.PaddingLeft = UDim.new(0, 9)
contentPadding.PaddingRight = UDim.new(0, 9)
local contentLayout = Instance.new("UIListLayout", content)
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 6)

local pageButtons = {}
local pageNames = {"OVERVIEW", "ECONOMY", "ARMY", "MAP", "SETTINGS"}
local pageLabels = {OVERVIEW = "HOME", ECONOMY = "ECON", ARMY = "ARMY", MAP = "MAP", SETTINGS = "SET"}

local function addRow(text, accent)
    local row = Instance.new("TextLabel")
    row.BackgroundColor3 = Color3.fromRGB(26, 39, 57)
    row.BorderSizePixel = 0
    row.Size = UDim2.new(1, -4, 0, 42)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Text = "  " .. text
    row.TextWrapped = true
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.TextYAlignment = Enum.TextYAlignment.Center
    row.TextColor3 = accent or Color3.fromRGB(222, 233, 246)
    row.Font = Enum.Font.Gotham
    row.TextSize = 13
    row.Parent = content
    row.Size = UDim2.new(1, -4, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.TextYAlignment = Enum.TextYAlignment.Center
    local padding = Instance.new("UIPadding", row)
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 8)
    padding.PaddingRight = UDim.new(0, 8)
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)
    return row
end

local function addAction(text, callback)
    local button = makeButton(content, text, UDim2.new(1, -4, 0, 38), UDim2.new(), Color3.fromRGB(35, 80, 111))
    button.TextSize = 13
    button.MouseButton1Click:Connect(callback)
    return button
end

local function clearContent()
    for _, child in ipairs(content:GetChildren()) do
        if child ~= contentLayout and child ~= contentPadding then
            child:Destroy()
        end
    end
end

local function getLocalStatus()
    local root = getCharacterRoot()
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local ping = "N/A"
    pcall(function() ping = string.format("%.0f ms", LocalPlayer:GetNetworkPing() * 1000) end)
    local weather = readValue(LocalPlayer, "ActiveWeather") or "Clear / Unknown"
    local pos = root and root.Position
    return {
        ping = ping,
        weather = tostring(weather),
        pos = pos and string.format("X %.0f  |  Y %.0f  |  Z %.0f", pos.X, pos.Y, pos.Z) or "Character not loaded",
        health = humanoid and string.format("%.0f / %.0f", humanoid.Health, humanoid.MaxHealth) or "N/A",
        walkSpeed = humanoid and humanoid.WalkSpeed or readValue(LocalPlayer, "WalkSpeed") or "N/A",
    }
end

local function renderPage()
    clearContent()
    scanWorld()
    local build = getBuildingStats()
    local army = getUnitStats()
    local capture = getCaptureStats()
    local status = getLocalStatus()
    local players = getTopPlayers()

    if currentPage == "OVERVIEW" then
        addRow("01  LIVE STATUS  |  " .. LocalPlayer.Name, Color3.fromRGB(120, 216, 255))
        addRow("02  Server population: " .. #Players:GetPlayers() .. " / " .. Players.MaxPlayers)
        addRow("03  Country: " .. tostring(readValue(LocalPlayer, "Country_Code") or "Unknown") ..
            "   |   Clan: " .. tostring(readValue(LocalPlayer, "ClanName") or "None"))
        addRow("04  Military: " .. formatNumber(readValue(LocalPlayer, "Military")) ..
            "   |   Civilians: " .. formatNumber(readValue(LocalPlayer, "Civilian")) ..
            "   |   Builders: " .. formatNumber(readValue(LocalPlayer, "Builder")))
        addRow("05  Conquered bases: " .. formatNumber(readValue(LocalPlayer, "ConqueredCount")) ..
            "   |   Max conquer limit: " .. formatNumber(readValue(LocalPlayer, "MaxConquerLimit")))
        addRow("06  Health: " .. status.health .. "   |   Walk speed: " .. tostring(status.walkSpeed))
        addRow("07  Weather: " .. status.weather .. "   |   Network ping: " .. status.ping)
        addRow("08  Position: " .. status.pos)
        addRow("09  Own units: " .. army.count .. "   |   Combined HP: " .. formatNumber(army.hp) .. " / " .. formatNumber(army.maxHP))
        addRow("10  Own base: " .. (snapshot.plot and snapshot.plot.Name or "Not detected"),
            snapshot.plot and Color3.fromRGB(120, 235, 170) or Color3.fromRGB(255, 190, 120))
        addRow("11  Buildings: " .. build.total .. "   |   Farms: " .. build.farm ..
            "   |   Military: " .. build.military .. "   |   Storage: " .. build.storage)
        addRow("12  Capture points: " .. capture.total .. "   |   Owned by you: " .. capture.owned)
        addRow("13  TOP PLAYERS  (by conquered bases, then military)", Color3.fromRGB(120, 216, 255))
        for i = 1, math.min(5, #players) do
            local p = players[i]
            addRow(string.format("#%d  %s  |  Bases %d  |  Military %d  |  Civilians %d", i, p.name, p.conquered, p.military, p.civilians))
        end
        if snapshot.errorText then addRow("Scan warning: " .. snapshot.errorText, Color3.fromRGB(255, 160, 140)) end

    elseif currentPage == "ECONOMY" then
        addRow("ECONOMY INTELLIGENCE  |  YOUR PLOT", Color3.fromRGB(120, 216, 255))
        addRow("14  Own plot: " .. (snapshot.plot and snapshot.plot.Name or "Not detected"))
        addRow("15  Total buildings: " .. build.total .. "   |   Other: " .. build.other .. "   |   Houses: " .. build.house)
        addRow("16  Farm buildings: " .. build.farm .. "   |   Ready to collect: " .. build.farmReady)
        addRow("17  Farm resources reported: " .. formatNumber(build.farmStored) ..
            "   |   Combined farm capacity: " .. formatNumber(build.farmCapacity))
        addRow("18  Storage buildings: " .. build.storage .. "   |   StoredItems total: " .. formatNumber(build.storageTotal))
        addRow("19  Resource breakdown (from storage attributes):", Color3.fromRGB(120, 216, 255))
        local resourceRows = {}
        for name, amount in pairs(build.storedResources) do
            table.insert(resourceRows, {name = name, amount = amount})
        end
        table.sort(resourceRows, function(a, b) return a.amount > b.amount end)
        if #resourceRows == 0 then addRow("No resource attributes found in your visible storage buildings.") end
        for i = 1, math.min(12, #resourceRows) do
            addRow("   " .. resourceRows[i].name .. ": " .. formatNumber(resourceRows[i].amount))
        end
        addRow("20  Next crop yield: " .. (build.nextCrop and shortTime(build.nextCrop - os.time()) or "No timer found"))
        addRow("21  Construction buildings: " .. build.construction ..
            "   |   Next completion: " .. (build.constructionNext and shortTime(build.constructionNext - os.time()) or "No active timer found"))
        addRow("22  This page is a monitor only; collect/build actions remain in the game's own UI.", Color3.fromRGB(255, 205, 125))

    elseif currentPage == "ARMY" then
        addRow("ARMY INTELLIGENCE  |  OWN UNITS ONLY", Color3.fromRGB(120, 216, 255))
        addRow("23  Military buildings: " .. build.military)
        addRow("24  Own NPC / military units: " .. army.count)
        addRow("25  Combined own-unit HP: " .. formatNumber(army.hp) .. " / " .. formatNumber(army.maxHP))
        addRow("26  Unit type breakdown:", Color3.fromRGB(120, 216, 255))
        local types = {}
        for name, amount in pairs(army.types) do table.insert(types, {name = name, amount = amount}) end
        table.sort(types, function(a, b) return a.amount > b.amount end)
        if #types == 0 then addRow("No owned units detected in Workspace.LocalNpcs.") end
        for i = 1, math.min(15, #types) do addRow("   " .. types[i].name .. " x" .. types[i].amount) end
        addRow("27  General slots:", Color3.fromRGB(120, 216, 255))
        local generalResidence = snapshot.plot and getBuildingsFolder(snapshot.plot)
            and getBuildingsFolder(snapshot.plot):FindFirstChild("GeneralResidence", true)
        if generalResidence then
            for slot = 1, 3 do
                addRow("   Slot " .. slot .. ": " .. tostring(readValue(generalResidence, "GeneralSlot" .. slot) or "Unknown"))
            end
            addRow("   Primary slot: " .. tostring(readValue(generalResidence, "GeneralPrimarySlot") or "Unknown"))
        else
            addRow("GeneralResidence not found in the detected plot.")
        end
        addRow("28  Military stat: " .. formatNumber(readValue(LocalPlayer, "Military")) ..
            "   |   Max military/building limits are controlled by game skills.")
        addRow("29  Defense buildings currently on cooldown: " .. #build.militaryCooldowns)
        for i = 1, math.min(8, #build.militaryCooldowns) do
            local item = build.militaryCooldowns[i]
            addRow("   " .. item.name .. "  |  ready in " .. shortTime(item.time - os.time()))
        end
        addRow("30  Your captured bases stat: " .. formatNumber(readValue(LocalPlayer, "ConqueredCount")))

    elseif currentPage == "MAP" then
        addRow("MAP INTELLIGENCE  |  CAPTURE POINTS", Color3.fromRGB(120, 216, 255))
        addRow("31  Capture points loaded: " .. capture.total)
        addRow("32  Points owned by you: " .. capture.owned)
        addRow("33  Points owned by others / neutral: " .. math.max(0, capture.total - capture.owned))
        addRow("34  Nearest capture point: " .. (capture.closest and capture.closest.name or "No point in range/data"))
        if capture.closest then
            addRow("   Distance: " .. string.format("%.0f studs", capture.closest.distance) ..
                "   |   Owner: " .. capture.closest.owner)
        end
        addRow("NEAREST POINTS", Color3.fromRGB(120, 216, 255))
        if #capture.nearby == 0 then addRow("No tagged capture points found or character not loaded.") end
        for i = 1, math.min(12, #capture.nearby) do
            local p = capture.nearby[i]
            local progress = p.progress ~= nil and (" | Progress: " .. tostring(p.progress)) or ""
            addRow(string.format("%02d  %s  |  %.0f studs  |  Owner: %s%s", i, p.name, p.distance, p.owner, progress))
        end
        addRow("This list uses CapturePoint objects replicated to your client; it is not a through-wall ESP.", Color3.fromRGB(255, 205, 125))

    elseif currentPage == "SETTINGS" then
        addRow("LOCAL OPTIONS  |  CHANGES APPLY ONLY TO YOUR CLIENT", Color3.fromRGB(120, 216, 255))
        addRow("35  Camera FOV: " .. tostring(Workspace.CurrentCamera and math.floor(Workspace.CurrentCamera.FieldOfView or 70) or "N/A"))
        addAction("Cycle camera FOV (70 → 85 → 100 → 110)", function()
            local camera = Workspace.CurrentCamera
            if not camera then return end
            local values = {70, 85, 100, 110}
            local nextValue = values[1]
            for i, value in ipairs(values) do
                if camera.FieldOfView < value then nextValue = value; break end
                if i == #values then nextValue = values[1] end
            end
            camera.FieldOfView = nextValue
            renderPage()
        end)
        addRow("36  Low graphics: " .. (lowGraphics and "ON" or "OFF"))
        addAction("Toggle low graphics (shadows / fog / lighting)", function()
            lowGraphics = not lowGraphics
            if lowGraphics then
                Lighting.GlobalShadows = false
                Lighting.FogEnd = 100000
                Lighting.EnvironmentDiffuseScale = 0
                Lighting.EnvironmentSpecularScale = 0
            else
                Lighting.GlobalShadows = originalShadows
                Lighting.FogEnd = originalFogEnd
                Lighting.EnvironmentDiffuseScale = originalEnvironmentDiffuse
                Lighting.EnvironmentSpecularScale = originalEnvironmentSpecular
            end
            renderPage()
        end)
        addRow("37  Game audio: " .. (muted and "MUTED" or "ON"))
        addAction("Toggle local sound mute", function()
            muted = not muted
            SoundService.Volume = muted and 0 or originalVolume
            renderPage()
        end)
        addRow("38  Refresh scan: scans your plot, owned units and capture points.")
        addAction("Refresh scan now", function()
            snapshot.lastScan = 0
            snapshot.plot = nil
            scanWorld()
            renderPage()
        end)
        addRow("39  Panel hotkey: RIGHT SHIFT  |  Hide / show this panel.")
        addRow("40  Minimize: use the — button in the top-right corner.")
        addRow("41  Close: use ×. Re-run the script to reopen it.")
        addRow("Safety: no remote firing, no stat spoofing, no auto-attack, no forced capture.", Color3.fromRGB(255, 205, 125))
    end
end

for index, pageName in ipairs(pageNames) do
    local button = makeButton(nav, pageLabels[pageName] or pageName, UDim2.new(0.2, -5, 1, 0), UDim2.new(),
        pageName == currentPage and Color3.fromRGB(30, 119, 164) or Color3.fromRGB(35, 53, 74))
    button.LayoutOrder = index
    button.MouseButton1Click:Connect(function()
        currentPage = pageName
        for name, tab in pairs(pageButtons) do
            tab.BackgroundColor3 = name == currentPage and Color3.fromRGB(30, 119, 164) or Color3.fromRGB(35, 53, 74)
        end
        renderPage()
    end)
    pageButtons[pageName] = button
end

local function setMinimized(value)
    minimized = value
    nav.Visible = not minimized
    content.Visible = not minimized
    local camera = Workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(700, 560)
    local width = math.max(300, math.min(680, viewport.X - 20))
    local height = math.max(330, math.min(520, viewport.Y - 30))
    main.Size = minimized and UDim2.fromOffset(math.min(width, 360), 42) or UDim2.fromOffset(width, height)
    minimizeBtn.Text = minimized and "+" or "—"
end

minimizeBtn.MouseButton1Click:Connect(function() setMinimized(not minimized) end)
closeBtn.MouseButton1Click:Connect(function()
    alive = false
    gui:Destroy()
end)

-- Drag the panel by its header.
local dragging = false
local dragStart, startPosition
header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)
header.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
            startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed or not alive then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        panelVisible = not panelVisible
        main.Visible = panelVisible
    end
end)

-- Responsive size for smaller phone screens.
local function fitToScreen()
    local camera = Workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local width = math.max(300, math.min(680, viewport.X - 20))
    local height = math.max(330, math.min(520, viewport.Y - 30))
    main.Size = minimized and UDim2.fromOffset(math.min(width, 360), 42) or UDim2.fromOffset(width, height)
    main.Position = UDim2.new(0.5, -width / 2, 0.5, -height / 2)
    nav.Size = UDim2.new(1, -20, 0, 34)
    content.Size = UDim2.new(1, -20, 1, -102)
end
fitToScreen()
if Workspace.CurrentCamera then
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitToScreen)
end

renderPage()

-- Refresh the visible page periodically without constantly rescanning the whole Workspace.
task.spawn(function()
    while alive and gui.Parent do
        task.wait(2)
        if alive and gui.Parent then
            scanWorld()
            if panelVisible and not minimized then
                renderPage()
            end
        end
    end
end)

print("[War Command Center] Loaded. RightShift toggles the panel.")
