-- Hunter License Only (Priority Target Order + Auto Teleport Attack + Auto Promote)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GUI_NAME = "HunterLicensePriorityUI"

pcall(function()
	local old = PlayerGui:FindFirstChild(GUI_NAME)
	if old then old:Destroy() end
end)

local Enabled = true
local Running = true
local Paradise, HunterLicense = nil, nil
local LastTarget, LastAtk, LastClick, LastPromote = nil, 0, 0, 0
local Connections = {}

-- Default Hunter Island priority order (auto-merged with live catalog)
local PriorityList = {
	{ Key = "King of Ants", Diff = "Boss", Enabled = true },
	{ Key = "Ilomi", Diff = "Impossible", Enabled = true },
	{ Key = "Shizo", Diff = "Hard", Enabled = true },
	{ Key = "Kito", Diff = "Medium", Enabled = true },
	{ Key = "Biscoit", Diff = "Easy", Enabled = true },
}

-- ==========================================
-- UI Setup
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.Parent = PlayerGui

local Main = Instance.new("Frame")
Main.Size = UDim2.fromOffset(330, 415)
Main.Position = UDim2.new(0.5, -165, 0.5, -207)
Main.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
Main.BackgroundTransparency = 0.12
Main.BorderSizePixel = 0
Main.Parent = ScreenGui

local function corner(p, r)
	local u = Instance.new("UICorner")
	u.CornerRadius = UDim.new(0, r or 8)
	u.Parent = p
end

local function stroke(p, col, th)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.fromRGB(58, 68, 92)
	s.Thickness = th or 1
	s.Parent = p
end

corner(Main, 12)
stroke(Main, Color3.fromRGB(56, 189, 248), 1.8)

-- Drag UI
do
	local dragging, dStart, sPos
	table.insert(Connections, Main.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dStart, sPos = true, i.Position, Main.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end))
	table.insert(Connections, UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dStart
			Main.Position = UDim2.new(sPos.X.Scale, sPos.X.Offset + d.X, sPos.Y.Scale, sPos.Y.Offset + d.Y)
		end
	end))
end

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -46, 0, 28)
Title.Position = UDim2.fromOffset(12, 6)
Title.BackgroundTransparency = 1
Title.Font = Enum.Font.GothamBold
Title.Text = "Hunter License • Priority"
Title.TextColor3 = Color3.fromRGB(240, 244, 255)
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Main

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.fromOffset(24, 24)
CloseBtn.Position = UDim2.new(1, -32, 0, 8)
CloseBtn.BackgroundColor3 = Color3.fromRGB(220, 68, 82)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Text = "x"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.TextSize = 13
CloseBtn.Parent = Main
corner(CloseBtn, 6)

local InfoLabel = Instance.new("TextLabel")
InfoLabel.Size = UDim2.new(1, -24, 0, 68)
InfoLabel.Position = UDim2.fromOffset(12, 36)
InfoLabel.BackgroundColor3 = Color3.fromRGB(24, 27, 39)
InfoLabel.Font = Enum.Font.Gotham
InfoLabel.Text = "Loading Hunter License..."
InfoLabel.TextColor3 = Color3.fromRGB(215, 222, 240)
InfoLabel.TextSize = 11
InfoLabel.TextWrapped = true
InfoLabel.Parent = Main
corner(InfoLabel, 8)
stroke(InfoLabel)

local ListHeader = Instance.new("TextLabel")
ListHeader.Size = UDim2.new(1, -24, 0, 18)
ListHeader.Position = UDim2.fromOffset(12, 110)
ListHeader.BackgroundTransparency = 1
ListHeader.Font = Enum.Font.GothamBold
ListHeader.Text = "TARGET PRIORITY ORDER (#1 = Highest)"
ListHeader.TextColor3 = Color3.fromRGB(160, 170, 198)
ListHeader.TextSize = 10
ListHeader.TextXAlignment = Enum.TextXAlignment.Left
ListHeader.Parent = Main

local MobScroll = Instance.new("ScrollingFrame")
MobScroll.Size = UDim2.new(1, -24, 1, -206)
MobScroll.Position = UDim2.fromOffset(12, 130)
MobScroll.BackgroundColor3 = Color3.fromRGB(20, 23, 33)
MobScroll.BorderSizePixel = 0
MobScroll.ScrollBarThickness = 4
MobScroll.Parent = Main
corner(MobScroll, 8)
stroke(MobScroll)

