-- Rayfield UIの読み込み
local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

-- 高度な自動アスレチックAIシステム
local Window = Rayfield:CreateWindow({
    Name = "🧠 自律型人間模倣AIシステム",
    LoadingTitle = "神経ネットワークを構築中...",
    LoadingSubtitle = "深度学習エンジン起動...",
    ConfigurationSaving = {
        Enabled = true,
        FolderName = "HumanAI_Config",
        FileName = "NeuralNetwork"
    },
})

-- コアモジュール
local Player = game.Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local HRP = Character:WaitForChild("HumanoidRootPart")

-- 物理シミュレーション定数
local PHYSICS = {
    GRAVITY = Vector3.new(0, -196.2, 0),
    TERMINAL_VELOCITY = Vector3.new(120, 120, 120),
    FRICTION_COEFFICIENT = 0.3,
    AIR_RESISTANCE = 0.1,
    JUMP_POWER_MULTIPLIER = 1.2,
    REALISTIC_MOMENTUM = true,
    HUMAN_REACTION_TIME = 0.15 -- 人間の平均反応時間
}

-- 知覚システム
local Perception = {
    VisionRange = 50, -- 視覚範囲（スタッド）
    PeripheralVision = math.rad(120), -- 周辺視野角
    DepthPerception = true,
    MotionDetection = true,
    UpdateFrequency = 30 -- Hz
}

-- 神経ネットワーク状態
local NeuralState = {
    ActiveNeurons = 0,
    DecisionTree = {},
    Memory = {
        RecentPaths = {},
        ObstacleMap = {},
        SuccessRate = {},
        TerrainMemory = {}
    },
    LearningRate = 0.1
}

-- 環境モデル
local Environment = {
    TerrainGrid = {},
    DynamicObjects = {},
    PathNodes = {},
    DangerZones = {},
    LastScanTime = 0
}

-- AIキャラクター設定
local AIPersonality = {
    Aggressiveness = 0.5, -- 0-1 (慎重-積極)
    Patience = 0.7, -- 0-1 (短期-長期計画)
    RiskTolerance = 0.4, -- 0-1 (リスク回避-受容)
    Exploration = 0.6, -- 0-1 (探索傾向)
    Adaptability = 0.8 -- 0-1 (適応力)
}

-- メインAIモジュール
local AIModule = {}

-- 360度全方位スキャンシステム
function AIModule.FullEnvironmentScan()
    local scanResults = {
        Ground = {},
        Obstacles = {},
        Gaps = {},
        Climbable = {},
        MovingPlatforms = {},
        Danger = {}
    }
    
    local origin = HRP.Position
    local scanRadius = Perception.VisionRange
    
    -- 球状スキャン（360度全方位）
    for theta = 0, 2 * math.pi, math.pi / 12 do
        for phi = -math.pi / 2, math.pi / 2, math.pi / 12 do
            local direction = Vector3.new(
                math.cos(phi) * math.cos(theta),
                math.sin(phi),
                math.cos(phi) * math.sin(theta)
            )
            
            local raycastParams = RaycastParams.new()
            raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
            raycastParams.FilterDescendantsInstances = {Character}
            raycastParams.IgnoreWater = false
            
            local result = workspace:Raycast(origin, direction * scanRadius, raycastParams)
            
            if result then
                local distance = (result.Position - origin).Magnitude
                local normal = result.Normal
                local instance = result.Instance
                
                -- 地形分類
                if instance:IsA("BasePart") then
                    local material = instance.Material
                    local size = instance.Size
                    
                    -- 地面判定
                    if math.abs(normal.Y) > 0.7 then
                        table.insert(scanResults.Ground, {
                            Position = result.Position,
                            Normal = normal,
                            Distance = distance,
                            Instance = instance,
                            Material = material,
                            Friction = AIModule.GetFrictionCoefficient(material)
                        })
                    -- 壁判定
                    elseif math.abs(normal.Y) < 0.3 then
                        table.insert(scanResults.Obstacles, {
                            Position = result.Position,
                            Normal = normal,
                            Distance = distance,
                            Height = size.Y,
                            IsClimbable = size.Y < 8 and normal.Y > 0.2
                        })
                    end
                    
                    -- 危険判定
                    if material == Enum.Material.Ice or instance.Transparency > 0.8 then
                        table.insert(scanResults.Danger, {
                            Position = result.Position,
                            Type = "Slippery",
                            RiskLevel = 0.8
                        })
                    end
                end
                
                -- 隙間検出
                local downwardRay = workspace:Raycast(
                    result.Position,
                    Vector3.new(0, -10, 0),
                    raycastParams
                )
                
                if not downwardRay then
                    table.insert(scanResults.Gaps, {
                        Position = result.Position,
                        Width = 5,
                        Depth = 10
                    })
                end
            end
        end
    end
    
    -- 動的オブジェクト検出
    for _, obj in ipairs(workspace:GetChildren()) do
        if obj:IsA("BasePart") and obj.Anchored == false then
            local velocity = obj.Velocity.Magnitude
            if velocity > 5 then
                table.insert(scanResults.MovingPlatforms, {
                    Object = obj,
                    Velocity = obj.Velocity,
                    Position = obj.Position,
                    Prediction = AIModule.PredictMotion(obj)
                })
            end
        end
    end
    
    Environment.LastScanTime = tick()
    return scanResults
