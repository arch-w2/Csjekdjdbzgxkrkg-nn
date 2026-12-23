--[[
    WINDUI + VERTICAL HEALTH BAR ESP
    Based on the supplied HealthESP script.
    All ESP options start disabled.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

--// WindUI
local WindUI = loadstring(game:HttpGet(
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"
))()

local Window = WindUI:CreateWindow({
    Title = "PLAYER ESP",
    Icon = "heart-pulse",
    Theme = "Dark",
    Size = UDim2.fromOffset(540, 410),
    MinSize = Vector2.new(480, 340),
    ToggleKey = Enum.KeyCode.RightShift,
    Resizable = true,
    HideSearchBar = true,
})

local ESPTab = Window:Tab({
    Title = "ESP",
    Icon = "eye",
})

local SettingsTab = Window:Tab({
    Title = "Settings",
    Icon = "sliders-horizontal",
})

--// Configuration
local CONFIG = {
    Enabled = false,
    HealthBar = false,
    ShowName = false,
    ShowDistance = false,
    TeamCheck = false,
    MaxDistance = 500,
    BarWidth = 4,
    BarOffset = 8,
}

local COLOR_GREEN  = Color3.fromRGB(0, 255, 0)
local COLOR_YELLOW = Color3.fromRGB(255, 255, 0)
local COLOR_ORANGE = Color3.fromRGB(255, 125, 0)
local COLOR_RED    = Color3.fromRGB(255, 0, 0)
local COLOR_BG     = Color3.fromRGB(0, 0, 0)
local COLOR_TEXT   = Color3.fromRGB(255, 255, 255)

--// ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "WindUI_HealthESP"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = PlayerGui

local espCache = {}

local function lerpColor(c1, c2, t)
    return Color3.new(
        c1.R + (c2.R - c1.R) * t,
        c1.G + (c2.G - c1.G) * t,
        c1.B + (c2.B - c1.B) * t
    )
end

-- Green -> Yellow -> Orange -> Red as health decreases.
local function getHealthColor(hp)
    hp = math.clamp(hp, 0, 1)

    if hp >= 0.66 then
        return lerpColor(COLOR_YELLOW, COLOR_GREEN, (hp - 0.66) / 0.34)
    elseif hp >= 0.33 then
        return lerpColor(COLOR_ORANGE, COLOR_YELLOW, (hp - 0.33) / 0.33)
    else
        return lerpColor(COLOR_RED, COLOR_ORANGE, hp / 0.33)
    end
end

local function createESP(player)
    if player == LocalPlayer or espCache[player] then
        return
    end

    local container = Instance.new("Frame")
    container.Name = "ESP_" .. player.Name
    container.BackgroundTransparency = 1
    container.BorderSizePixel = 0
    container.Size = UDim2.fromOffset(0, 0)
    container.Visible = false
    container.Parent = screenGui

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Name = "NameLabel"
    nameLabel.BackgroundTransparency = 1
    nameLabel.Size = UDim2.fromOffset(140, 16)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 13
    nameLabel.TextColor3 = COLOR_TEXT
    nameLabel.TextStrokeTransparency = 0
    nameLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    nameLabel.Text = player.Name
    nameLabel.Parent = container

    local distLabel = Instance.new("TextLabel")
    distLabel.Name = "DistLabel"
    distLabel.BackgroundTransparency = 1
    distLabel.Size = UDim2.fromOffset(140, 14)
    distLabel.Font = Enum.Font.Gotham
    distLabel.TextSize = 11
    distLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
    distLabel.TextStrokeTransparency = 0
    distLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    distLabel.Text = "[0m]"
    distLabel.Parent = container

    local barBg = Instance.new("Frame")
    barBg.Name = "BarBg"
    barBg.BackgroundColor3 = COLOR_BG
    barBg.BorderSizePixel = 0
    barBg.Visible = false
    barBg.Parent = container

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.new(0, 0, 0)
    stroke.Thickness = 1
    stroke.Parent = barBg

    local barFill = Instance.new("Frame")
    barFill.Name = "BarFill"
    barFill.BackgroundColor3 = COLOR_GREEN
    barFill.BorderSizePixel = 0
    barFill.Size = UDim2.new(1, 0, 1, 0)
    barFill.AnchorPoint = Vector2.new(0, 1)
    barFill.Position = UDim2.new(0, 0, 1, 0)
    barFill.Parent = barBg

    espCache[player] = {
        container = container,
        nameLabel = nameLabel,
        distLabel = distLabel,
        barBg = barBg,
        barFill = barFill,
    }
end

local function removeESP(player)
    local data = espCache[player]
    if data and data.container then
        data.container:Destroy()
    end
    espCache[player] = nil
end

local function isTeammate(player)
    if not CONFIG.TeamCheck then
        return false
    end
    if not player.Team or not LocalPlayer.Team then
        return false
    end
    return player.Team == LocalPlayer.Team
end

local function updateESP()
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    for player, data in pairs(espCache) do
        if not CONFIG.Enabled then
            data.container.Visible = false
            continue
        end

        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")

        if not root or not humanoid or humanoid.Health <= 0 or isTeammate(player) then
            data.container.Visible = false
            continue
        end

        local distance = (camera.CFrame.Position - root.Position).Magnitude
        if distance > CONFIG.MaxDistance then
            data.container.Visible = false
            continue
        end

        local screenPos, onScreen = camera:WorldToViewportPoint(root.Position)
        if not onScreen or screenPos.Z <= 0 then
            data.container.Visible = false
            continue
        end

        local head = character:FindFirstChild("Head")
        local charHeight = 40

        if head then
            local topPos = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1.5, 0))
            local bottomPos = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.5, 0))
            charHeight = math.clamp(math.abs(bottomPos.Y - topPos.Y), 20, 400)
        end

        data.container.Visible = true
        data.container.Position = UDim2.fromOffset(screenPos.X, screenPos.Y)

        -- Vertical health bar to the LEFT of the player.
        data.barBg.Visible = CONFIG.HealthBar
        if CONFIG.HealthBar then
            data.barBg.Size = UDim2.fromOffset(CONFIG.BarWidth, charHeight)
            data.barBg.Position = UDim2.new(0, -CONFIG.BarWidth - CONFIG.BarOffset, 0.5, -charHeight / 2)

            local hpPercent = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
            data.barFill.Size = UDim2.new(1, 0, hpPercent, 0)
            data.barFill.BackgroundColor3 = getHealthColor(hpPercent)
        end

        data.nameLabel.Visible = CONFIG.ShowName
        if CONFIG.ShowName then
            data.nameLabel.Text = player.Name
            data.nameLabel.Position = UDim2.new(0.5, -70, 0, -charHeight / 2 - 30)
        end

        data.distLabel.Visible = CONFIG.ShowDistance
        if CONFIG.ShowDistance then
            data.distLabel.Text = string.format("[%dm]", math.floor(distance))
            data.distLabel.Position = UDim2.new(0.5, -70, 0, -charHeight / 2 - 15)
        end
    end
