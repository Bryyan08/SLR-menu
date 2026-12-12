-- xan | SLR Menu (polished)

local StarterGui        = game:GetService("StarterGui")
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local Workspace         = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

local Rayfield, Window

-- ===== NOTIFY =====
local function notify(msg)
    local message = tostring(msg)
    print("[xan] " .. message)
    if Window then
        pcall(function()
            Window:Notify({ title = "xan", content = message:sub(1, 180) })
        end)
    else
        pcall(function()
            StarterGui:SetCore("SendNotification", {
                Title = "xan",
                Text = message:sub(1, 180),
                Duration = 8,
            })
        end)
    end
end

notify("script started")

-- ===== LOAD RAYFIELD =====
do
    local ok, result = pcall(function()
        return loadstring(game:HttpGet("https://sirius.menu/gen2"))()
    end)
    if not ok or not result then
        notify("Rayfield load error: " .. tostring(result))
        return
    end
    Rayfield = result
end
notify("Rayfield loaded")

-- ===== SETTINGS =====
local settings = {
    aim = {
        enabled = false,
        smoothing = 0,
        parts = { Head = true, Torso = false, HumanoidRootPart = false },
        fovRadius = 120,
        showFov = true,
        maxDistance = 500,
        teamCheck = true,
        wallCheck = true,
    },
    silent = {
        enabled = false,
        wallCheck = true,
        hitChance = 100,
    },
    esp = {
        enabled = false,
        fillColor = Color3.fromRGB(255, 60, 60),
        outlineColor = Color3.fromRGB(255, 255, 255),
        fillTransparency = 0.6,
        useTeamColor = false,
        showNames = true,
        showDistance = true,
        maxDistance = 5000,
    },
}

local removeESP = function() end

local function num(v, fallback)
    return tonumber(v) or fallback
end

-- ===== MENU =====
local okMenu, menuErr = pcall(function()
    Window = Rayfield:CreateWindow({
        name = "xan",
        subtitle = "SLR Menu",
        sidebarLayout = true,
    })

    local AimTab = Window:CreateTab({ name = "Aiming", icon = 93364949241311 })
    local VisTab = Window:CreateTab({ name = "Visuals", icon = 93364949241311 })

    -- Aim Assist
    AimTab:CreateSection({ name = "Aim Assist" })
    AimTab:CreateToggle({
        name = "Aim Assist Enabled",
        callback = function(v) settings.aim.enabled = v end,
    })
    AimTab:CreateSlider({
        name = "Smoothing", range = { 0, 30 }, increment = 1, value = 0,
        callback = function(v) settings.aim.smoothing = num(v, 0) end,
    })
    AimTab:CreateSlider({
        name = "FOV Radius", range = { 20, 400 }, increment = 1, value = 120,
        callback = function(v) settings.aim.fovRadius = num(v, 120) end,
    })
    AimTab:CreateSlider({
        name = "Aim Max Distance", range = { 50, 2000 }, increment = 10, value = 500,
        callback = function(v) settings.aim.maxDistance = num(v, 500) end,
    })
    AimTab:CreateToggle({
        name = "Show FOV Circle", value = true,
        callback = function(v) settings.aim.showFov = v end,
    })
    AimTab:CreateToggle({
        name = "Team Check", value = true,
        callback = function(v) settings.aim.teamCheck = v end,
    })
    AimTab:CreateToggle({
        name = "Wall Check", value = true,
        callback = function(v) settings.aim.wallCheck = v end,
    })

    -- Aim Parts
    AimTab:CreateSection({ name = "Aim Parts" })
    AimTab:CreateToggle({
        name = "Head", value = true,
        callback = function(v) settings.aim.parts.Head = v end,
    })
    AimTab:CreateToggle({
        name = "Torso", value = false,
        callback = function(v) settings.aim.parts.Torso = v end,
    })
    AimTab:CreateToggle({
        name = "HumanoidRootPart", value = false,
        callback = function(v) settings.aim.parts.HumanoidRootPart = v end,
    })

    -- Silent Aim
  -- ===== SILENT AIM (fixed) =====
if hookmetamethod and getnamecallmethod and newcclosure then

    -- Cache the target once per frame. Previously this ran on every Raycast,
    -- which caused frame drops (camera stutter) and likely tripped timing AC.
    local silentTarget = nil
    RunService.RenderStepped:Connect(function()
        if settings.silent.enabled then
            local ok, t = pcall(getBestTarget, { Head = true },
                settings.aim.fovRadius, settings.aim.maxDistance,
                settings.silent.wallCheck)
            silentTarget = ok and t or nil
        else
            silentTarget = nil
        end
    end)

    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        -- Fast pass-through for anything that isn't Workspace:Raycast,
        -- or while we have no valid target.
        if self ~= Workspace or getnamecallmethod() ~= "Raycast" or not silentTarget then
            return oldNamecall(self, ...)
        end

        local args = { ... }
        local origin, direction = args[1], args[2]
        if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
            return oldNamecall(self, ...)
        end

        -- Hit-chance gate (0% => never redirect, 100% => always)
        if settings.silent.hitChance < 100
            and math.random(100) > settings.silent.hitChance then
            return oldNamecall(self, ...)
        end

        -- FIX #1 — skip camera controller raycasts.
        -- These originate from the camera position; redirecting them froze
        -- the camera because the controller thought the enemy direction was
        -- an obstruction.
        local cam = Workspace.CurrentCamera
        if cam and (origin - cam.CFrame.Position).Magnitude < 3 then
            return oldNamecall(self, ...)
        end

        -- FIX #2 — only touch raycasts that plausibly come from the player's
        -- weapon (near the character). Everything else (world checks, AC
        -- probes, hitbox verification, etc.) passes through untouched.
        local char = LocalPlayer.Character
        local head = char and char:FindFirstChild("Head")
        if not head or (origin - head.Position).Magnitude > 25 then
            return oldNamecall(self, ...)
        end

        -- Redirect the shot to the cached target head position
        args[2] = silentTarget.Position - origin
        return oldNamecall(self, table.unpack(args))
    end))
