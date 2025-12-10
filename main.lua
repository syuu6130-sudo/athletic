-- Rayfield UIの読み込み
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

-- ウィンドウの作成
local Window = Rayfield:CreateWindow({
    Name = "🔧 高度な自動アスレチックシステム",
    LoadingTitle = "システムを初期化中...",
    LoadingSubtitle = "AIアスレチックアシスタント v2.0",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "AutoParkourPro",
        FileName = "Config"
    },
    KeySystem = false,
})

-- メインモジュール
local Player = game.Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local HRP = Character:WaitForChild("HumanoidRootPart")

-- 設定
local Settings = {
    AutoEnabled = false,
    CheckDistance = 8,
    JumpHeight = 7,
    WalkSpeed = 32,
    JumpCooldown = 0.3,
    AutoJumpGaps = true,
    AvoidObstacles = true,
    AutoClimb = true,
    SmartPathing = true
}

-- 状態管理
local State = {
    IsJumping = false,
    LastJump = 0,
    CurrentPath = {},
    Obstacles = {}
}

-- 色の設定
local Colors = {
    Success = Color3.fromRGB(0, 255, 0),
    Warning = Color3.fromRGB(255, 165, 0),
    Error = Color3.fromRGB(255, 50, 50)
}

-- メインタブ
local MainTab = Window:CreateTab("メイン")
local AutoToggle = MainTab:CreateToggle({
    Name = "🚀 自動アスレチックを有効化",
    CurrentValue = false,
    Flag = "AutoToggle",
    Callback = function(value)
        Settings.AutoEnabled = value
        if value then
            Rayfield:Notify({
                Title = "システム起動",
                Content = "自動アスレチックを開始します",
                Duration = 2,
                Image = 4483362458,
            })
            StartAutoParkour()
        else
            StopAutoParkour()
        end
    end,
})

-- 設定タブ
local SettingsTab = Window:CreateTab("⚙️ 設定")

local DistanceSlider = SettingsTab:CreateSlider({
    Name = "検知距離",
    Range = {5, 30},
    Increment = 1,
    Suffix = "スタッド",
    CurrentValue = Settings.CheckDistance,
    Flag = "CheckDistance",
    Callback = function(value)
        Settings.CheckDistance = value
    end,
})

local SpeedSlider = SettingsTab:CreateSlider({
    Name = "移動速度",
    Range = {16, 100},
    Increment = 1,
    Suffix = "速度",
    CurrentValue = Settings.WalkSpeed,
    Flag = "WalkSpeed",
    Callback = function(value)
        Settings.WalkSpeed = value
        Humanoid.WalkSpeed = value
    end,
})

local JumpSlider = SettingsTab:CreateSlider({
    Name = "ジャンプ高さ",
    Range = {5, 15},
    Increment = 0.5,
    Suffix = "高さ",
    CurrentValue = Settings.JumpHeight,
    Flag = "JumpHeight",
    Callback = function(value)
        Settings.JumpHeight = value
    end,
})

-- 機能タブ
local FeaturesTab = Window:CreateTab("✨ 機能")

FeaturesTab:CreateToggle({
    Name = "自動ジャンプ（隙間検知）",
    CurrentValue = Settings.AutoJumpGaps,
    Flag = "AutoJumpGaps",
    Callback = function(value)
        Settings.AutoJumpGaps = value
    end,
})

FeaturesTab:CreateToggle({
    Name = "障害物回避",
    CurrentValue = Settings.AvoidObstacles,
    Flag = "AvoidObstacles",
    Callback = function(value)
        Settings.AvoidObstacles = value
    end,
})

FeaturesTab:CreateToggle({
    Name = "自動登はん",
    CurrentValue = Settings.AutoClimb,
    Flag = "AutoClimb",
    Callback = function(value)
        Settings.AutoClimb = value
    end,
})

FeaturesTab:CreateToggle({
    Name = "スマート経路探索",
    CurrentValue = Settings.SmartPathing,
    Flag = "SmartPathing",
    Callback = function(value)
        Settings.SmartPathing = value
    end,
})

-- ユーティリティ関数
function CastRay(origin, direction, length, ignoreList)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Blacklist
    params.FilterDescendantsInstances = ignoreList or {Character}
    params.IgnoreWater = true
    
    return workspace:Raycast(origin, direction * length, params)
end

function CheckGroundAhead()
    local origin = HRP.Position
    local lookVector = HRP.CFrame.LookVector
    local distance = Settings.CheckDistance
    
    -- 前方の地面をチェック
    local groundCheck = CastRay(origin + Vector3.new(0, -2, 0), lookVector, distance)
    
    if groundCheck then
        return true, groundCheck.Position, groundCheck.Instance
    end
    
    return false
end

function CheckObstacle()
    local origin = HRP.Position + Vector3.new(0, 1, 0)
    local lookVector = HRP.CFrame.LookVector
    local distance = 5
    
    -- 前方の障害物をチェック
    local obstacleCheck = CastRay(origin, lookVector, distance)
    
    if obstacleCheck then
        local height = obstacleCheck.Position.Y - origin.Y
        if height > 0 and height < Settings.JumpHeight then
            return true, height
        end
    end
    
    return false
