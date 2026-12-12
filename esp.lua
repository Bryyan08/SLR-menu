local URL = 'https://raw.githubusercontent.com/StepBroFurious/Script/main/HydraHubUi.lua'
local okGet, src = pcall(game.HttpGet, game, URL)
if not okGet then warn("[xan] HttpGet failed:", src) return end
local fn, cerr = loadstring(src)
if not fn then warn("[xan] Library did not compile:", cerr) return end
local okLib, UILib = pcall(fn)
if not okLib or not UILib then warn("[xan] Library did not return a UI table:", UILib) return end
print("[xan] Library loaded")

-- ===== SERVICES =====
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- ===== SETTINGS =====
local settings = {
    aim = {
        enabled = false, smoothing = 0,
        parts = {Head = true, Torso = false, HumanoidRootPart = false},
        fovRadius = 120, showFov = true, maxDistance = 500,
        teamCheck = true, wallCheck = true,
    },
    silent = {enabled = false, wallCheck = true, hitChance = 100},
    esp = {
        enabled = false,
        fillColor = Color3.fromRGB(255, 60, 60),
        outlineColor = Color3.fromRGB(255, 255, 255),
        fillTransparency = 0.6,
        useTeamColor = false, showNames = true, showDistance = true,
        maxDistance = 5000,
    },
}

local removeESP = function() end

local function num(v, fallback)
    return tonumber(v) or fallback
end

local okMenu, menuErr = pcall(function()
-- ===== MENU (built first so the panel shows even if a feature errors) =====
local Window = UILib.new("xan", LocalPlayer.UserId, "Buyer")
local Category = Window:Category("Main", "http://www.roblox.com/asset/?id=8395621517")

local AimTab = Category:Button("Aiming", "http://www.roblox.com/asset/?id=8395747586")
local VisTab = Category:Button("Visuals", "http://www.roblox.com/asset/?id=8395747586")

-- Aim Assist
local Aim = AimTab:Section("Aim Assist", "Left")
Aim:Toggle({Title = "Enabled", Description = "", Default = false},
    function(v) settings.aim.enabled = v end)
Aim:Slider({Title = "Smoothing", Description = "", Default = 0, Min = 0, Max = 30},
    function(v) settings.aim.smoothing = num(v, 0) end)
Aim:Slider({Title = "FOV Radius", Description = "", Default = 120, Min = 20, Max = 400},
    function(v) settings.aim.fovRadius = num(v, 120) end)
Aim:Slider({Title = "Max Distance", Description = "", Default = 500, Min = 50, Max = 2000},
    function(v) settings.aim.maxDistance = num(v, 500) end)
Aim:Toggle({Title = "Show FOV Circle", Description = "", Default = true},
    function(v) settings.aim.showFov = v end)
Aim:Toggle({Title = "Team Check", Description = "", Default = true},
    function(v) settings.aim.teamCheck = v end)
Aim:Toggle({Title = "Wall Check", Description = "", Default = true},
    function(v) settings.aim.wallCheck = v end)

local Parts = AimTab:Section("Aim Parts", "Right")
Parts:Toggle({Title = "Head", Description = "", Default = true},
    function(v) settings.aim.parts.Head = v end)
Parts:Toggle({Title = "Torso", Description = "", Default = false},
    function(v) settings.aim.parts.Torso = v end)
Parts:Toggle({Title = "HumanoidRootPart", Description = "", Default = false},
    function(v) settings.aim.parts.HumanoidRootPart = v end)

local Silent = AimTab:Section("Silent Aimbot", "Right")
Silent:Toggle({Title = "Enabled", Description = "", Default = false},
    function(v) settings.silent.enabled = v end)
Silent:Toggle({Title = "Wall Check", Description = "", Default = true},
    function(v) settings.silent.wallCheck = v end)
Silent:Slider({Title = "Hit Chance", Description = "", Default = 100, Min = 0, Max = 100},
    function(v) settings.silent.hitChance = num(v, 100) end)

-- Wallhacks
local Wall = VisTab:Section("Wallhacks", "Left")
Wall:Toggle({Title = "Enabled", Description = "", Default = false}, function(v)
    settings.esp.enabled = v
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do removeESP(p) end
    end
end)
Wall:Toggle({Title = "Show Names", Description = "", Default = true},
    function(v) settings.esp.showNames = v end)
Wall:Toggle({Title = "Show Distance", Description = "", Default = true},
    function(v) settings.esp.showDistance = v end)
Wall:Toggle({Title = "Team Colors", Description = "", Default = false},
    function(v) settings.esp.useTeamColor = v end)
Wall:Slider({Title = "Max Distance", Description = "", Default = 5000, Min = 100, Max = 10000},
    function(v) settings.esp.maxDistance = num(v, 5000) end)

local Colors = VisTab:Section("Colors", "Right")
Colors:ColorPicker({Title = "Fill Color", Description = "", Default = Color3.fromRGB(255, 60, 60)},
    function(c) settings.esp.fillColor = c end)
Colors:ColorPicker({Title = "Outline Color", Description = "", Default = Color3.fromRGB(255, 255, 255)},
    function(c) settings.esp.outlineColor = c end)
Colors:Slider({Title = "Fill Transparency", Description = "", Default = 60, Min = 0, Max = 100},
    function(v) settings.esp.fillTransparency = num(v, 60) / 100 end)

end)
if not okMenu then warn('[xan] Menu error:', menuErr) else print('[xan] Menu built') end

