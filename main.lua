-- Rayfield UIの読み込み
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

-- ウィンドウの作成
local Window = Rayfield:CreateWindow({
    Name = "自動アスレチックスクリプト",
    LoadingTitle = "システムを読み込み中...",
    LoadingSubtitle = "by 開発者",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "AutoParkourConfig",
        FileName = "Settings"
    },
    Discord = {
        Enabled = false,
        Invite = "noinvitelink",
        RememberJoins = true
    },
    KeySystem = false,
})

-- グローバル変数
local AutoEnabled = false
local Player = game.Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")

-- キャラクターの更新を監視
Player.CharacterAdded:Connect(function(newChar)
    Character = newChar
    Humanoid = newChar:WaitForChild("Humanoid")
end)

-- 自動アスレチックトグル
local AutoParkourToggle = Window:CreateToggle({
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

-- 詳細設定セクション
local SettingsTab = Window:CreateTab("詳細設定")
local JumpSlider = SettingsTab:CreateSlider({
    Name = "ジャンプ検知距離",
    Range = {1, 20},
    Increment = 1,
    Suffix = "スタッド",
    CurrentValue = 5,
    Flag = "JumpDistance",
    Callback = function(Value)
        -- 値が変更されたときの処理
    end,
})

local SpeedSlider = SettingsTab:CreateSlider({
    Name = "移動速度",
    Range = {16, 100},
    Increment = 1,
    Suffix = "速度",
    CurrentValue = 32,
    Flag = "MoveSpeed",
    Callback = function(Value)
        Humanoid.WalkSpeed = Value
    end,
})

-- アスレチック関数
function StartAutoParkour()
    spawn(function()
        while AutoEnabled and Character and Humanoid do
            -- 前方の床を検知
            local rayOrigin = Character.HumanoidRootPart.Position
            local rayDirection = Character.HumanoidRootPart.CFrame.LookVector * 10
            local raycastParams = RaycastParams.new()
            raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
            raycastParams.FilterDescendantsInstances = {Character}
            
            local raycastResult = workspace:Raycast(rayOrigin, rayDirection, raycastParams)
            
            if raycastResult then
                -- 床がある場合、前進
                Humanoid:MoveTo(Character.HumanoidRootPart.Position + Character.HumanoidRootPart.CFrame.LookVector * 5)
            else
                -- 床がない場合、ジャンプ
                Humanoid.Jump = true
                wait(0.2) -- ジャンプのクールダウン
            end
            
            -- 障害物検知
            local obstacleCheck = workspace:Raycast(
                rayOrigin,
                Character.HumanoidRootPart.CFrame.LookVector * 5,
                raycastParams
            )
            
            if obstacleCheck then
                -- 障害物がある場合、ジャンプ
                Humanoid.Jump = true
            end
            
            wait(0.1) -- 実行間隔
        end
    end)
end

function StopAutoParkour()
    -- 必要に応じてクリーンアップ処理
    if Humanoid then
        Humanoid:MoveTo(Character.HumanoidRootPart.Position)
    end
end

-- 安全対策
game:GetService("UserInputService").JumpRequest:Connect(function()
    if AutoEnabled then
        -- 自動モード中はユーザーのジャンプ入力を無視
    end
end)

-- 通知機能
Rayfield:Notify({
    Title = "自動アスレチック",
    Content = "システムが正常に読み込まれました",
    Duration = 3,
    Image = 4483362458,
})
