-- xan | SLR Menu (polished + silent-aim fix + expanded visuals)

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
                Title = "xan", Text = message:sub(1, 180), Duration = 8,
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
        enabled = false, smoothing = 0,
        parts = { Head = true, Torso = false, HumanoidRootPart = false },
        fovRadius = 120, showFov = true, maxDistance = 500,
        teamCheck = true, wallCheck = true,
    },
    silent = {
        enabled = false, wallCheck = true,
        hitChance = 100, headshotChance = 100,
    },
    autoFire = { enabled = false, range = 200, delay = 0.10 },
    chams = {
        enabled = false,
        color = Color3.fromRGB(0, 170, 255),
        outlineColor = Color3.fromRGB(0, 170, 255),
        transparency = 0.35,          -- Highlight semantics: higher = more transparent
        outlineTransparency = 0.0,
        useTeamColor = false, useHealthColor = false,
    },
    esp = {
        enabled = false,
        fillColor = Color3.fromRGB(255, 60, 60),
        outlineColor = Color3.fromRGB(255, 255, 255),
        fillTransparency = 0.60,
        outlineTransparency = 0.0,
        useTeamColor = false, useHealthColor = false,
        showNames = true, showDistance = true,
        maxDistance = 5000,
        showBox2D = true, showBox3D = false,
        showSkeleton = false, showHealth = true, showTracer = false,
        tracerThickness = 1,
    },
}

local removeESP = function() end
local removeChams = function() end

local function num(v, fallback) return tonumber(v) or fallback end