end

function CheckGap()
    local origin = HRP.Position + Vector3.new(0, -2, 0)
    local lookVector = HRP.CFrame.LookVector
    
    -- 直下の地面をチェック
    local directDown = CastRay(origin, Vector3.new(0, -1, 0), 10)
    
    if not directDown then
        return true -- 隙間を検知
    end
    
    return false
end

function SmartJump()
    if tick() - State.LastJump < Settings.JumpCooldown then
        return
    end
    
    State.IsJumping = true
    State.LastJump = tick()
    
    -- ジャンプ実行
    Humanoid.Jump = true
    
    -- ジャンプ力調整（オプション）
    if Humanoid:GetState() == Enum.HumanoidStateType.Jumping then
        local velocity = HRP.Velocity
        HRP.Velocity = Vector3.new(velocity.X, Settings.JumpHeight, velocity.Z)
    end
    
    wait(0.1)
    State.IsJumping = false
end

function CalculatePath(target)
    -- 簡易的な経路計算（実際はより複雑に）
    local direction = (target - HRP.Position).Unit
    return {HRP.Position + direction * 5}
end

-- メインループ
function StartAutoParkour()
    local RunService = game:GetService("RunService")
    local lastUpdate = 0
    local updateInterval = 0.1
    
    local connection = RunService.Heartbeat:Connect(function(deltaTime)
        if not Settings.AutoEnabled or not Character or not Humanoid then
            connection:Disconnect()
            return
        end
        
        lastUpdate = lastUpdate + deltaTime
        
        if lastUpdate >= updateInterval then
            lastUpdate = 0
            
            -- 歩行速度を設定
            Humanoid.WalkSpeed = Settings.WalkSpeed
            
            -- 前方の地面をチェック
            local hasGround, groundPos, groundInstance = CheckGroundAhead()
            
            if hasGround then
                -- 地面がある場合、移動
                if Settings.SmartPathing then
                    local path = CalculatePath(groundPos)
                    if #path > 0 then
                        Humanoid:MoveTo(path[1])
                    end
                else
                    Humanoid:MoveTo(HRP.Position + HRP.CFrame.LookVector * 5)
                end
                
                -- 障害物チェック
                if Settings.AvoidObstacles then
                    local hasObstacle, obstacleHeight = CheckObstacle()
                    if hasObstacle and Settings.AutoClimb then
                        SmartJump()
                    end
                end
            else
                -- 地面がない場合
                if Settings.AutoJumpGaps then
                    local hasGap = CheckGap()
                    if hasGap then
                        -- 隙間をジャンプで越える
                        SmartJump()
                        Humanoid:MoveTo(HRP.Position + HRP.CFrame.LookVector * 8)
                    else
                        -- 方向転換を試みる
                        HRP.CFrame = HRP.CFrame * CFrame.Angles(0, math.rad(45), 0)
                    end
                end
            end
            
            -- 自動登はんチェック
            if Settings.AutoClimb and Humanoid:GetState() == Enum.HumanoidStateType.Running then
                local climbCheck = CastRay(HRP.Position + Vector3.new(0, 2, 0), HRP.CFrame.LookVector, 3)
                if climbCheck and climbCheck.Instance then
                    SmartJump()
                end
            end
        end
    end)
    
    -- 接続を保存
    State.Connection = connection
end

function StopAutoParkour()
    Settings.AutoEnabled = false
    if State.Connection then
        State.Connection:Disconnect()
        State.Connection = nil
    end
    
    -- 移動を停止
    if Humanoid then
        Humanoid:MoveTo(HRP.Position)
    end
    
    Rayfield:Notify({
        Title = "システム停止",
        Content = "自動アスレチックを終了しました",
        Duration = 2,
        Image = 4483362458,
    })
end

-- キーバインド（オプション）
local UserInputService = game:GetService("UserInputService")
UserInputService.InputBegan:Connect(function(input, processed)
    if not processed then
        if input.KeyCode == Enum.KeyCode.P then
            Settings.AutoEnabled = not Settings.AutoEnabled
            AutoToggle:Set(Settings.AutoEnabled)
        end
    end
end)

-- キャラクター変更時の処理
Player.CharacterAdded:Connect(function(newChar)
    Character = newChar
    Humanoid = newChar:WaitForChild("Humanoid")
    HRP = newChar:WaitForChild("HumanoidRootPart")
    
    if Settings.AutoEnabled then
        wait(1) -- キャラクター読み込み待機
        StartAutoParkour()
    end
end)

-- 初期化完了通知
Rayfield:Notify({
    Title = "システム準備完了",
    Content = "Pキーでオン/オフ切り替え\n設定から細かい調整が可能です",
    Duration = 5,
    Image = 4483362458,
    Actions = {
        Ignore = {
            Name = "了解",
            Callback = function()
                print("システム起動準備完了")
            end
        },
    },
})

print("✅ 自動アスレチックシステムが読み込まれました")