local okFeat, featErr = pcall(function()
-- ===== HELPERS =====
local function isEnemy(player)
    if player == LocalPlayer then return false end
    if settings.aim.teamCheck and player.Team and LocalPlayer.Team then
        return player.Team ~= LocalPlayer.Team
    end
    return true
end

local function isVisible(part)
    local origin = Camera.CFrame.Position
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {LocalPlayer.Character}
    local result = Workspace:Raycast(origin, part.Position - origin, params)
    return result == nil or result.Instance:IsDescendantOf(part.Parent)
end

local function getDistance(part)
    return (Camera.CFrame.Position - part.Position).Magnitude
end

local function findPart(char, name)
    if name == "Torso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    end
    return char:FindFirstChild(name)
end

local function getBestTarget(parts, fov, maxDist, wallCheck)
    local best, bestDist = nil, math.huge
    local center = UserInputService:GetMouseLocation()
    for _, p in ipairs(Players:GetPlayers()) do
        if isEnemy(p) and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                for name, on in pairs(parts) do
                    local part = on and findPart(p.Character, name)
                    if part and getDistance(part) <= maxDist then
                        local screen, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local d2 = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                            if d2 <= fov and d2 < bestDist and (not wallCheck or isVisible(part)) then
                                best, bestDist = part, d2
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

-- ===== FOV CIRCLE + AIM ASSIST =====
local fovCircle
if Drawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.NumSides = 64
    fovCircle.Color = Color3.fromRGB(255, 255, 255)
    fovCircle.Filled = false
    fovCircle.Visible = false
end

RunService.RenderStepped:Connect(function()
    Camera = Workspace.CurrentCamera
    local a = settings.aim
    if fovCircle then
        fovCircle.Position = UserInputService:GetMouseLocation()
        fovCircle.Radius = a.fovRadius
        fovCircle.Visible = a.enabled and a.showFov
    end
    if a.enabled then
        local ok, target = pcall(getBestTarget, a.parts, a.fovRadius, a.maxDistance, a.wallCheck)
        if ok and target then
            local goal = CFrame.new(Camera.CFrame.Position, target.Position)
            local alpha = 1 - math.clamp(a.smoothing / 30, 0, 0.95)
            Camera.CFrame = Camera.CFrame:Lerp(goal, alpha)
        end
    end
end)

-- ===== SILENT AIM (only affects games that use Workspace:Raycast) =====
if hookmetamethod and getnamecallmethod and newcclosure then
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if settings.silent.enabled and self == Workspace and getnamecallmethod() == "Raycast"
           and math.random(1, 100) <= settings.silent.hitChance then
            local target = getBestTarget({Head = true}, settings.aim.fovRadius,
                settings.aim.maxDistance, settings.silent.wallCheck)
            if target then
                local args = {...}
                args[2] = target.Position - args[1]
                return old(self, table.unpack(args))
            end
        end
        return old(self, ...)
    end))
end

-- ===== ESP =====
local highlights, labels = {}, {}

removeESP = function(player)
    if highlights[player] then highlights[player]:Destroy() highlights[player] = nil end
    if labels[player] then labels[player].bb:Destroy() labels[player] = nil end
end

local function makeLabel(char)
    local bb = Instance.new("BillboardGui")
    bb.Name = "ESP_Label"
    bb.Size = UDim2.new(0, 160, 0, 36)
    bb.StudsOffset = Vector3.new(0, 3, 0)
    bb.AlwaysOnTop = true
    bb.Adornee = char:FindFirstChild("Head")
    bb.Parent = char
    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, 0, 1, 0)
    txt.BackgroundTransparency = 1
    txt.TextColor3 = Color3.fromRGB(255, 255, 255)
    txt.TextStrokeTransparency = 0.4
    txt.Font = Enum.Font.GothamSemibold
    txt.TextSize = 12
    txt.Parent = bb
    return {bb = bb, txt = txt}
end

local function applyESP(player)
    if player == LocalPlayer or not player.Character then return end
    local char = player.Character
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local e = settings.esp
    local dist = getDistance(root)
    if not (e.enabled and dist <= e.maxDistance) then
        removeESP(player)
        return
    end

    local hl = highlights[player]
    if not hl or not hl.Parent then
        hl = Instance.new("Highlight")
        hl.Name = "ESP_" .. player.Name
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = char
        hl.Parent = char
        highlights[player] = hl
    end
    hl.FillColor = (e.useTeamColor and player.Team) and player.Team.TeamColor.Color or e.fillColor
    hl.OutlineColor = e.outlineColor
    hl.FillTransparency = e.fillTransparency

    local entry = labels[player]
    if (not entry or not entry.bb.Parent) and char:FindFirstChild("Head") then
        entry = makeLabel(char)
        labels[player] = entry
    end
    if entry then
        local t = {}
        if e.showNames then table.insert(t, player.Name) end
        if e.showDistance then table.insert(t, math.floor(dist) .. "m") end
        entry.txt.Text = table.concat(t, "  ")
        entry.txt.Visible = #t > 0
    end
end

RunService.Heartbeat:Connect(function()
    for _, p in ipairs(Players:GetPlayers()) do
        local ok, err = pcall(applyESP, p)
        if not ok then warn("[ESP]", p.Name, err) end
    end
end)
Players.PlayerRemoving:Connect(removeESP)

end)
if not okFeat then warn('[xan] Feature error:', featErr) end