local MobLayout = Instance.new("UIListLayout")
MobLayout.Padding = UDim.new(0, 5)
MobLayout.SortOrder = Enum.SortOrder.LayoutOrder
MobLayout.Parent = MobScroll

local MobPad = Instance.new("UIPadding")
MobPad.PaddingTop = UDim.new(0, 6)
MobPad.PaddingLeft = UDim.new(0, 6)
MobPad.PaddingRight = UDim.new(0, 6)
MobPad.Parent = MobScroll

MobLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	MobScroll.CanvasSize = UDim2.fromOffset(0, MobLayout.AbsoluteContentSize.Y + 12)
end)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -24, 0, 18)
StatusLabel.Position = UDim2.new(0, 12, 1, -66)
StatusLabel.BackgroundTransparency = 1
StatusLabel.ClipsDescendants = true
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.Text = "Initializing..."
StatusLabel.TextColor3 = Color3.fromRGB(245, 189, 60)
StatusLabel.TextSize = 11
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = Main

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -24, 0, 38)
ToggleBtn.Position = UDim2.new(0, 12, 1, -46)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 194, 114)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.Text = "HUNTER LICENSE: ON"
ToggleBtn.TextColor3 = Color3.new(1, 1, 1)
ToggleBtn.TextSize = 13
ToggleBtn.Parent = Main
corner(ToggleBtn, 8)

-- Render Priority Rows
local function renderPriorityList()
	for _, ch in ipairs(MobScroll:GetChildren()) do
		if ch:IsA("Frame") then ch:Destroy() end
	end

	for idx, item in ipairs(PriorityList) do
		local row = Instance.new("Frame")
		row.LayoutOrder = idx
		row.Size = UDim2.new(1, -4, 0, 32)
		row.BackgroundColor3 = Color3.fromRGB(30, 34, 49)
		row.Parent = MobScroll
		corner(row, 6)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -124, 1, 0)
		lbl.Position = UDim2.fromOffset(8, 0)
		lbl.BackgroundTransparency = 1
		lbl.ClipsDescendants = true
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = string.format("#%d %s (%s)", idx, item.Key, item.Diff or "")
		lbl.TextColor3 = item.Enabled and Color3.fromRGB(240, 244, 255) or Color3.fromRGB(130, 138, 160)
		lbl.TextSize = 11
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = row

		local upBtn = Instance.new("TextButton")
		upBtn.Size = UDim2.fromOffset(24, 22)
		upBtn.Position = UDim2.new(1, -112, 0.5, -11)
		upBtn.BackgroundColor3 = Color3.fromRGB(45, 51, 72)
		upBtn.Font = Enum.Font.GothamBold
		upBtn.Text = "^"
		upBtn.TextColor3 = Color3.new(1, 1, 1)
		upBtn.TextSize = 12
		upBtn.Parent = row
		corner(upBtn, 5)
		upBtn.MouseButton1Click:Connect(function()
			if idx > 1 then
				PriorityList[idx], PriorityList[idx - 1] = PriorityList[idx - 1], PriorityList[idx]
				renderPriorityList()
			end
		end)

		local dnBtn = Instance.new("TextButton")
		dnBtn.Size = UDim2.fromOffset(24, 22)
		dnBtn.Position = UDim2.new(1, -84, 0.5, -11)
		dnBtn.BackgroundColor3 = Color3.fromRGB(45, 51, 72)
		dnBtn.Font = Enum.Font.GothamBold
		dnBtn.Text = "v"
		dnBtn.TextColor3 = Color3.new(1, 1, 1)
		dnBtn.TextSize = 11
		dnBtn.Parent = row
		corner(dnBtn, 5)
		dnBtn.MouseButton1Click:Connect(function()
			if idx < #PriorityList then
				PriorityList[idx], PriorityList[idx + 1] = PriorityList[idx + 1], PriorityList[idx]
				renderPriorityList()
			end
		end)

		local enBtn = Instance.new("TextButton")
		enBtn.Size = UDim2.fromOffset(48, 22)
		enBtn.Position = UDim2.new(1, -54, 0.5, -11)
		enBtn.BackgroundColor3 = item.Enabled and Color3.fromRGB(46, 194, 114) or Color3.fromRGB(70, 75, 95)
		enBtn.Font = Enum.Font.GothamBold
		enBtn.Text = item.Enabled and "ON" or "OFF"
		enBtn.TextColor3 = Color3.new(1, 1, 1)
		enBtn.TextSize = 10
		enBtn.Parent = row
		corner(enBtn, 5)
		enBtn.MouseButton1Click:Connect(function()
			item.Enabled = not item.Enabled
			renderPriorityList()
		end)
	end
