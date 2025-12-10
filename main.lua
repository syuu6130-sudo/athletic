-- Roblox 自動アスレチックスクリプト（修正版）
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

-- 設定
local Settings = {
    JumpPower = 50,
    WalkSpeed = 16,
    RaycastDistance = 10,
    CheckInterval = 0.1,
    SafetyMargin = 2
}

-- グローバル変数
local AutoEnabled = false
local Player = game.Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

-- UI作成
local Window = Rayfield:CreateWindow({
    Name = "自動アスレチック",
    LoadingTitle = "読み込み中...",
    LoadingSubtitle = "by Auto Parkour Script",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "AutoParkourConfig",
        FileName = "Config"
    }
})

local MainTab = Window:CreateTab("メイン", 4483362458)

-- トグル作成
local AutoParkourToggle = MainTab:CreateToggle({
    Name = "自動アスレチックモード",
    CurrentValue = false,
    Flag = "AutoParkour",
    Callback = function(Value)
        AutoEnabled = Value
        if Value then
            StartAutoParkour()
        else
            StopAutoParkour()
        end
    end,
})

-- ジャンプ力スライダー
local JumpSlider = MainTab:CreateSlider({
    Name = "ジャンプ力",
    Range = {50, 150},
    Increment = 5,
    CurrentValue = 50,
    Flag = "JumpPower",
    Callback = function(Value)
        Settings.JumpPower = Value
        if Humanoid then
            Humanoid.JumpPower = Value
        end
    end,
})

-- 移動速度スライダー
local SpeedSlider = MainTab:CreateSlider({
    Name = "移動速度",
    Range = {16, 50},
    Increment = 2,
    CurrentValue = 16,
    Flag = "WalkSpeed",
    Callback = function(Value)
        Settings.WalkSpeed = Value
        if Humanoid then
            Humanoid.WalkSpeed = Value
        end
    end,
})

-- レイキャスト用パラメータ
local RaycastParams = RaycastParams.new()
RaycastParams.FilterDescendantsInstances = {Character}
RaycastParams.FilterType = Enum.RaycastFilterType.Blacklist
RaycastParams.IgnoreWater = true

-- 床検知関数
function CheckGround()
    if not RootPart then return false, nil end
    
    local rayOrigin = RootPart.Position
    local rayDirection = Vector3.new(0, -Settings.RaycastDistance, 0)
    
    local raycastResult = workspace:Raycast(rayOrigin, rayDirection, RaycastParams)
    
    if raycastResult then
        return true, raycastResult.Position, raycastResult.Instance
    end
    
    return false, nil, nil
end

-- 前方障害物検知
function CheckObstacle()
    if not RootPart then return false end
    
    local rayOrigin = RootPart.Position + Vector3.new(0, 2, 0)
    local rayDirection = RootPart.CFrame.LookVector * 5
    
    local raycastResult = workspace:Raycast(rayOrigin, rayDirection, RaycastParams)
    
    return raycastResult ~= nil, raycastResult
end

-- 次の足場を探す
function FindNextPlatform()
    if not RootPart then return nil end
    
    local currentPos = RootPart.Position
    local searchRadius = 20
    local bestPlatform = nil
    local bestDistance = math.huge
    
    for _, part in pairs(workspace:GetDescendants()) do
        if part:IsA("BasePart") and part.Name:lower():find("platform") or part.Name:lower():find("block") then
            local distance = (part.Position - currentPos).Magnitude
            
            if distance < searchRadius and distance < bestDistance then
                -- 高さチェック（登れる範囲内か）
                local heightDiff = part.Position.Y - currentPos.Y
                if heightDiff > -5 and heightDiff < 10 then
                    bestPlatform = part
                    bestDistance = distance
                end
            end
        end
    end
    
    return bestPlatform
end

-- 自動移動ロジック
function AutoMove()
    if not RootPart or not Humanoid then return end
    
    local hasGround, groundPos, groundPart = CheckGround()
    local hasObstacle, obstacleInfo = CheckObstacle()
    
    -- 地面がない場合（落下中）
    if not hasGround then
        -- 次の足場を探す
        local nextPlatform = FindNextPlatform()
        if nextPlatform then
            -- 足場に向かって移動
            Humanoid:MoveTo(nextPlatform.Position)
        end
        return
    end
    
    -- 障害物がある場合はジャンプ
    if hasObstacle then
        Humanoid.Jump = true
        wait(0.2)
    end
    
    -- 前方に移動
    local moveDirection = RootPart.CFrame.LookVector * 3
    local targetPos = RootPart.Position + moveDirection
    Humanoid:MoveTo(targetPos)
end

-- 自動パルクール開始
function StartAutoParkour()
    print("自動アスレチック開始")
    
    -- キャラクター設定適用
    if Humanoid then
        Humanoid.JumpPower = Settings.JumpPower
        Humanoid.WalkSpeed = Settings.WalkSpeed
    end
    
    spawn(function()
        while AutoEnabled and task.wait(Settings.CheckInterval) do
            -- キャラクターとヒューマノイドの再取得（リスポーン対応）
            Character = Player.Character
            if Character then
                Humanoid = Character:FindFirstChild("Humanoid")
                RootPart = Character:FindFirstChild("HumanoidRootPart")
                
                if Humanoid and Humanoid.Health > 0 and RootPart then
                    AutoMove()
                end
            end
        end
    end)
end

-- 自動パルクール停止
function StopAutoParkour()
    print("自動アスレチック停止")
    AutoEnabled = false
    
    -- 設定をデフォルトに戻す
    if Humanoid then
        Humanoid.JumpPower = 50
        Humanoid.WalkSpeed = 16
    end
end

-- キャラクター追加時の処理
Player.CharacterAdded:Connect(function(char)
    Character = char
    Humanoid = char:WaitForChild("Humanoid")
    RootPart = char:WaitForChild("HumanoidRootPart")
    
    -- フィルター更新
    RaycastParams.FilterDescendantsInstances = {Character}
    
    -- 自動再開
    if AutoEnabled then
        wait(1)
        StartAutoParkour()
    end
end)

print("自動アスレチックスクリプト読み込み完了")
