
--==================================================
-- BFDI SAKURA UTILITY HUB
-- Version 1.0
-- Authorized client-side utility foundation
--==================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

-- SETTINGS
local SCAN_INTERVAL = 1
local NOTIFY_DISTANCE = 100

local CurrentMode = "BFDIA"
local Enabled = {
    Tokens = true,
    Votes = true,
    AutoWin = true,
    Friends = true
}

local TokenTypes = {
    BFDIA = {
        "WIN TOKEN",
        "CURSE TOKEN",
        "REJOIN TOKEN"
    },

    TPOT = {
        "REVENGE TOKEN",
        "WIN TOKEN",
        "CURSE TOKEN",
        "EXPOSE TOKEN",
        "SWAP TOKEN"
    }
}

local TokenAliases = {
    ["WINTOKEN"] = "WIN TOKEN",
    ["CURSETOKEN"] = "CURSE TOKEN",
    ["REJOINTOKEN"] = "REJOIN TOKEN",
    ["REVENGETOKEN"] = "REVENGE TOKEN",
    ["EXPOSETOKEN"] = "EXPOSE TOKEN",
    ["SWAPTOKEN"] = "SWAP TOKEN"
}

-- GUI
local GUI = Instance.new("ScreenGui")
GUI.Name = "SakuraUtilityHub"
GUI.ResetOnSpawn = false
GUI.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(330, 440)
Main.Position = UDim2.new(0.5, -165, 0.5, -220)
Main.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
Main.BorderSizePixel = 0
Main.Parent = GUI

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 48)
Title.BackgroundColor3 = Color3.fromRGB(105, 65, 165)
Title.Text = "SAKURA UTILITY HUB"
Title.TextColor3 = Color3.new(1,1,1)
Title.TextSize = 18
Title.Font = Enum.Font.GothamBold
Title.Parent = Main

local function Notify(message)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "SAKURA HUB",
            Text = message,
            Duration = 4
        })
    end)
end

local function CreateButton(text, y, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -30, 0, 38)
    button.Position = UDim2.fromOffset(15, y)
    button.BackgroundColor3 = Color3.fromRGB(65, 55, 90)
    button.TextColor3 = Color3.new(1,1,1)
    button.Text = text
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 13
    button.Parent = Main

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 7)
    corner.Parent = button

    button.MouseButton1Click:Connect(callback)

    return button
end

local Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -30, 0, 55)
Status.Position = UDim2.fromOffset(15, 330)
Status.BackgroundColor3 = Color3.fromRGB(43, 43, 57)
Status.TextColor3 = Color3.new(1,1,1)
Status.TextWrapped = true
Status.TextSize = 12
Status.Font = Enum.Font.Gotham
Status.Text = "Sakura Hub Ready"
Status.Parent = Main

-- MODE SELECTOR
CreateButton("MODE: BFDIA / TPOT", 60, function()
    CurrentMode = CurrentMode == "BFDIA" and "TPOT" or "BFDIA"
    Notify("Mode changed to " .. CurrentMode)
end)

-- TOKEN RADAR
CreateButton("TOKEN NOTIFIER: ON / OFF", 105, function()
    Enabled.Tokens = not Enabled.Tokens
    Notify("Token Radar: " .. tostring(Enabled.Tokens))
end)

-- VOTE NOTIFIER
CreateButton("VOTES NOTIFIER: ON / OFF", 150, function()
    Enabled.Votes = not Enabled.Votes
    Notify("Vote Notifier: " .. tostring(Enabled.Votes))
end)

-- AUTO WIN / OBJECTIVE TRACKER
CreateButton("CHALLENGE TRACKER: ON / OFF", 195, function()
    Enabled.AutoWin = not Enabled.AutoWin
    Notify("Challenge Tracker: " .. tostring(Enabled.AutoWin))
end)

-- FRIEND CHECKER
CreateButton("FRIEND CHECKER: ON / OFF", 240, function()
    Enabled.Friends = not Enabled.Friends
    Notify("Friend Checker: " .. tostring(Enabled.Friends))
end)

-- CLOSE
CreateButton("CLOSE HUB", 285, function()
    GUI:Destroy()
end)