end

    -- ESP
    VisTab:CreateSection({ name = "ESP" })
    VisTab:CreateToggle({
        name = "ESP Enabled",
        callback = function(v)
            settings.esp.enabled = v
            if not v then
                for _, p in ipairs(Players:GetPlayers()) do
                    removeESP(p)
                end
            end
        end,
    })
    VisTab:CreateToggle({
        name = "Show Names", value = true,
        callback = function(v) settings.esp.showNames = v end,
    })
    VisTab:CreateToggle({
        name = "Show Distance", value = true,
        callback = function(v) settings.esp.showDistance = v end,
    })
    VisTab:CreateToggle({
        name = "Team Colors", value = false,
        callback = function(v) settings.esp.useTeamColor = v end,
    })
    VisTab:CreateSlider({
        name = "ESP Max Distance", range = { 100, 10000 }, increment = 100, value = 5000,
        callback = function(v) settings.esp.maxDistance = num(v, 5000) end,
    })

    VisTab:CreateSection({ name = "ESP Colors" })
    VisTab:CreateColorPicker({
        name = "Fill Color", color = Color3.fromRGB(255, 60, 60),
        callback = function(c) settings.esp.fillColor = c end,
    })
    VisTab:CreateColorPicker({
        name = "Outline Color", color = Color3.fromRGB(255, 255, 255),
        callback = function(c) settings.esp.outlineColor = c end,
    })
    VisTab:CreateSlider({
        name = "Fill Transparency", range = { 0, 100 }, increment = 1, value = 60, suffix = "%",
        callback = function(v) settings.esp.fillTransparency = num(v, 60) / 100 end,
    })
end)
if not okMenu then
    notify("Menu error: " .. tostring(menuErr))
else
    notify("menu built")
end

