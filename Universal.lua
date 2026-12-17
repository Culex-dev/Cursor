-- CULEX v2 (LocalScript -> StarterPlayer > StarterPlayerScripts), untuk game milik sendiri
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local player = Players.LocalPlayer

local ADMINS = {} -- tambah UserId admin, contoh: {[123456] = true}
print("[CULEX] script jalan")
if not (RS:IsStudio() or player.UserId == game.CreatorId or ADMINS[player.UserId]) then
	warn("[CULEX] diblok: lu bukan pemilik game ini dan bukan di Studio. Tambah UserId lu ke ADMINS kalau ini game lu.")
	return
end

local BG, CARD = Color3.fromRGB(10, 12, 18), Color3.fromRGB(18, 22, 32)
local LINE, BLUE = Color3.fromRGB(45, 55, 75), Color3.fromRGB(30, 160, 255)
local WHITE, GREY = Color3.fromRGB(240, 244, 255), Color3.fromRGB(140, 148, 165)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o, r) make("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function text(class, t, size, pos, parent, color)
	return make(class, {Text = t, Size = size, Position = pos, BackgroundTransparency = 1, TextColor3 = color or WHITE,
		Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, parent)
end
local function body()
	local c = player.Character
	if not c then return end
	return c, c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
end

-- ===== WINDOW =====
local gui = make("ScreenGui", {Name = "Culex", ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))
local main = make("Frame", {Size = UDim2.fromOffset(520, 300), Position = UDim2.new(0.5, -260, 0.5, -150),
	BackgroundColor3 = BG, BackgroundTransparency = 0.05, ClipsDescendants = true}, gui)
round(main, 10)
make("UIStroke", {Color = LINE}, main)
local scale = make("UIScale", {}, main)
scale.Scale = math.min(1, (workspace.CurrentCamera.ViewportSize.Y - 40) / 300)
local header = text("TextLabel", "   CULEX  v2.0", UDim2.new(1, 0, 0, 36), UDim2.new(), main, BLUE)
header.Active = true
local side = make("ScrollingFrame", {Size = UDim2.new(0, 140, 1, -36), Position = UDim2.fromOffset(0, 36),
	BackgroundColor3 = CARD, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y}, main)
make("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, side)

local mini = make("TextButton", {Text = "C", Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 16, 0.4, 0),
	BackgroundColor3 = BG, TextColor3 = BLUE, Font = Enum.Font.GothamBlack, TextSize = 22, Visible = false}, gui)
round(mini, 12)
local function show(v) main.Visible = v mini.Visible = not v end
local hide = text("TextButton", "—", UDim2.fromOffset(36, 36), UDim2.new(1, -40, 0, 0), main, GREY)
hide.Activated:Connect(function() show(false) end)
mini.Activated:Connect(function() show(true) end)

local dragStart, startPos
header.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragStart, startPos = i.Position, main.Position
		i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then dragStart = nil end
		end)
	end
end)
UIS.InputChanged:Connect(function(i)
	if dragStart and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = startPos + UDim2.fromOffset(d.X, d.Y)
	end
end)

-- ===== KOMPONEN =====
local pages, order = {}, 0
local function nextOrder() order += 1 return order end
local function page(name)
	local p = make("ScrollingFrame", {Size = UDim2.new(1, -156, 1, -44), Position = UDim2.fromOffset(148, 40),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, Visible = false,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, main)
	make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, p)
	local tab = text("TextButton", "  " .. name, UDim2.new(1, 0, 0, 32), UDim2.new(), side)
	tab.LayoutOrder = nextOrder()
	local function open()
		for _, v in ipairs(pages) do v.p.Visible = false v.tab.TextColor3 = WHITE end
		p.Visible = true
		tab.TextColor3 = BLUE
	end
	tab.Activated:Connect(open)
	table.insert(pages, {p = p, tab = tab, open = open})
	return p
end
local function card(parent, h)
	local f = make("Frame", {Size = UDim2.new(1, -8, 0, h or 38), BackgroundColor3 = CARD, LayoutOrder = nextOrder()}, parent)
	round(f)
	make("UIStroke", {Color = LINE}, f)
	return f
end
local function button(parent, name, fn)
	local b = text("TextButton", "  " .. name, UDim2.fromScale(1, 1), UDim2.new(), card(parent))
	b.Activated:Connect(function() fn(b) end)
	return b
end
local function toggle(parent, name, fn)
	local f, on = card(parent), false
	text("TextLabel", "  " .. name, UDim2.fromScale(1, 1), UDim2.new(), f)
	local t = make("TextButton", {Text = "", Size = UDim2.fromOffset(42, 22), Position = UDim2.new(1, -52, 0.5, -11),
		BackgroundColor3 = LINE, AutoButtonColor = false}, f)
	round(t, 11)
	local knob = make("Frame", {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = WHITE}, t)
	round(knob, 9)
	local function set(v)
		on = v
		t.BackgroundColor3 = on and BLUE or LINE
		knob.Position = UDim2.fromOffset(on and 22 or 2, 2)
		fn(on)
	end
	t.Activated:Connect(function() set(not on) end)
	return set
end
local function stepper(parent, name, value, step, lo, hi, fn)
	local f = card(parent)
	local label = text("TextLabel", "", UDim2.new(1, -80, 1, 0), UDim2.new(), f)
	local function set(v)
		value = math.clamp(v, lo, hi)
		label.Text = "  " .. name .. " : " .. value
		fn(value)
	end
	for i, s in ipairs({"-", "+"}) do
		local b = make("TextButton", {Text = s, Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, -76 + (i - 1) * 36, 0.5, -13),
			BackgroundColor3 = LINE, TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 18}, f)
		round(b, 6)
		b.Activated:Connect(function() set(value + (i == 1 and -step or step)) end)
	end
	label.Text = "  " .. name .. " : " .. value