-- CHARACTER POSITION
local function GetPosition()
    local character = Player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    return root and root.Position
end

-- TOKEN NAME RECOGNITION
local function Normalize(name)
    return string.upper(name):gsub("[%s_%-]", "")
end

local function GetTokenName(object)
    local normalized = Normalize(object.Name)
    return TokenAliases[normalized]
end

local alertedTokens = {}

local function ScanTokens()
    if not Enabled.Tokens then return end

    local playerPosition = GetPosition()
    if not playerPosition then return end

    local allowed = {}

    for _, token in ipairs(TokenTypes[CurrentMode]) do
        allowed[token] = true
    end

    local closestDistance = math.huge
    local closestName = nil

    for _, object in ipairs(Workspace:GetDescendants()) do
        local tokenName = GetTokenName(object)

        if tokenName and allowed[tokenName] then
            local part

            if object:IsA("BasePart") then
                part = object
            elseif object:IsA("Model") then
                part = object.PrimaryPart
                    or object:FindFirstChildWhichIsA("BasePart")
            end

            if part then
                local distance =
                    (playerPosition - part.Position).Magnitude

                if distance < closestDistance then
                    closestDistance = distance
                    closestName = tokenName
                end

                local key = object:GetFullName()

                if distance <= NOTIFY_DISTANCE
                    and not alertedTokens[key] then

                    alertedTokens[key] = true

                    Notify(tokenName .. " nearby: "
                        .. math.floor(distance) .. " studs")
                elseif distance > NOTIFY_DISTANCE then
                    alertedTokens[key] = nil
                end
            end
        end
    end

    if closestName then
        Status.Text = "Mode: " .. CurrentMode
            .. "\nNearest: " .. closestName
            .. "\nDistance: "
            .. math.floor(closestDistance) .. " studs"
    else
        Status.Text = "Mode: " .. CurrentMode
            .. "\nNo recognized tokens detected"
    end
end

-- VOTE DATA MONITOR
-- Reads only generic, publicly exposed Value objects.
local lastVoteValues = {}

local function ScanVotes()
    if not Enabled.Votes then return end

    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("ValueBase") then
            local name = string.lower(object.Name)

            if string.find(name, "vote")
                or string.find(name, "voting") then

                local value = tostring(object.Value)
                local key = object:GetFullName()

                if lastVoteValues[key] ~= value then
                    lastVoteValues[key] = value

                    Notify("Vote update: " ..
                        object.Name .. " = " .. value)
                end
            end
        end
    end
end

-- CHALLENGE TRACKER
-- Reads generic objective attributes when exposed.
local function ScanObjectives()
    if not Enabled.AutoWin then return end

    local objective = Workspace:GetAttribute("Objective")
    local progress = Workspace:GetAttribute("Progress")
    local completed = Workspace:GetAttribute("Completed")

    if objective ~= nil then
        Status.Text = "Objective: " .. tostring(objective)
            .. "\nProgress: " .. tostring(progress)
            .. "\nCompleted: " .. tostring(completed)
    end
end

-- FRIEND CHECKER
local knownFriends = {}

local function CheckFriend(player)
    if player == Player then return end
    if not Enabled.Friends then return end

    task.spawn(function()
        local success, isFriend = pcall(function()
            return Player:IsFriendsWith(player.UserId)
        end)

        if success and isFriend then
            if not knownFriends[player.UserId] then
                knownFriends[player.UserId] = true
                Notify("Friend in server: " .. player.Name)
            end
        end
    end)
end

for _, player in ipairs(Players:GetPlayers()) do
    CheckFriend(player)
end

Players.PlayerAdded:Connect(function(player)
    CheckFriend(player)
end)

Players.PlayerRemoving:Connect(function(player)
    if knownFriends[player.UserId] then
        Notify("Friend left: " .. player.Name)
        knownFriends[player.UserId] = nil
    end
end)

-- MAIN UPDATE LOOP
task.spawn(function()
    while GUI.Parent do
        ScanTokens()
        ScanVotes()
        ScanObjectives()

        task.wait(SCAN_INTERVAL)
    end
end)

Notify("SAKURA UTILITY HUB loaded!")