-- ===== MENU =====
local okMenu, menuErr = pcall(function()
    Window = Rayfield:CreateWindow({
        name = "xan", subtitle = "SLR Menu", sidebarLayout = true,
    })

    local AimTab  = Window:CreateTab({ name = "Aiming", icon = 93364949241311 })
    local FireTab = Window:CreateTab({ name = "Auto Fire", icon = 93364949241311 })
    local VisTab  = Window:CreateTab({ name = "Visuals", icon = 93364949241311 })

    -- AIMING
    AimTab:CreateSection({ name = "Aim Assist" })
    AimTab:CreateToggle({ name = "Aim Assist Enabled",
        callback = function(v) settings.aim.enabled = v end })
    AimTab:CreateSlider({ name = "Smoothing", range = { 0, 30 }, increment = 1, value = 0,
        callback = function(v) settings.aim.smoothing = num(v, 0) end })
    AimTab:CreateSlider({ name = "FOV Radius", range = { 20, 400 }, increment = 1, value = 120,
        callback = function(v) settings.aim.fovRadius = num(v, 120) end })
    AimTab:CreateSlider({ name = "Aim Max Distance", range = { 50, 2000 }, increment = 10, value = 500,
        callback = function(v) settings.aim.maxDistance = num(v, 500) end })
    AimTab:CreateToggle({ name = "Show FOV Circle", value = true,
        callback = function(v) settings.aim.showFov = v end })
    AimTab:CreateToggle({ name = "Team Check", value = true,
        callback = function(v) settings.aim.teamCheck = v end })
    AimTab:CreateToggle({ name = "Wall Check", value = true,
        callback = function(v) settings.aim.wallCheck = v end })

    AimTab:CreateSection({ name = "Aim Parts" })
    AimTab:CreateToggle({ name = "Head", value = true,
        callback = function(v) settings.aim.parts.Head = v end })
    AimTab:CreateToggle({ name = "Torso", value = false,
        callback = function(v) settings.aim.parts.Torso = v end })
    AimTab:CreateToggle({ name = "HumanoidRootPart", value = false,
        callback = function(v) settings.aim.parts.HumanoidRootPart = v end })

    AimTab:CreateSection({ name = "Silent Aim" })
    AimTab:CreateToggle({ name = "Silent Aim Enabled",
        callback = function(v) settings.silent.enabled = v end })
    AimTab:CreateToggle({ name = "Silent Aim Wall Check", value = true,
        callback = function(v) settings.silent.wallCheck = v end })
    AimTab:CreateSlider({ name = "Silent Aim Hit Chance",
        range = { 0, 100 }, increment = 1, value = 100, suffix = "%",
        callback = function(v) settings.silent.hitChance = num(v, 100) end })
    AimTab:CreateSlider({ name = "Headshot Chance",
        range = { 0, 100 }, increment = 1, value = 100, suffix = "%",
        callback = function(v) settings.silent.headshotChance = num(v, 100) end })

    -- AUTO FIRE
    FireTab:CreateSection({ name = "Auto Fire" })
    FireTab:CreateToggle({ name = "Auto Fire Enabled",
        callback = function(v) settings.autoFire.enabled = v end })
    FireTab:CreateSlider({ name = "Auto Fire Range",
        range = { 50, 2000 }, increment = 10, value = 200,
        callback = function(v) settings.autoFire.range = num(v, 200) end })
    FireTab:CreateSlider({ name = "Fire Delay (s)",
        range = { 1, 100 }, increment = 1, value = 10,
        suffix = "0ms",
        callback = function(v) settings.autoFire.delay = num(v, 10) / 100 end })

    -- VISUALS: ESP
    VisTab:CreateSection({ name = "ESP" })
    VisTab:CreateToggle({ name = "ESP Enabled",
        callback = function(v)
            settings.esp.enabled = v
            if not v then
                for _, p in ipairs(Players:GetPlayers()) do removeESP(p) end
            end
        end })
    VisTab:CreateToggle({ name = "2D Box", value = true,
        callback = function(v) settings.esp.showBox2D = v end })
    VisTab:CreateToggle({ name = "3D Box", value = false,
        callback = function(v) settings.esp.showBox3D = v end })
    VisTab:CreateToggle({ name = "Skeleton", value = false,
        callback = function(v) settings.esp.showSkeleton = v end })
    VisTab:CreateToggle({ name = "Health Bar", value = true,
        callback = function(v) settings.esp.showHealth = v end })
    VisTab:CreateToggle({ name = "Tracers", value = false,
        callback = function(v) settings.esp.showTracer = v end })
    VisTab:CreateSlider({ name = "Tracer Thickness",
        range = { 1, 5 }, increment = 1, value = 1,
        callback = function(v) settings.esp.tracerThickness = num(v, 1) end })
    VisTab:CreateToggle({ name = "Show Names", value = true,
        callback = function(v) settings.esp.showNames = v end })
    VisTab:CreateToggle({ name = "Show Distance", value = true,
        callback = function(v) settings.esp.showDistance = v end })
    VisTab:CreateToggle({ name = "Team Colors", value = false,
        callback = function(v) settings.esp.useTeamColor = v end })
    VisTab:CreateToggle({ name = "Health Color", value = false,
        callback = function(v) settings.esp.useHealthColor = v end })
    VisTab:CreateSlider({ name = "ESP Max Distance",
        range = { 100, 10000 }, increment = 100, value = 5000,
        callback = function(v) settings.esp.maxDistance = num(v, 5000) end })

    VisTab:CreateSection({ name = "ESP Colors" })
    VisTab:CreateColorPicker({ name = "Fill Color", color = Color3.fromRGB(255, 60, 60),
        callback = function(c) settings.esp.fillColor = c end })
    VisTab:CreateColorPicker({ name = "Outline Color", color = Color3.fromRGB(255, 255, 255),
        callback = function(c) settings.esp.outlineColor = c end })
    VisTab:CreateSlider({ name = "Fill Transparency",
        range = { 0, 100 }, increment = 1, value = 60, suffix = "%",
        callback = function(v) settings.esp.fillTransparency = num(v, 60) / 100 end })
    VisTab:CreateSlider({ name = "Outline Transparency",
        range = { 0, 100 }, increment = 1, value = 0, suffix = "%",
        callback = function(v) settings.esp.outlineTransparency = num(v, 0) / 100 end })

    -- VISUALS: CHAMS
    VisTab:CreateSection({ name = "Chams" })
    VisTab:CreateToggle({ name = "Chams Enabled",
        callback = function(v)
            settings.chams.enabled = v
            if not v then
                for _, p in ipairs(Players:GetPlayers()) do removeChams(p) end
            end
        end })
    VisTab:CreateToggle({ name = "Chams Team Color", value = false,
        callback = function(v) settings.chams.useTeamColor = v end })
    VisTab:CreateToggle({ name = "Chams Health Color", value = false,
        callback = function(v) settings.chams.useHealthColor = v end })
    VisTab:CreateColorPicker({ name = "Chams Color", color = Color3.fromRGB(0, 170, 255),
        callback = function(c) settings.chams.color = c end })
    VisTab:CreateColorPicker({ name = "Chams Outline Color", color = Color3.fromRGB(0, 170, 255),
        callback = function(c) settings.chams.outlineColor = c end })
    VisTab:CreateSlider({ name = "Chams Transparency",
        range = { 0, 100 }, increment = 1, value = 35, suffix = "%",
        callback = function(v) settings.chams.transparency = num(v, 35) / 100 end })
    VisTab:CreateSlider({ name = "Chams Outline Transparency",
        range = { 0, 100 }, increment = 1, value = 0, suffix = "%",
        callback = function(v) settings.chams.outlineTransparency = num(v, 0) / 100 end })
end)
if not okMenu then notify("Menu error: " .. tostring(menuErr)) else notify("menu built") end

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

    -- Silent aim target (with headshot chance)
    local function getSilentAimTarget()
        local best = getBestTarget(settings.aim.parts, settings.aim.fovRadius,
            settings.aim.maxDistance, settings.silent.wallCheck)
        if not best then return nil end
        local char = best.Parent
        if not char or not char:IsA("Model") then return best end

        local ap = settings.aim.parts
        if ap.Head and math.random(100) <= settings.silent.headshotChance then
            local head = char:FindFirstChild("Head")
            if head and head:IsA("BasePart") then return head end
        end
        if ap.Torso then
            local t = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
            if t then return t end
        end
        if ap.HumanoidRootPart then
            local h = char:FindFirstChild("HumanoidRootPart")
            if h then return h end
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

    -- ===== SILENT AIM =====
    if hookmetamethod and getnamecallmethod and newcclosure then
        local silentTarget = nil
        RunService.RenderStepped:Connect(function()
            if settings.silent.enabled then
                local ok, t = pcall(getSilentAimTarget)
                silentTarget = ok and t or nil
            else
                silentTarget = nil
            end
        end)

        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if self ~= Workspace or getnamecallmethod() ~= "Raycast" or not silentTarget then
                return oldNamecall(self, ...)
            end
            local args = { ... }
            local origin, direction = args[1], args[2]
            if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then
                return oldNamecall(self, ...)
            end
            if settings.silent.hitChance < 100
                and math.random(100) > settings.silent.hitChance then
                return oldNamecall(self, ...)
            end
            local cam = Workspace.CurrentCamera
            if cam and (origin - cam.CFrame.Position).Magnitude < 3 then
                return oldNamecall(self, ...)
            end
            local char = LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            if not head or (origin - head.Position).Magnitude > 25 then
                return oldNamecall(self, ...)
            end
            args[2] = silentTarget.Position - origin
            return oldNamecall(self, table.unpack(args))
        end))
    end

    -- ===== AUTO FIRE =====
    local VIM; pcall(function() VIM = game:GetService("VirtualInputManager") end)
    local function fireClick()
        if type(mouse1click) == "function" then
            pcall(mouse1click); return
        end
        if VIM then
            pcall(function()
                VIM:SendMouseButtonEvent(0, 0, 0, true,  game, 1)
                VIM:SendMouseButtonEvent(0, 0, 0, false, game, 1)
            end)
        end
    end
    local lastFire = 0
    RunService.Heartbeat:Connect(function()
        if not settings.autoFire.enabled then return end
        local now = os.clock()
        if now - lastFire < settings.autoFire.delay then return end
        local target = getBestTarget(settings.aim.parts, settings.autoFire.range,
            settings.autoFire.range, settings.silent.wallCheck)
        if target then
            fireClick()
            lastFire = now
        end
    end)

    -- ===== CHAMS (Highlight-based body glow) =====
    local chamHLs = {}
    removeChams = function(player)
        local hl = chamHLs[player]
        if hl then
            if hl.Parent then hl:Destroy() end
            chamHLs[player] = nil
        end
    end

    local function updateChams(player)
        local c = settings.chams
        if not c.enabled or player == LocalPlayer then
            removeChams(player); return
        end
        local char = player.Character
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        if not char or not hum or hum.Health <= 0 then
            removeChams(player); return
        end

        local color = c.color
        if c.useTeamColor and player.Team then
            color = player.Team.TeamColor.Color
        elseif c.useHealthColor then
            local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            color = Color3.fromRGB(255 * (1 - hp), 255 * hp, 0)
        end

        local hl = chamHLs[player]
        if not hl or not hl.Parent or hl.Adornee ~= char then
            if hl and hl.Parent then hl:Destroy() end
            hl = Instance.new("Highlight")
            hl.Name = "xanChams"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = char
            hl.Parent = char
            chamHLs[player] = hl
        end
        hl.FillColor = color
        hl.OutlineColor = c.outlineColor
        hl.FillTransparency = c.transparency
        hl.OutlineTransparency = c.outlineTransparency
    end

    -- ===== ESP (Drawing-based) =====
    local espData = {}

    local function newSquare(filled, thickness)
        local s = Drawing.new("Square")
        s.Filled = filled
        s.Thickness = thickness or 1
        s.Transparency = 1
        s.Visible = false
        return s
    end
    local function newLine(thickness)
        local l = Drawing.new("Line")
        l.Thickness = thickness or 1
        l.Transparency = 1
        l.Visible = false
        return l
    end
    local function newText(size)
        local t = Drawing.new("Text")
        t.Size = size or 14
        t.Center = true
        t.Outline = true
        t.Visible = false
        return t
    end

    local function getESPData(player)
        local d = espData[player]
        if d then return d end
        d = {
            boxFill    = newSquare(true, 1),
            boxOutline = newSquare(false, 1),
            healthBg   = newSquare(true, 1),
            healthFill = newSquare(true, 1),
            tracer     = newLine(1),
            name       = newText(14),
            dist       = newText(12),
            skeleton   = {},
            box3d      = {},
        }
        for i = 1, 20 do d.skeleton[i] = newLine(1) end
        for i = 1, 12 do d.box3d[i]    = newLine(1) end
        espData[player] = d
        return d
    end

    local function hideESPData(d)
        if not d then return end
        d.boxFill.Visible = false
        d.boxOutline.Visible = false
        d.healthBg.Visible = false
        d.healthFill.Visible = false
        d.tracer.Visible = false
        d.name.Visible = false
        d.dist.Visible = false
        for _, l in ipairs(d.skeleton) do l.Visible = false end
        for _, l in ipairs(d.box3d) do l.Visible = false end
    end

    local function clearESPData(player)
        local d = espData[player]
        if not d then return end
        pcall(function() d.boxFill:Remove() end)
        pcall(function() d.boxOutline:Remove() end)
        pcall(function() d.healthBg:Remove() end)
        pcall(function() d.healthFill:Remove() end)
        pcall(function() d.tracer:Remove() end)
        pcall(function() d.name:Remove() end)
        pcall(function() d.dist:Remove() end)
        for _, l in ipairs(d.skeleton) do pcall(function() l:Remove() end) end
        for _, l in ipairs(d.box3d)    do pcall(function() l:Remove() end) end
        espData[player] = nil
    end

    removeESP = function(player)
        clearESPData(player)
    end

    local function espColors(player, hum)
        local e = settings.esp
        if e.useTeamColor and player.Team then
            local c = player.Team.TeamColor.Color
            return c, c
        end
        if e.useHealthColor and hum then
            local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            local c = Color3.fromRGB(255 * (1 - hp), 255 * hp, 0)
            return c, c
        end
        return e.fillColor, e.outlineColor
    end

    local function skeletonPairs(char)
        if char:FindFirstChild("UpperTorso") then
            return {
                {"Head","UpperTorso"}, {"UpperTorso","LowerTorso"},
                {"UpperTorso","LeftUpperArm"},  {"LeftUpperArm","LeftLowerArm"},
                {"LeftLowerArm","LeftHand"},
                {"UpperTorso","RightUpperArm"}, {"RightUpperArm","RightLowerArm"},
                {"RightLowerArm","RightHand"},
                {"LowerTorso","LeftUpperLeg"},  {"LeftUpperLeg","LeftLowerLeg"},
                {"LeftLowerLeg","LeftFoot"},
                {"LowerTorso","RightUpperLeg"}, {"RightUpperLeg","RightLowerLeg"},
                {"RightLowerLeg","RightFoot"},
            }
        else
            return {
                {"Head","Torso"}, {"Torso","Left Arm"}, {"Torso","Right Arm"},
                {"Torso","Left Leg"}, {"Torso","Right Leg"},
            }
        end
    end

    local function applyESP(player)
        local e = settings.esp
        if not Drawing or not e.enabled or player == LocalPlayer then
            hideESPData(espData[player]); return
        end
        local char = player.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")
        local hum  = char and char:FindFirstChildOfClass("Humanoid")
        local cam  = Workspace.CurrentCamera
        if not cam or not hrp or not head or not hum or hum.Health <= 0 then
            hideESPData(espData[player]); return
        end
        local dist = (cam.CFrame.Position - hrp.Position).Magnitude
        if dist > e.maxDistance then
            hideESPData(espData[player]); return
        end

        local d = getESPData(player)
        local fillC, outlineC = espColors(player, hum)

        -- Screen-space bounding box
        local headTop = head.Position + Vector3.new(0, head.Size.Y / 2 + 0.5, 0)
        local feet    = Vector3.new(hrp.Position.X, hrp.Position.Y - 3, hrp.Position.Z)
        local topV, topOn = cam:WorldToViewportPoint(headTop)
        local botV, botOn = cam:WorldToViewportPoint(feet)
        local onScreen = topOn and botOn and topV.Z > 0 and botV.Z > 0

        if not onScreen then
            hideESPData(d); return
        end

        local boxH = math.abs(botV.Y - topV.Y)
        local boxW = boxH * 0.5
        local boxX = topV.X - boxW / 2
        local boxY = topV.Y

        -- 2D Box
        d.boxFill.Visible    = e.showBox2D
        d.boxOutline.Visible = e.showBox2D
        if e.showBox2D then
            d.boxFill.Position    = Vector2.new(boxX, boxY)
            d.boxFill.Size        = Vector2.new(boxW, boxH)
            d.boxFill.Color       = fillC
            d.boxFill.Transparency = 1 - e.fillTransparency

            d.boxOutline.Position    = Vector2.new(boxX, boxY)
            d.boxOutline.Size        = Vector2.new(boxW, boxH)
            d.boxOutline.Color       = outlineC
            d.boxOutline.Transparency = 1 - e.outlineTransparency
            d.boxOutline.Thickness   = 1
        end

        -- 3D Box
        for _, l in ipairs(d.box3d) do l.Visible = false end
        if e.showBox3D then
            local size = Vector3.new(4, 6, 4)
            local cf = hrp.CFrame
            local corners = {
                cf:PointToWorldSpace(Vector3.new(-size.X/2, -size.Y/2, -size.Z/2)),
                cf:PointToWorldSpace(Vector3.new( size.X/2, -size.Y/2, -size.Z/2)),
                cf:PointToWorldSpace(Vector3.new( size.X/2, -size.Y/2,  size.Z/2)),
                cf:PointToWorldSpace(Vector3.new(-size.X/2, -size.Y/2,  size.Z/2)),
                cf:PointToWorldSpace(Vector3.new(-size.X/2,  size.Y/2, -size.Z/2)),
                cf:PointToWorldSpace(Vector3.new( size.X/2,  size.Y/2, -size.Z/2)),
                cf:PointToWorldSpace(Vector3.new( size.X/2,  size.Y/2,  size.Z/2)),
                cf:PointToWorldSpace(Vector3.new(-size.X/2,  size.Y/2,  size.Z/2)),
            }
            local spts, allOn = {}, true
            for i, c in ipairs(corners) do
                local sp, on = cam:WorldToViewportPoint(c)
                spts[i] = Vector2.new(sp.X, sp.Y)
                if not on or sp.Z <= 0 then allOn = false end
            end
            if allOn then
                local edges = {
                    {1,2},{2,3},{3,4},{4,1},
                    {5,6},{6,7},{7,8},{8,5},
                    {1,5},{2,6},{3,7},{4,8},
                }
                for i, edge in ipairs(edges) do
                    local ln = d.box3d[i]
                    ln.From = spts[edge[1]]
                    ln.To   = spts[edge[2]]
                    ln.Color = outlineC
                    ln.Thickness = 1
                    ln.Transparency = 1 - e.outlineTransparency
                    ln.Visible = true
                end
            end
        end

        -- Tracer (from bottom-center of screen to box bottom)
        d.tracer.Visible = e.showTracer
        if e.showTracer then
            d.tracer.From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
            d.tracer.To   = Vector2.new(boxX + boxW/2, boxY + boxH)
            d.tracer.Color = outlineC
            d.tracer.Thickness = e.tracerThickness
            d.tracer.Transparency = 1 - e.outlineTransparency
        end

        -- Health bar
        d.healthBg.Visible   = e.showHealth
        d.healthFill.Visible = e.showHealth
        if e.showHealth then
            local barW = 3
            local barX = boxX - barW - 3
            local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            local fillH = boxH * hp
            d.healthBg.Position    = Vector2.new(barX, boxY)
            d.healthBg.Size        = Vector2.new(barW, boxH)
            d.healthBg.Color       = Color3.fromRGB(0, 0, 0)
            d.healthBg.Transparency = 0.4
            d.healthFill.Position    = Vector2.new(barX, boxY + boxH - fillH)
            d.healthFill.Size        = Vector2.new(barW, fillH)
            d.healthFill.Color       = Color3.fromRGB(255 * (1 - hp), 255 * hp, 0)
            d.healthFill.Transparency = 1
        end

        -- Name
        d.name.Visible = e.showNames
        if e.showNames then
            d.name.Text     = player.Name
            d.name.Position = Vector2.new(boxX + boxW/2, boxY - 18)
            d.name.Color    = outlineC
        end

        -- Distance
        d.dist.Visible = e.showDistance
        if e.showDistance then
            d.dist.Text     = string.format("[%d m]", math.floor(dist))
            d.dist.Position = Vector2.new(boxX + boxW/2, boxY + boxH + 2)
            d.dist.Color    = outlineC
        end

        -- Skeleton
        for _, l in ipairs(d.skeleton) do l.Visible = false end
        if e.showSkeleton then
            local pairs_ = skeletonPairs(char)
            for i, conn in ipairs(pairs_) do
                local ln = d.skeleton[i]
                if not ln then break end
                local pA = char:FindFirstChild(conn[1])
                local pB = char:FindFirstChild(conn[2])
                if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
                    local aV, aOn = cam:WorldToViewportPoint(pA.Position)
                    local bV, bOn = cam:WorldToViewportPoint(pB.Position)
                    if aOn and bOn then
                        ln.From = Vector2.new(aV.X, aV.Y)
                        ln.To   = Vector2.new(bV.X, bV.Y)
                        ln.Color = outlineC
                        ln.Thickness = 1
                        ln.Transparency = 1 - e.outlineTransparency
                        ln.Visible = true
                    end
                end
            end
        end
    end

    RunService.Heartbeat:Connect(function()
        for _, p in ipairs(Players:GetPlayers()) do
            pcall(updateChams, p)
            pcall(applyESP, p)
        end
    end)

    Players.PlayerRemoving:Connect(function(player)
        removeESP(player)
        removeChams(player)
    end)
end)

if not okFeat then
    notify("Feature error: " .. tostring(featErr))
end