end
renderPriorityList()

local function updateBtn()
	ToggleBtn.Text = Enabled and "HUNTER LICENSE: ON" or "HUNTER LICENSE: OFF"
	ToggleBtn.BackgroundColor3 = Enabled and Color3.fromRGB(46, 194, 114) or Color3.fromRGB(220, 68, 82)
end

ToggleBtn.MouseButton1Click:Connect(function()
	Enabled = not Enabled
	updateBtn()
	if not Enabled then
		StatusLabel.Text = "Paused"
		StatusLabel.TextColor3 = Color3.fromRGB(165, 175, 200)
	end
end)

CloseBtn.MouseButton1Click:Connect(function()
	Enabled = false
	Running = false
	for _, cn in ipairs(Connections) do
		if cn.Connected then cn:Disconnect() end
	end
	ScreenGui:Destroy()
end)

-- ==========================================
-- Hunter License & Priority Combat Logic
-- ==========================================
local function formatNum(n)
	n = tonumber(n) or 0
	if n >= 1e12 then return string.format("%.2fT", n / 1e12)
	elseif n >= 1e9 then return string.format("%.2fB", n / 1e9)
	elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
	elseif n >= 1e3 then return string.format("%.1fK", n / 1e3) end
	return tostring(math.floor(n))
end

local function isValidEnemy(p)
	return p and p.Parent and p:IsA("BasePart") and p:GetAttribute("ID") ~= nil
		and not p:GetAttribute("Died") and not p:GetAttribute("Barrier")
end

local function matchesMobKey(enemyPart, key)
	local nm = tostring(enemyPart:GetAttribute("Name") or "")
	local id = tostring(enemyPart:GetAttribute("ID") or "")
	return nm == key or id == key or enemyPart.Name == key
end

local function findPriorityTarget()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hum or hum.Health <= 0 then return nil end

	local srv = workspace:FindFirstChild("Server")
	local enemies = srv and srv:FindFirstChild("Enemies")
	local folder = enemies and enemies:FindFirstChild("Hunter Island")
	if not folder then return nil end

	local aliveEnemies = {}
	for _, e in ipairs(folder:GetChildren()) do
		if isValidEnemy(e) then
			table.insert(aliveEnemies, e)
		end
	end
	if #aliveEnemies == 0 then return nil end

	-- ไล่เช็กตามลำดับ #1 ลงมา: เจอตัวที่เปิดไว้และเกิดอยู่ ให้เลือกตัวที่ใกล้ที่สุดของชนิดนั้นทันที
	for _, item in ipairs(PriorityList) do
		if item.Enabled then
			local best, bestDist = nil, math.huge
			for _, e in ipairs(aliveEnemies) do
				if matchesMobKey(e, item.Key) then
					local d = (e.Position - hrp.Position).Magnitude
					if d < bestDist then
						best, bestDist = e, d
					end
				end
			end
			if best then
				return best
			end
		end
	end

	return nil
end

local function tpAndAttack(target)
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not isValidEnemy(target) then return end

	if (hrp.Position - target.Position).Magnitude > 8 then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.lookAt(target.Position + Vector3.new(0, 2, 5), target.Position)
	end

	if target ~= LastTarget then
		LastTarget = target
		LastAtk = 0
	end

	local now = os.clock()
	if now - LastAtk >= 0.35 then
		local srv = workspace:FindFirstChild("Server")
		local sh = srv and srv:FindFirstChild("Shadows")
		local mySh = sh and sh:FindFirstChild(tostring(LocalPlayer.UserId))
		if mySh then
			local cls = target:GetAttribute("Class")
			local sent = false
			for _, s in ipairs(mySh:GetChildren()) do
				local tv = s:FindFirstChild("Target_Enemy")
				if tv and tv.Value ~= target then
					Paradise.Bridge:FireServer("Shadows", "Attack", "Attack", cls, target, s.Name)
					sent = true
				end
			end
			if sent then LastAtk = now end
		end
	end

	if now - LastClick >= 0.12 then
		LastClick = now
		Paradise.Bridge:FireServer("Shadows", "Attack", "Click")
	end