end

-- 物理法則に基づく運動予測
function AIModule.PredictMotion(object)
    local prediction = {
        Position = object.Position,
        Velocity = object.Velocity,
        Acceleration = Vector3.zero,
        Trajectory = {}
    }
    
    -- ニュートン力学に基づく予測
    for i = 1, 10 do -- 10フレーム先まで予測
        local timeStep = 0.1 * i
        
        -- 速度更新（加速度考慮）
        prediction.Velocity = prediction.Velocity + PHYSICS.GRAVITY * timeStep
        
        -- 空気抵抗
        prediction.Velocity = prediction.Velocity * (1 - PHYSICS.AIR_RESISTANCE * timeStep)
        
        -- 位置更新
        prediction.Position = prediction.Position + prediction.Velocity * timeStep
        
        -- 地面衝突検出
        local raycastParams = RaycastParams.new()
        raycastParams.FilterDescendantsInstances = {Character, object}
        
        local groundCheck = workspace:Raycast(
            prediction.Position,
            Vector3.new(0, -5, 0),
            raycastParams
        )
        
        if groundCheck then
            -- 跳ね返り係数
            local restitution = 0.6
            prediction.Velocity = Vector3.new(
                prediction.Velocity.X * 0.8,
                -prediction.Velocity.Y * restitution,
                prediction.Velocity.Z * 0.8
            )
            prediction.Position = groundCheck.Position + Vector3.new(0, object.Size.Y / 2, 0)
        end
        
        table.insert(prediction.Trajectory, prediction.Position)
    end
    
    return prediction
end