-- ===== FEATURES =====
local okFeat, featErr = pcall(function()
    -- Helpers
    local function isEnemy(player)
        if player == LocalPlayer then return false end
        if settings.aim.teamCheck and player.Team and LocalPlayer.Team then
            return player.Team ~= LocalPlayer.Team
        end
        return true
    end

    local function isVisible(part)
        local cam = Workspace.CurrentCamera
        local char = LocalPlayer.Character
        if not cam or not part or not part.Parent then return false end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances = char and { char } or {}
        local ok, result = pcall(function()
            return Workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, params)
        end)
        if not ok then return false end
        return result == nil or result.Instance:IsDescendantOf(part.Parent)
    end

    local function getDistance(part)
        local cam = Workspace.CurrentCamera
        if not cam or not part then return math.huge end
        return (cam.CFrame.Position - part.Position).Magnitude
    end

    local function findPart(char, name)
        if name == "Torso" then
            return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        end
        return char:FindFirstChild(name)
    end

    local function aimCenter()
        if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
            local cam = Workspace.CurrentCamera
            return cam and (cam.ViewportSize / 2) or Vector2.zero
        end
        return UserInputService:GetMouseLocation()
    end

    local function getBestTarget(parts, fov, maxDist, wallCheck)
        local cam = Workspace.CurrentCamera
        if not cam then return nil end
        local best, bestDist = nil, math.huge
        local center = aimCenter()

        for _, p in ipairs(Players:GetPlayers()) do
            local char = p.Character
            if isEnemy(p) and char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    for name, on in pairs(parts) do
                        if on then
                            local part = findPart(char, name)
                            if part and part:IsA("BasePart") and getDistance(part) <= maxDist then
                                local screen, onScreen = cam:WorldToViewportPoint(part.Position)
                                if onScreen then
                                    local d2 = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                                    if d2 <= fov and d2 < bestDist
                                        and (not wallCheck or isVisible(part)) then
                                        best, bestDist = part, d2
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    -- FOV Circle
    local fovCircle
    if Drawing then
        fovCircle = Drawing.new("Circle")
        fovCircle.Thickness = 1
        fovCircle.NumSides = 64
        fovCircle.Color = Color3.fromRGB(255, 255, 255)
        fovCircle.Filled = false
        fovCircle.Visible = false
    end

    -- Aim Assist Loop
    RunService.RenderStepped:Connect(function()
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local a = settings.aim
        if fovCircle then
            fovCircle.Position = aimCenter()
            fovCircle.Radius = a.fovRadius
            fovCircle.Visible = a.enabled and a.showFov
        end
        if a.enabled then
            pcall(function()
                local target = getBestTarget(a.parts, a.fovRadius, a.maxDistance, a.wallCheck)
                if not target then return end
                local goal = CFrame.new(cam.CFrame.Position, target.Position)
                local alpha = 1 - math.clamp(a.smoothing / 30, 0, 0.95)
                cam.CFrame = cam.CFrame:Lerp(goal, alpha)
            end)
        end
    end)

    -- Silent Aim (Workspace:Raycast hook)
    if hookmetamethod and getnamecallmethod and newcclosure then
        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            if settings.silent.enabled
                and method == "Raycast"
                and self == Workspace
                and math.random(100) <= settings.silent.hitChance
            then
                local args = { ... }
                local origin, direction = args[1], args[2]
                if typeof(origin) == "Vector3" and typeof(direction) == "Vector3" then
                    local target = getBestTarget({ Head = true }, settings.aim.fovRadius,
                        settings.aim.maxDistance, settings.silent.wallCheck)
                    if target then
                        args[2] = target.Position - origin
                        return oldNamecall(self, table.unpack(args))
                    end
                end
            end
            return oldNamecall(self, ...)
        end))
    end

    -- ESP
    local highlights, labels = {}, {}

    removeESP = function(player)
        local hl = highlights[player]
        if hl then
            if hl.Parent then hl:Destroy() end
            highlights[player] = nil
        end
        local entry = labels[player]
        if entry then
            if entry.bb.Parent then entry.bb:Destroy() end
            labels[player] = nil
        end
    end

    local function makeLabel(char)
        local head = char:FindFirstChild("Head")
        if not head then return nil end
        local bb = Instance.new("BillboardGui")
        bb.Name = "ESP_Label"
        bb.Size = UDim2.new(0, 160, 0, 36)
        bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true
        bb.Adornee = head
        bb.Parent = char

        local txt = Instance.new("TextLabel")
        txt.Size = UDim2.new(1, 0, 1, 0)
        txt.BackgroundTransparency = 1
        txt.TextColor3 = Color3.fromRGB(255, 255, 255)
        txt.TextStrokeTransparency = 0.4
        txt.Font = Enum.Font.GothamSemibold
        txt.TextSize = 12
        txt.Parent = bb

        return { bb = bb, txt = txt }
    end

    local function applyESP(player)
        if player == LocalPlayer then return end
        local char = player.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end

        local e = settings.esp
        local dist = getDistance(root)
        if not (e.enabled and dist <= e.maxDistance) then
            removeESP(player)
            return
        end

        -- Highlight (re-create if character changed / destroyed)
        local hl = highlights[player]
        if not hl or not hl.Parent or hl.Adornee ~= char then
            if hl and hl.Parent then hl:Destroy() end
            hl = Instance.new("Highlight")
            hl.Name = "ESP_" .. player.Name
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = char
            hl.Parent = char
            highlights[player] = hl
        end

        local fill = e.fillColor
        if e.useTeamColor and player.Team and player.Team.TeamColor then
            fill = player.Team.TeamColor.Color
        end
        hl.FillColor = fill
        hl.OutlineColor = e.outlineColor
        hl.FillTransparency = e.fillTransparency

        -- Label
        local entry = labels[player]
        if (not entry or not entry.bb.Parent) and char:FindFirstChild("Head") then
            if entry and entry.bb.Parent then entry.bb:Destroy() end
            entry = makeLabel(char)
            labels[player] = entry
        end

        if entry then
            local parts = {}
            if e.showNames then table.insert(parts, player.Name) end
            if e.showDistance then table.insert(parts, math.floor(dist) .. "m") end
            entry.txt.Text = table.concat(parts, "  ")
            entry.txt.Visible = #parts > 0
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

if not okFeat then
    notify("Feature error: " .. tostring(featErr))
end