end

--// Initial player cache
for _, player in ipairs(Players:GetPlayers()) do
    createESP(player)
end

Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)

local renderConnection = RunService.RenderStepped:Connect(updateESP)

--// WindUI controls
ESPTab:Section({ Title = "Main ESP" })

ESPTab:Toggle({
    Title = "Enable ESP",
    Desc = "Master switch for player ESP.",
    Value = false,
    Callback = function(state)
        CONFIG.Enabled = state
    end,
})

ESPTab:Toggle({
    Title = "Vertical Health Bar",
    Desc = "Bar beside the player's left side.",
    Value = false,
    Callback = function(state)
        CONFIG.HealthBar = state
    end,
})

ESPTab:Toggle({
    Title = "Player Name",
    Desc = "Show the player's name.",
    Value = false,
    Callback = function(state)
        CONFIG.ShowName = state
    end,
})

ESPTab:Toggle({
    Title = "Distance",
    Desc = "Show distance in meters.",
    Value = false,
    Callback = function(state)
        CONFIG.ShowDistance = state
    end,
})

ESPTab:Toggle({
    Title = "Team Check",
    Desc = "Hide teammates when team information is available.",
    Value = false,
    Callback = function(state)
        CONFIG.TeamCheck = state
    end,
})

SettingsTab:Section({ Title = "ESP Settings" })

SettingsTab:Slider({
    Title = "Maximum Distance",
    Desc = "Maximum range for ESP.",
    Step = 25,
    Value = {
        Min = 50,
        Max = 1000,
        Default = 500,
    },
    Callback = function(value)
        CONFIG.MaxDistance = value
    end,
})

SettingsTab:Slider({
    Title = "Health Bar Width",
    Desc = "Thickness of the vertical health bar.",
    Step = 1,
    Value = {
        Min = 2,
        Max = 8,
        Default = 4,
    },
    Callback = function(value)
        CONFIG.BarWidth = value
    end,
})

SettingsTab:Slider({
    Title = "Health Bar Offset",
    Desc = "Space between player and health bar.",
    Step = 1,
    Value = {
        Min = 3,
        Max = 16,
        Default = 8,
    },
    Callback = function(value)
        CONFIG.BarOffset = value
    end,
})

SettingsTab:Section({ Title = "Health Color Guide" })
SettingsTab:Paragraph({
    Title = "Health indicator",
    Desc = "GREEN = high health  |  YELLOW = medium-high  |  ORANGE = medium-low  |  RED = critical",
})

--// Cleanup if the UI is destroyed externally.
script.Destroying:Connect(function()
    if renderConnection then
        renderConnection:Disconnect()
    end
    if screenGui then
        screenGui:Destroy()
    end
end)

WindUI:Notify({
    Title = "Player ESP",
    Content = "WindUI and vertical health bar loaded.",
    Icon = "check-circle",
    Duration = 4,
})