end

-- ===== SESSION =====
local info = page("Session User")
local infoText = text("TextLabel", "", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(8, 0), card(info, 110))
local joined, frames, last = os.clock(), 0, os.clock()

-- ===== PLAYER =====
local move = page("Player")
local speed, speedOn = 32, false
toggle(move, "WalkSpeed", function(v)
	speedOn = v
	local _, _, hum = body()
	if hum and not v then hum.WalkSpeed = game:GetService("StarterPlayer").CharacterWalkSpeed end
end)
stepper(move, "Kecepatan", speed, 8, 16, 200, function(v) speed = v end)
local noclip, changed = false, {}
toggle(move, "Noclip", function(v)
	noclip = v
	if not v then
		for part in pairs(changed) do part.CanCollide = true end
		table.clear(changed)
	end
end)
RS.Stepped:Connect(function()
	local c, _, hum = body()
	if hum and speedOn then hum.WalkSpeed = speed end
	if c and noclip then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then changed[p] = true p.CanCollide = false end
		end
	end
end)
local jump = false
toggle(move, "Infinite Jump", function(v) jump = v end)
UIS.JumpRequest:Connect(function()
	local _, _, hum = body()
	if jump and hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

-- ===== VISUAL =====
local visual = page("Visual")
local esp = false
local function updateEsp()
	local _, myRoot = body()
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p ~= player and p.Character
		local head = c and c:FindFirstChild("Head")
		if head then
			local tag, hl = head:FindFirstChild("CulexTag"), c:FindFirstChild("CulexHL")
			if esp then
				if not hl then
					make("Highlight", {Name = "CulexHL", FillColor = BLUE, FillTransparency = 0.7,
						DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, c)
				end
				if not tag then
					tag = make("BillboardGui", {Name = "CulexTag", AlwaysOnTop = true, Size = UDim2.fromOffset(220, 44),
						StudsOffset = Vector3.new(0, 2.5, 0)}, head)
					local l = text("TextLabel", "", UDim2.fromScale(1, 1), UDim2.new(), tag)
					l.TextXAlignment, l.TextStrokeTransparency = Enum.TextXAlignment.Center, 0.3
				end
				local root = c:FindFirstChild("HumanoidRootPart")
				local dist = (root and myRoot) and math.floor((root.Position - myRoot.Position).Magnitude) or 0
				tag:FindFirstChildOfClass("TextLabel").Text = `{p.DisplayName} (@{p.Name})\n{dist} studs`
			else
				if tag then tag:Destroy() end
				if hl then hl:Destroy() end
			end
		end
	end
end
toggle(visual, "ESP + Name/Username", function(v) esp = v updateEsp() end)
local saved
toggle(visual, "Full Bright", function(v)
	if v then
		saved = {Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
			GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient}
		Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd = 2, 14, 1e6
		Lighting.GlobalShadows, Lighting.Ambient = false, Color3.fromRGB(180, 180, 180)
	elseif saved then
		for k, val in pairs(saved) do Lighting[k] = val end
	end
end)

-- ===== SPECTATOR =====
local spec = page("Spectator")
local target, zoom = nil, 15
local minZ, maxZ = player.CameraMinZoomDistance, player.CameraMaxZoomDistance
local function setZoom(lo, hi)
	player.CameraMaxZoomDistance = math.max(hi, player.CameraMinZoomDistance)
	player.CameraMinZoomDistance = lo
	player.CameraMaxZoomDistance = hi
end
local status = text("TextLabel", "  Tidak spectate", UDim2.fromScale(1, 1), UDim2.new(), card(spec))
stepper(spec, "Jarak kamera", zoom, 5, 5, 100, function(v)
	zoom = v
	if target then setZoom(v, v) end
end)
local function stop()
	target = nil
	local _, _, hum = body()
	workspace.CurrentCamera.CameraSubject = hum
	setZoom(minZ, maxZ)
	status.Text = "  Tidak spectate"
end
button(spec, "Stop Spectate", stop)
local list = make("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundTransparency = 1, LayoutOrder = nextOrder() + 1000}, spec)
make("UIListLayout", {Padding = UDim.new(0, 6)}, list)
local function refresh()
	for _, o in ipairs(list:GetChildren()) do
		if o:IsA("Frame") then o:Destroy() end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			button(list, `{p.DisplayName} (@{p.Name})`, function()
				target = p
				setZoom(zoom, zoom)
			end)
		end
	end
end
Players.PlayerAdded:Connect(refresh)
Players.PlayerRemoving:Connect(function(p)
	if p == target then stop() end
	task.defer(refresh)
end)
refresh()

-- ===== LOOP =====
RS.RenderStepped:Connect(function()
	frames += 1
	if target then
		local c = target.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if hum then
			workspace.CurrentCamera.CameraSubject = hum
			local _, myRoot = body()
			local root = c:FindFirstChild("HumanoidRootPart")
			local d = (root and myRoot) and math.floor((root.Position - myRoot.Position).Magnitude) or 0
			status.Text = `  {target.DisplayName} : {d} studs dari lu`
		end
	end
	local now = os.clock()
	if now - last >= 1 then
		local t = math.floor(now - joined)
		infoText.Text = `Welcome, {player.DisplayName}\nAktif: {t // 60}m {t % 60}s\nFPS: {math.floor(frames / (now - last))}\n`
			.. `Memory: {math.floor(Stats:GetTotalMemoryUsageMb())} MB\nPlayers: {#Players:GetPlayers()} / {Players.MaxPlayers}`
		frames, last = 0, now
		if esp then updateEsp() end
	end
end)
pages[1].open()
