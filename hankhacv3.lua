local OrionLib = loadstring(game:HttpGet(('https://raw.githubusercontent.com/shlexware/Orion/main/source')))()

local Window = OrionLib:MakeWindow({
    Name = "Han Khac - Blox Fruit", 
    HidePremium = false, 
    SaveConfig = true, 
    ConfigFolder = "HanKhacConfig",
    IntroEnabled = true,
    IntroText = "Han Khac Hub"
})

-- Biến Global điều khiển
_G.FastAttack = false
_G.KillTrial = false
_G.UseSkill = false

-------------------------------------------------------------------
-- TABS
-------------------------------------------------------------------

local MainTab = Window:MakeTab({
	Name = "Main Farm",
	Icon = "rbxassetid://4483345998",
	PremiumOnly = false
})

local TeleportTab = Window:MakeTab({
	Name = "Teleport",
	Icon = "rbxassetid://4483345998",
	PremiumOnly = false
})

-------------------------------------------------------------------
-- CHỨC NĂNG (TOGGLES & BUTTONS)
-------------------------------------------------------------------

-- 1. Fast Attack
MainTab:AddToggle({
	Name = "Fast Attack (No Delay)",
	Default = false,
	Callback = function(Value)
		_G.FastAttack = Value
	end    
})

-- 2. Kill Trial
MainTab:AddToggle({
	Name = "Auto Kill Player Trial",
	Default = false,
	Callback = function(Value)
		_G.KillTrial = Value
	end    
})

-- 3. Use Skill
MainTab:AddToggle({
	Name = "Use Skill (Z, X)",
	Default = false,
	Callback = function(Value)
		_G.UseSkill = Value
	end    
})

-- 4. Teleport Great Tree
TeleportTab:AddButton({
	Name = "Teleport Great Tree",
	Callback = function()
        local Player = game.Players.LocalPlayer
        if Player.Character and Player.Character:FindFirstChild("HumanoidRootPart") then
            local GreatTreePos = Vector3.new(28282, 14891, 102) 
            Player.Character.HumanoidRootPart.CFrame = CFrame.new(GreatTreePos)
            OrionLib:MakeNotification({
                Name = "Teleport",
                Content = "Đã dịch chuyển đến Great Tree!",
                Image = "rbxassetid://4483345998",
                Time = 5
            })
        end
  	end    
})

-- 5. Auto Race Door
TeleportTab:AddButton({
	Name = "Teleport Race Door",
	Callback = function()
        local Player = game.Players.LocalPlayer
        local race = Player.Data.Race.Value
        OrionLib:MakeNotification({
            Name = "Info",
            Content = "Đang tìm cổng tộc: " .. tostring(race),
            Image = "rbxassetid://4483345998",
            Time = 5
        })
        -- Thêm logic tìm cổng cụ thể ở đây nếu cần
  	end    
})

-------------------------------------------------------------------
-- LOGIC HỆ THỐNG (GIỮ NGUYÊN NHƯ YÊU CẦU)
-------------------------------------------------------------------
local Players = game:GetService("Players")
local Player = Players.LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Logic Kill Trial
local function IsInTrial(targetPlayer)
    if targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart") then
        return targetPlayer.Character.HumanoidRootPart.Position.Y > 2000 
    end
    return false
end

task.spawn(function()
    while task.wait() do
        if _G.KillTrial then
            pcall(function()
                for _, v in pairs(Players:GetPlayers()) do
                    if v ~= Player and IsInTrial(v) and v.Character and v.Character:FindFirstChild("Humanoid") and v.Character.Humanoid.Health > 0 then
                        -- Equip Melee
                        for _, tool in pairs(Player.Backpack:GetChildren()) do
                            if tool:IsA("Tool") and (tool.ToolTip == "Melee") then
                                Player.Character.Humanoid:EquipTool(tool)
                            end
                        end
                        -- Teleport
                        if v.Character:FindFirstChild("HumanoidRootPart") and Player.Character:FindFirstChild("HumanoidRootPart") then
                            local targetPos = v.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
                            Player.Character.HumanoidRootPart.CFrame = targetPos
                        end
                        -- Skill
                        if _G.UseSkill then
                            local VirtualInputManager = game:GetService("VirtualInputManager")
                            VirtualInputManager:SendKeyEvent(true, "Z", false, game)
                            task.wait(0.1)
                            VirtualInputManager:SendKeyEvent(true, "X", false, game)
                        end
                    end
                end
            end)
        end
    end
end)

-- Fast Attack Logic (Core giữ nguyên, đã tối ưu vị trí đặt biến)
task.spawn(function()
    local function SafeWaitForChild(parent, childName)
        local success, result = pcall(function() return parent:WaitForChild(childName) end)
        return result
    end

    local function WaitChilds(path, ...)
        local last = path
        for _, child in {...} do
            if not last then break end
            if string.find(child, "/") then
                for split in string.gmatch(child, "[^/]+") do
                    last = last:FindFirstChild(split) or SafeWaitForChild(last, split)
                end
            else
                last = last:FindFirstChild(child) or SafeWaitForChild(last, child)
            end
        end
        return last
    end

    local Net = WaitChilds(ReplicatedStorage, "Modules", "Net")
    local RegisterAttack = WaitChilds(Net, "RE/RegisterAttack")
    local RegisterHit = WaitChilds(Net, "RE/RegisterHit")

    if not RegisterAttack or not RegisterHit and Net then
        RegisterAttack = Net:FindFirstChild("RegisterAttack")
        RegisterHit = Net:FindFirstChild("RegisterHit")
    end

    local FastAttack = { Distance = 60 }

    local function IsAlive(character)
        return character and character:FindFirstChild("Humanoid") and character.Humanoid.Health > 0
    end

    local function ProcessEnemies(OthersEnemies, Folder)
        local BasePart = nil
        if not Folder then return end
        for _, Enemy in pairs(Folder:GetChildren()) do
            local Head = Enemy:FindFirstChild("Head") or Enemy:FindFirstChild("HumanoidRootPart")
            if Head and IsAlive(Enemy) then
                if Player:DistanceFromCharacter(Head.Position) < FastAttack.Distance then
                    if Enemy ~= Player.Character then
                        table.insert(OthersEnemies, { Enemy, Head })
                        BasePart = Head
                    end
                end
            end
        end
        return BasePart
    end

    function FastAttack:Attack(BasePart, OthersEnemies)
        if not BasePart or #OthersEnemies == 0 then return end
        if RegisterAttack and RegisterHit then
            RegisterAttack:FireServer(0)
            RegisterHit:FireServer(BasePart, OthersEnemies)
        end
    end

    function FastAttack:AttackNearest()
        local OthersEnemies = {}
        local Enemies = workspace:FindFirstChild("Enemies")
        local Characters = workspace:FindFirstChild("Characters")
        
        local Part1 = ProcessEnemies(OthersEnemies, Enemies)
        local Part2 = ProcessEnemies(OthersEnemies, Characters)
        
        if #OthersEnemies > 0 then
            self:Attack(Part1 or Part2, OthersEnemies)
        end
    end

    while task.wait() do
        if _G.FastAttack then
            pcall(function()
                local Character = Player.Character
                if IsAlive(Character) then
                    local Equipped = Character:FindFirstChildOfClass("Tool")
                    if Equipped and Equipped.ToolTip ~= "Gun" then
                        FastAttack:AttackNearest()
                    end
                end
            end)
        end
    end
end)

OrionLib:Init()