end

-- Sync live catalog enemies & run main loop
task.spawn(function()
	local ok1, p1 = pcall(function()
		return require(LocalPlayer:WaitForChild("PlayerScripts", 8):WaitForChild("Paradise_Client", 8))
	end)
	if ok1 then Paradise = p1 end

	local ok2, p2 = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Shared", 8):WaitForChild("Hunter_License", 8))
	end)
	if ok2 then HunterLicense = p2 end

	-- Merge any additional mobs from ReplicatedStorage.Shared.Enemies["Hunter Island"]
	pcall(function()
		local sh = ReplicatedStorage:FindFirstChild("Shared")
		local en = sh and sh:FindFirstChild("Enemies")
		local hi = en and en:FindFirstChild("Hunter Island")
		if hi and hi:IsA("ModuleScript") then
			local tbl = require(hi)
			if type(tbl) == "table" then
				local seen = {}
				for _, item in ipairs(PriorityList) do seen[item.Key] = true end
				for k, v in pairs(tbl) do
					local name = (type(v) == "table" and v.Name) or tostring(k)
					local diff = (type(v) == "table" and v.Difficult) or ""
					if not seen[name] then
						table.insert(PriorityList, { Key = name, Diff = diff, Enabled = true })
						seen[name] = true
					end
				end
				renderPriorityList()
			end
		end
	end)

	if not Paradise or not HunterLicense then
		StatusLabel.Text = "Failed to load Paradise_Client / Hunter_License"
		StatusLabel.TextColor3 = Color3.fromRGB(220, 68, 82)
		return
	end

	while Running and ScreenGui.Parent do
		local ok, err = pcall(function()
			local data = Paradise.Data
			if not data then
				StatusLabel.Text = "Waiting for player data..."
				return
			end

			local rankIdx, pr = HunterLicense:Get_State(data)
			local cur = HunterLicense.Ranks[rankIdx]
			local nxt = HunterLicense:Get_Next(data)
			local tk = HunterLicense:Get_Items(data)

			if not nxt then
				InfoLabel.Text = "Current: " .. tostring(cur.Name) .. "\nStatus: MAX RANK ACHIEVED!"
				StatusLabel.Text = "Completed!"
				StatusLabel.TextColor3 = Color3.fromRGB(46, 194, 114)
				Enabled = false
				updateBtn()
				return
			end

			InfoLabel.Text = string.format(
				"%s -> %s\nKills: %s/%s | Bosses: %s/%s\nDamage: %s/%s | Tickets: %s/%s",
				cur.Name, nxt.Name,
				formatNum(pr.Kills), formatNum(nxt.Kills),
				formatNum(pr.Bosses), formatNum(nxt.Bosses),
				formatNum(pr.Damage), formatNum(nxt.Damage),
				formatNum(tk), formatNum(nxt.Items)
			)

			if Enabled then
				if HunterLicense:Can_Promote(data) then
					if os.clock() - LastPromote >= 1.2 then
						LastPromote = os.clock()
						Paradise.Bridge:FireServer("General", "Hunter_License", "Promote")
						StatusLabel.Text = "Promoted -> " .. tostring(nxt.Name)
						StatusLabel.TextColor3 = Color3.fromRGB(46, 194, 114)
					end
					return
				end

				local target = findPriorityTarget()
				if target then
					tpAndAttack(target)
					StatusLabel.Text = "Attacking: " .. tostring(target:GetAttribute("Name") or target.Name)
					StatusLabel.TextColor3 = Color3.fromRGB(46, 194, 114)
				else
					StatusLabel.Text = "Waiting for selected targets..."
					StatusLabel.TextColor3 = Color3.fromRGB(245, 189, 60)
				end
			end
		end)

		if not ok then
			StatusLabel.Text = "Error: " .. tostring(err)
			StatusLabel.TextColor3 = Color3.fromRGB(220, 68, 82)
		end

		task.wait(0.08)
	end
end)
