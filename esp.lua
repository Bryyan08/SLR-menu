local StarterGui = game:GetService("StarterGui")
local Rayfield
local Window

local function notify(msg)
    local message = tostring(msg)
    print("[xan] " .. message)
    if Window then
        pcall(function()
            Window:Notify({title = "xan", content = message:sub(1, 180)})
        end)
    else
        pcall(function()
            StarterGui:SetCore("SendNotification", {
                Title = "xan",
                Text = message:sub(1, 180),
                Duration = 8
            })
        end)
    end
end

notify("script started")

local okRayfield, rayfieldResult = pcall(function()
    return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
end)
if not okRayfield or not rayfieldResult then
    notify("Rayfield load error: " .. tostring(rayfieldResult))
    return
end
Rayfield = rayfieldResult
notify("Rayfield loaded")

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
-- ===== RAYFIELD GEN2 MENU =====
Window = Rayfield:CreateWindow({
    name = "xan",
    subtitle = "SLR Menu",
    sidebarLayout = true,
})

local AimTab = Window:CreateTab({name = "Aiming", icon = 93364949241311})
local VisTab = Window:CreateTab({name = "Visuals", icon = 93364949241311})

AimTab:CreateSection({name = "Aim Assist"})
AimTab:CreateToggle({name = "Aim Assist Enabled", callback = function(v)
    settings.aim.enabled = v
end})
AimTab:CreateSlider({name = "Smoothing", range = {0, 30}, increment = 1, value = 0, callback = function(v)
    settings.aim.smoothing = num(v, 0)
end})
AimTab:CreateSlider({name = "FOV Radius", range = {20, 400}, increment = 1, value = 120, callback = function(v)
    settings.aim.fovRadius = num(v, 120)
end})
AimTab:CreateSlider({name = "Aim Max Distance", range = {50, 2000}, increment = 10, value = 500, callback = function(v)
    settings.aim.maxDistance = num(v, 500)
end})
AimTab:CreateToggle({name = "Show FOV Circle", value = true, callback = function(v)
    settings.aim.showFov = v
end})
AimTab:CreateToggle({name = "Team Check", value = true, callback = function(v)
    settings.aim.teamCheck = v
end})
AimTab:CreateToggle({name = "Wall Check", value = true, callback = function(v)
    settings.aim.wallCheck = v
end})

AimTab:CreateSection({name = "Aim Parts"})
AimTab:CreateToggle({name = "Head", value = true, callback = function(v)
    settings.aim.parts.Head = v
end})
AimTab:CreateToggle({name = "Torso", value = false, callback = function(v)
    settings.aim.parts.Torso = v
end})
AimTab:CreateToggle({name = "HumanoidRootPart", value = false, callback = function(v)
    settings.aim.parts.HumanoidRootPart = v
end})

AimTab:CreateSection({name = "Silent Aim"})
AimTab:CreateToggle({name = "Silent Aim Enabled", callback = function(v)
    settings.silent.enabled = v
end})
AimTab:CreateToggle({name = "Silent Aim Wall Check", value = true, callback = function(v)
    settings.silent.wallCheck = v
end})
AimTab:CreateSlider({name = "Silent Aim Hit Chance", range = {0, 100}, increment = 1, value = 100, suffix = "%", callback = function(v)
    settings.silent.hitChance = num(v, 100)
end})

VisTab:CreateSection({name = "ESP"})
VisTab:CreateToggle({name = "ESP Enabled", callback = function(v)
    settings.esp.enabled = v
    if not v then
        for _, p in ipairs(Players:GetPlayers()) do removeESP(p) end
    end
end})
VisTab:CreateToggle({name = "Show Names", value = true, callback = function(v)
    settings.esp.showNames = v
end})
VisTab:CreateToggle({name = "Show Distance", value = true, callback = function(v)
    settings.esp.showDistance = v
end})
VisTab:CreateToggle({name = "Team Colors", value = false, callback = function(v)
    settings.esp.useTeamColor = v
end})
VisTab:CreateSlider({name = "ESP Max Distance", range = {100, 10000}, increment = 100, value = 5000, callback = function(v)
    settings.esp.maxDistance = num(v, 5000)
end})

VisTab:CreateSection({name = "ESP Colors"})
VisTab:CreateColorPicker({name = "Fill Color", color = Color3.fromRGB(255, 60, 60), callback = function(color)
    settings.esp.fillColor = color
end})
VisTab:CreateColorPicker({name = "Outline Color", color = Color3.fromRGB(255, 255, 255), callback = function(color)
    settings.esp.outlineColor = color
end})
VisTab:CreateSlider({name = "Fill Transparency", range = {0, 100}, increment = 1, value = 60, suffix = "%", callback = function(v)
    settings.esp.fillTransparency = num(v, 60) / 100
end})

end)
if not okMenu then notify("Menu error: " .. tostring(menuErr)) else notify("menu built") end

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

local function aimCenter()
    if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
        return Camera.ViewportSize / 2
    end
    return UserInputService:GetMouseLocation()
end

local function getBestTarget(parts, fov, maxDist, wallCheck)
    local best, bestDist = nil, math.huge
    local center = aimCenter()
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
        fovCircle.Position = aimCenter()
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
if not okFeat then notify("Feature error: " .. tostring(featErr)) end