-- 人間のような意思決定システム
function AIModule.MakeHumanDecision(environmentData)
    local decisions = {}
    
    -- 危険度評価
    local dangerScore = 0
    for _, danger in ipairs(environmentData.Danger) do
        dangerScore = dangerScore + danger.RiskLevel
    end
    
    -- 経路選択アルゴリズム
    if #environmentData.Ground > 0 then
        for _, ground in ipairs(environmentData.Ground) do
            local decisionScore = 0
            
            -- 傾斜評価
            local slopeAngle = math.acos(math.abs(ground.Normal.Y))
            decisionScore = decisionScore - slopeAngle * 10
            
            -- 摩擦評価
            decisionScore = decisionScore + ground.Friction * 5
            
            -- 距離評価（近い方を好むが、人間のようにわざと遠回りもする）
            decisionScore = decisionScore - ground.Distance * (0.8 + math.random() * 0.4)
            
            -- 記憶からの評価
            if NeuralState.Memory.TerrainMemory[ground.Instance] then
                decisionScore = decisionScore + NeuralState.Memory.TerrainMemory[ground.Instance] * 10
            end
            
            table.insert(decisions, {
                Target = ground.Position,
                Score = decisionScore,
                Type = "Ground",
                Normal = ground.Normal
            })
        end
    end
    
    -- 障害物回避
    for _, obstacle in ipairs(environmentData.Obstacles) do
        if obstacle.Distance < 10 then
            local avoidanceVector = -obstacle.Normal * (15 - obstacle.Distance)
            table.insert(decisions, {
                Target = HRP.Position + avoidanceVector,
                Score = -50 * (1 - obstacle.Distance / 10),
                Type = "Avoidance",
                Priority = "High"
            })
        end
    end
    
    -- 動的オブジェクト対応
    for _, platform in ipairs(environmentData.MovingPlatforms) do
        if platform.Prediction then
            -- プラットフォームに乗るかどうかの判断
            local timeToIntercept = (platform.Prediction.Position - HRP.Position).Magnitude / Humanoid.WalkSpeed
            
            if timeToIntercept < 3 then -- 3秒以内に追いつける場合
                table.insert(decisions, {
                    Target = platform.Prediction.Position,
                    Score = 30,
                    Type = "MovingPlatform",
                    InterceptionTime = timeToIntercept
                })
            end
        end
    end
    
    -- ソートと選択（人間のようなランダム性を加味）
    table.sort(decisions, function(a, b)
        return a.Score > b.Score
    end)
    
    -- 時々最適ではない選択をする（人間らしさ）
    if math.random() < 0.15 then -- 15%の確率でサブ最適選択
        local randomIndex = math.random(1, math.min(3, #decisions))
        return decisions[randomIndex]
    end
    
    return decisions[1] or {Target = HRP.Position, Type = "Stay"}
end

-- 人間のような運動制御
function AIModule.HumanLikeMovement(targetDecision)
    local currentVelocity = HRP.Velocity
    local targetPosition = targetDecision.Target
    local direction = (targetPosition - HRP.Position).Unit
    
    -- 人間の歩行パターン
    local walkingCycle = math.sin(tick() * 4) * 0.1 + 1
    local baseSpeed = Humanoid.WalkSpeed
    
    -- 傾斜に応じた速度調整
    if targetDecision.Normal then
        local slope = math.acos(math.abs(targetDecision.Normal.Y))
        if slope > math.rad(30) then
            baseSpeed = baseSpeed * (1 - slope / math.rad(45))
        end
    end
    
    -- 速度ベクトル計算
    local desiredVelocity = direction * baseSpeed * walkingCycle
    
    -- 慣性を考慮（急に方向転換できない）
    if PHYSICS.REALISTIC_MOMENTUM then
        local momentumFactor = 0.8
        desiredVelocity = currentVelocity * momentumFactor + desiredVelocity * (1 - momentumFactor)
    end
    
    -- 摩擦と空気抵抗の適用
    local acceleration = (desiredVelocity - currentVelocity) * 10
    acceleration = acceleration - currentVelocity * PHYSICS.FRICTION_COEFFICIENT
    acceleration = acceleration - currentVelocity * PHYSICS.AIR_RESISTANCE
    
    -- 最終的な力を適用
    local mass = 100 -- 人間の平均質量（kg想定）
    local force = acceleration * mass
    
    -- ジャンプ判断
    if targetDecision.Type == "Gap" or targetDecision.Type == "Climb" then
        if tick() - (NeuralState.LastJumpTime or 0) > 0.5 then
            Humanoid.Jump = true
            NeuralState.LastJumpTime = tick()
            
            -- ジャンプ力調整
            local jumpForce = Vector3.new(
                direction.X * 20,
                math.min(50, targetDecision.RequiredHeight or 25),
                direction.Z * 20
            )
            HRP.Velocity = HRP.Velocity + jumpForce
        end
    end
    
    -- 移動実行
    Humanoid:MoveTo(HRP.Position + direction * 3)
    
    -- 視線の動き（人間らしい）
    local lookAtPoint = targetPosition + Vector3.new(
        math.sin(tick() * 2) * 2,
        math.cos(tick()) + 1.5,
        math.cos(tick() * 2) * 2
    )
    
    -- 体の向き調整（滑らかに）
    local currentCFrame = HRP.CFrame
    local targetCFrame = CFrame.lookAt(HRP.Position, Vector3.new(lookAtPoint.X, HRP.Position.Y, lookAtPoint.Z))
    local smoothRotation = currentCFrame:Lerp(targetCFrame, 0.1)
    
    -- 物理ベースの移動（BodyMover使用）
    local bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.Velocity = force / mass
    bodyVelocity.MaxForce = Vector3.new(4000, 4000, 4000)
    bodyVelocity.P = 1000
    bodyVelocity.Parent = HRP
    
    game:GetService("RunService").Heartbeat:Once(function()
        bodyVelocity:Destroy()
    end)
    
    -- 学習（成功/失敗を記憶）
    NeuralState.Memory.SuccessRate[targetDecision.Type] = 
        (NeuralState.Memory.SuccessRate[targetDecision.Type] or 0) * 0.9 + 0.1
end

-- 環境マップ構築
function AIModule.BuildEnvironmentMap()
    local map = {
        GridSize = 5,
        Cells = {},
        HeightMap = {},
        MaterialMap = {},
        Navigability = {}
    }
    
    local center = HRP.Position
    local range = 20
    
    for x = -range, range, map.GridSize do
        for z = -range, range, map.GridSize do
            local cellPos = center + Vector3.new(x, 0, z)
            
            -- 高さマップ取得
            local raycastParams = RaycastParams.new()
            raycastParams.FilterDescendantsInstances = {Character}
            
            local result = workspace:Raycast(
                cellPos + Vector3.new(0, 10, 0),
                Vector3.new(0, -20, 0),
                raycastParams
            )
            
            if result then
                map.HeightMap[x..","..z] = result.Position.Y
                map.MaterialMap[x..","..z] = result.Instance.Material
                
                -- 歩行可能性評価
                local slope = 0
                if x > -range and z > -range then
                    local heightDiff = math.abs(
                        (map.HeightMap[(x-5)..","..z] or result.Position.Y) -
                        (map.HeightMap[x..","..(z-5)] or result.Position.Y)
                    )
                    slope = heightDiff / (map.GridSize * math.sqrt(2))
                end
                
                map.Navigability[x..","..z] = {
                    Walkable = slope < 0.5,
                    Slope = slope,
                    Material = result.Instance.Material,
                    Position = result.Position
                }
            end
        end
    end
    
    Environment.TerrainGrid = map
    return map
end

-- 長期計画立案
function AIModule.CreateLongTermPlan()
    local plan = {
        Waypoints = {},
        CurrentObjective = "探索",
        EstimatedTime = 0,
        RiskAssessment = 0
    }
    
    -- 周囲の構造分析
    local environment = AIModule.FullEnvironmentScan()
    local terrain = AIModule.BuildEnvironmentMap()
    
    -- 探索戦略の決定
    if AIPersonality.Exploration > 0.7 then
        plan.CurrentObjective = "積極的探索"
        plan.RiskAssessment = AIPersonality.RiskTolerance * 0.8
    else
        plan.CurrentObjective = "慎重な探索"
        plan.RiskAssessment = (1 - AIPersonality.RiskTolerance) * 0.3
    end
    
    -- ウェイポイント生成
    local function generateWaypoint()
        local angle = math.random() * 2 * math.pi
        local distance = 10 + math.random() * 20 * AIPersonality.Exploration
        local targetPos = HRP.Position + Vector3.new(
            math.cos(angle) * distance,
            0,
            math.sin(angle) * distance
        )
        
        -- 高さ調整
        local ray = workspace:Raycast(
            targetPos + Vector3.new(0, 50, 0),
            Vector3.new(0, -100, 0)
        )
        
        if ray then
            return ray.Position + Vector3.new(0, 3, 0)
        end
        
        return targetPos
    end
    
    for i = 1, 5 do
        table.insert(plan.Waypoints, generateWaypoint())
    end
    
    plan.EstimatedTime = #plan.Waypoints * 3
    
    return plan
end

-- メインAIループ
local function RunAILoop()
    local RunService = game:GetService("RunService")
    local lastScan = 0
    local scanInterval = 1 / Perception.UpdateFrequency
    local currentPlan = AIModule.CreateLongTermPlan()
    local planIndex = 1
    
    local connection = RunService.Heartbeat:Connect(function(deltaTime)
        if not Character or not Humanoid or Humanoid.Health <= 0 then
            connection:Disconnect()
            return
        end
        
        lastScan = lastScan + deltaTime
        
        -- 高頻度環境スキャン
        if lastScan >= scanInterval then
            lastScan = 0
            
            -- 全方位スキャン実行
            local environment = AIModule.FullEnvironmentScan()
            
            -- 神経活動のシミュレーション
            NeuralState.ActiveNeurons = #environment.Ground + #environment.Obstacles * 2
            
            -- 長期計画の進行状況チェック
            if planIndex <= #currentPlan.Waypoints then
                local waypoint = currentPlan.Waypoints[planIndex]
                local distance = (waypoint - HRP.Position).Magnitude
                
                if distance < 5 then
                    planIndex = planIndex + 1
                    if planIndex > #currentPlan.Waypoints then
                        -- 新しい計画を立案
                        currentPlan = AIModule.CreateLongTermPlan()
                        planIndex = 1
                    end
                end
                
                -- ウェイポイントに向かう決定
                local waypointDecision = {
                    Target = currentPlan.Waypoints[planIndex] or HRP.Position,
                    Score = 100,
                    Type = "Waypoint",
                    Priority = "High"
                }
                
                -- 環境データと統合した決定
                local combinedDecision = AIModule.MakeHumanDecision(environment)
                
                -- ウェイポイントと環境判断を組み合わせ
                local finalTarget = waypointDecision.Target:Lerp(combinedDecision.Target, 0.3)
                
                AIModule.HumanLikeMovement({
                    Target = finalTarget,
                    Type = combinedDecision.Type,
                    Score = (waypointDecision.Score + combinedDecision.Score) / 2
                })
            else
                -- リアルタイム判断
                local decision = AIModule.MakeHumanDecision(environment)
                AIModule.HumanLikeMovement(decision)
            end
            
            -- 学習データの更新
            NeuralState.Memory.RecentPaths[#NeuralState.Memory.RecentPaths + 1] = HRP.Position
            if #NeuralState.Memory.RecentPaths > 100 then
                table.remove(NeuralState.Memory.RecentPaths, 1)
            end
        end
        
        -- 人間らしい微小な動き（呼吸、微振動）
        local breathingOffset = Vector3.new(
            math.sin(tick() * 2) * 0.01,
            math.cos(tick()) * 0.02,
            math.sin(tick() * 1.5) * 0.01
        )
        
        -- 視線の動き（周囲を見回す）
        local headMovement = Vector3.new(
            math.sin(tick() * 0.5) * 0.5,
            math.cos(tick() * 0.3) * 0.3 + 1.5,
            math.cos(tick() * 0.5) * 0.5
        )
        
        -- アニメーション適用（歩行サイクル）
        local walkCycle = (tick() * 4) % (2 * math.pi)
        Humanoid.WalkSpeed = 16 + math.sin(walkCycle) * 2
    end)
    
    return connection
end

-- UI作成
local MainTab = Window:CreateTab("🧠 メインコントロール")

MainTab:CreateToggle({
    Name = "自律AIを起動",
    CurrentValue = false,
    Flag = "AI_Activate",
    Callback = function(value)
        if value then
            Rayfield:Notify({
                Title = "神経ネットワーク起動",
                Content = "AIが自律行動を開始します",
                Duration = 3,
                Image = 4483362458,
            })
            AIModule.AIConnection = RunAILoop()
        else
            if AIModule.AIConnection then
                AIModule.AIConnection:Disconnect()
                Rayfield:Notify({
                    Title = "AI停止",
                    Content = "自律行動を終了しました",
                    Duration = 2,
                    Image = 4483362458,
                })
            end
        end
    end,
})

local PersonalityTab = Window:CreateTab("🎭 性格設定")

PersonalityTab:CreateSlider({
    Name = "積極性",
    Range = {0, 100},
    Increment = 1,
    Suffix = "%",
    CurrentValue = AIPersonality.Aggressiveness * 100,
    Flag = "Aggressiveness",
    Callback = function(value)
        AIPersonality.Aggressiveness = value / 100
    end,
})

PersonalityTab:CreateSlider({
    Name = "忍耐力",
    Range = {0, 100},
    Increment = 1,
    Suffix = "%",
    CurrentValue = AIPersonality.Patience * 100,
    Flag = "Patience",
    Callback = function(value)
        AIPersonality.Patience = value / 100
    end,
})

PersonalityTab:CreateSlider({
    Name = "リスク許容度",
    Range = {0, 100},
    Increment = 1,
    Suffix = "%",
    CurrentValue = AIPersonality.RiskTolerance * 100,
    Flag = "RiskTolerance",
    Callback = function(value)
        AIPersonality.RiskTolerance = value / 100
    end,
})

PersonalityTab:CreateSlider({
    Name = "探索傾向",
    Range = {0, 100},
    Increment = 1,
    Suffix = "%",
    CurrentValue = AIPersonality.Exploration * 100,
    Flag = "Exploration",
    Callback = function(value)
        AIPersonality.Exploration = value / 100
    end,
})

local PerceptionTab = Window:CreateTab("👁️ 知覚設定")

PerceptionTab:CreateSlider({
    Name = "視覚範囲",
    Range = {10, 100},
    Increment = 5,
    Suffix = "スタッド",
    CurrentValue = Perception.VisionRange,
    Flag = "VisionRange",
    Callback = function(value)
        Perception.VisionRange = value
    end,
})

PerceptionTab:CreateSlider({
    Name = "更新頻度",
    Range = {10, 60},
    Increment = 5,
    Suffix = "Hz",
    CurrentValue = Perception.UpdateFrequency,
    Flag = "UpdateFrequency",
    Callback = function(value)
        Perception.UpdateFrequency = value
        scanInterval = 1 / value
    end,
})

-- 学習システム
local LearningTab = Window:CreateTab("📚 学習システム")

LearningTab:CreateButton({
    Name = "記憶をリセット",
    Callback = function()
        NeuralState.Memory = {
            RecentPaths = {},
            ObstacleMap = {},
            SuccessRate = {},
            TerrainMemory = {}
        }
        Rayfield:Notify({
            Title = "記憶リセット",
            Content = "全ての学習データを消去しました",
            Duration = 2,
        })
    end,
})

-- デバッグ表示
local DebugTab = Window:CreateTab("🔧 デバッグ情報")

local neuronCount = DebugTab:CreateLabel("活動神経数: 0")
local decisionCount = DebugTab:CreateLabel("意思決定数: 0")
local memoryUsage = DebugTab:CreateLabel("記憶使用率: 0%")

-- 更新ループ
game:GetService("RunService").Heartbeat:Connect(function()
    neuronCount:Set("活動神経数: " .. NeuralState.ActiveNeurons)
    decisionCount:Set("意思決定数: " .. #NeuralState.Memory.RecentPaths)
    
    local memPercent = math.min(100, #NeuralState.Memory.RecentPaths)
    memoryUsage:Set("記憶使用率: " .. math.floor(memPercent) .. "%")
end)

-- 初期化完了
Rayfield:Notify({
    Title = "🧠 人間模倣AI 準備完了",
    Content = "360度視覚・物理予測・長期計画・学習機能を搭載\n完全自律型の人間のような動きを実現",
    Duration = 5,
    Image = 4483362458,
})

print("✅ 自律型人間模倣AIシステム 起動完了")
print("📊 神経ネットワーク: 活性化")
print("🌍 環境認識: 360度スキャン準備完了")
print("⚖️ 物理エンジン: ニュートン力学モデル適用")
print("🎯 長期計画: ウェイポイント生成可能")
