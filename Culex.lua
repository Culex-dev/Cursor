--[[
	CULEX UTILITY
	Fitur: WalkSpeed, Infinite Jump, FlyJump, Fly, Fling,
	       Teleport, Spectate, ESP, Fullbright, Day, Night, No Fog
	Logika fitur diadaptasi dari Infinite Yield.
]]

if not game:IsLoaded() then game.Loaded:Wait() end

local cloneref = cloneref or function(x) return x end
local function svc(n) return cloneref(game:GetService(n)) end

local Players   = svc("Players")
local UIS       = svc("UserInputService")
local RS        = svc("RunService")
local Lighting  = svc("Lighting")
local Workspace = svc("Workspace")
local TweenService = svc("TweenService")
local CoreGui   = svc("CoreGui")
local LP        = Players.LocalPlayer

-- Cegah tabrakan dengan eksekusi sebelumnya
local genv = (getgenv and getgenv()) or _G
if genv.CULEX_UTIL_CLEANUP then pcall(genv.CULEX_UTIL_CLEANUP) end

local conns = {}
local function track(c) conns[#conns + 1] = c return c end

----------------------------------------------------------------
-- Helper karakter
----------------------------------------------------------------
local function char() return LP.Character end
local function hum()
	local c = char()
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function root(c)
	c = c or char()
	return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso"))
end

----------------------------------------------------------------
-- GUI dasar
----------------------------------------------------------------
local ACC   = Color3.fromRGB(56, 132, 255)
local BG    = Color3.fromRGB(8, 10, 16)
local TOP   = Color3.fromRGB(14, 18, 28)
local PANEL = Color3.fromRGB(20, 24, 34)
local TXT   = Color3.fromRGB(230, 236, 248)
local MUT   = Color3.fromRGB(130, 142, 165)
local OFFC  = Color3.fromRGB(50, 56, 72)
local FONT  = Enum.Font.GothamMedium
local FONTB = Enum.Font.GothamBold

local function mk(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end
local function corner(p, r) mk("UICorner", {CornerRadius = UDim.new(0, r or 6)}, p) end

local gui = mk("ScreenGui", {
	Name = "CulexUtility", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
local okParent = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not okParent or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local espFolder = mk("Folder", {Name = "CulexESP"}, gui)

-- Drag (mouse & sentuh). Mengembalikan fungsi untuk cek apakah barusan di-drag.
local function makeDraggable(handle, target)
	local dragging, startPos, startInput, moved = false, nil, nil, 0
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true; moved = 0
			startPos = target.Position; startInput = i.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startInput
			moved = math.max(moved, math.abs(d.X) + math.abs(d.Y))
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	return function() return moved > 8 end
end

----------------------------------------------------------------
-- Jendela utama
----------------------------------------------------------------
local Main = mk("Frame", {
	Size = UDim2.fromOffset(330, 220), Position = UDim2.new(0.5, -165, 0.5, -110),
	BackgroundColor3 = BG, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(Main, 8)
mk("UIStroke", {Color = ACC, Transparency = 0.5, Thickness = 1}, Main)

local Top = mk("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = TOP, BorderSizePixel = 0}, Main)
local logo = mk("TextLabel", {
	Size = UDim2.fromOffset(22, 22), Position = UDim2.fromOffset(6, 4), BackgroundColor3 = ACC,
	Text = "C", TextColor3 = Color3.new(1, 1, 1), Font = FONTB, TextSize = 14,
}, Top)
corner(logo, 11)
mk("TextLabel", {
	Size = UDim2.new(0, 120, 1, 0), Position = UDim2.fromOffset(34, 0), BackgroundTransparency = 1,
	Text = "CULEX", TextColor3 = ACC, Font = FONTB, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)

local function topBtn(text, xFromRight)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(26, 22), Position = UDim2.new(1, xFromRight, 0, 4),
		BackgroundColor3 = PANEL, Text = text, TextColor3 = TXT, Font = FONTB, TextSize = 13, AutoButtonColor = true,
	}, Top)
	corner(b, 5)
	return b
end
local btnMin   = topBtn("–", -62)
local btnClose = topBtn("X", -32)
makeDraggable(Top, Main)

-- Tombol bulat kecil untuk buka/tutup menu
local Bubble = mk("TextButton", {
	Size = UDim2.fromOffset(36, 36), Position = UDim2.new(0, 10, 0, 70), BackgroundColor3 = ACC,
	Text = "C", TextColor3 = Color3.new(1, 1, 1), Font = FONTB, TextSize = 18, Visible = false, AutoButtonColor = false,
}, gui)
corner(Bubble, 18)
local bubbleDragged = makeDraggable(Bubble, Bubble)
Bubble.Activated:Connect(function()
	if bubbleDragged() then return end
	Main.Visible = true; Bubble.Visible = false
end)
btnMin.Activated:Connect(function() Main.Visible = false; Bubble.Visible = true end)

local Body = mk("Frame", {Size = UDim2.new(1, 0, 1, -30), Position = UDim2.fromOffset(0, 30), BackgroundTransparency = 1}, Main)
local Side = mk("Frame", {Size = UDim2.new(0, 78, 1, 0), BackgroundColor3 = TOP, BorderSizePixel = 0}, Body)
mk("UIListLayout", {Padding = UDim.new(0, 4)}, Side)
mk("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5)}, Side)
local Content = mk("Frame", {Size = UDim2.new(1, -84, 1, -6), Position = UDim2.fromOffset(82, 3), BackgroundTransparency = 1}, Body)

local pages, tabBtns = {}, {}
local function showTab(name)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, b in pairs(tabBtns) do
		b.TextColor3 = (n == name) and ACC or MUT
		b.BackgroundTransparency = (n == name) and 0 or 1
	end
end
local function newPage(name)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = PANEL, BackgroundTransparency = 1,
		Text = "| " .. name, TextColor3 = MUT, Font = FONTB, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
	}, Side)
	corner(b, 5)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 6)}, b)
	local p = mk("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, Content)
	mk("UIListLayout", {Padding = UDim.new(0, 5)}, p)
	pages[name] = p; tabBtns[name] = b
	b.Activated:Connect(function() showTab(name) end)
	return p
end

-- Komponen
local function row(page, h)
	local f = mk("Frame", {Size = UDim2.new(1, -6, 0, h or 32), BackgroundColor3 = PANEL, BorderSizePixel = 0}, page)
	corner(f, 6)
	return f
end
local function label(parent, text, w)
	return mk("TextLabel", {
		Size = UDim2.new(w or 1, -10, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
		Text = text, TextColor3 = TXT, Font = FONT, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
end
local function toggle(page, text, cb)
	local f = row(page)
	label(f, text, 0.7)
	local sw = mk("TextButton", {
		Size = UDim2.fromOffset(38, 18), Position = UDim2.new(1, -46, 0.5, -9), BackgroundColor3 = OFFC,
		Text = "", AutoButtonColor = false,
	}, f)
	corner(sw, 9)
	local knob = mk("Frame", {Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = TXT}, sw)
	corner(knob, 7)
	local state = false
	local api = {}
	function api.Set(v, silent)
		state = v
		TweenService:Create(sw, TweenInfo.new(0.12), {BackgroundColor3 = v and ACC or OFFC}):Play()
		TweenService:Create(knob, TweenInfo.new(0.12), {Position = v and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)}):Play()
		if not silent then cb(v) end
	end
	sw.Activated:Connect(function() api.Set(not state) end)
	return api
end
local function numInput(page, text, default, cb)
	local f = row(page)
	label(f, text, 0.6)
	local tb = mk("TextBox", {
		Size = UDim2.fromOffset(64, 22), Position = UDim2.new(1, -72, 0.5, -11), BackgroundColor3 = BG,
		Text = tostring(default), TextColor3 = TXT, Font = FONT, TextSize = 12, ClearTextOnFocus = false,
	}, f)
	corner(tb, 5)
	tb.FocusLost:Connect(function()
		local n = tonumber(tb.Text)
		if n then cb(n) else tb.Text = tostring(default) end
	end)
	return tb
end
local function button(page, text, cb)
	local b = mk("TextButton", {
		Size = UDim2.new(1, -6, 0, 30), BackgroundColor3 = PANEL, Text = text, TextColor3 = TXT,
		Font = FONT, TextSize = 12, AutoButtonColor = true,
	}, page)
	corner(b, 6)
	b.Activated:Connect(cb)
	return b
end

----------------------------------------------------------------
-- FITUR: WalkSpeed
----------------------------------------------------------------
local wsOn, wsValue, wsOrig = false, 50, 16
track(RS.Heartbeat:Connect(function()
	if wsOn then
		local h = hum()
		if h and h.WalkSpeed ~= wsValue then h.WalkSpeed = wsValue end
	end
end))

----------------------------------------------------------------
-- FITUR: Infinite Jump & FlyJump
----------------------------------------------------------------
local ijOn, fjOn, fjPower = false, false, 55
track(UIS.JumpRequest:Connect(function()
	if ijOn then
		local h = hum()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))
track(RS.Heartbeat:Connect(function()
	if fjOn then
		local h, r = hum(), root()
		if h and r and (h.Jump or UIS:IsKeyDown(Enum.KeyCode.Space)) then
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, fjPower, v.Z)
		end
	end
end))

----------------------------------------------------------------
-- FITUR: Fly
----------------------------------------------------------------
local flyOn, flySpeed, flyUp, flyDown = false, 60, false, false
local flyBV, flyBG, flyConn

local FlyPad = mk("Frame", {
	Size = UDim2.fromOffset(52, 110), Position = UDim2.new(1, -66, 0.5, -55), BackgroundTransparency = 1, Visible = false,
}, gui)
local function padBtn(text, y, onDown)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(0, y), BackgroundColor3 = BG,
		BackgroundTransparency = 0.25, Text = text, TextColor3 = ACC, Font = FONTB, TextSize = 20, AutoButtonColor = false,
	}, FlyPad)
	corner(b, 26)
	mk("UIStroke", {Color = ACC, Transparency = 0.4}, b)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then onDown(true) end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then onDown(false) end
	end)
end
padBtn("▲", 0, function(v) flyUp = v end)
padBtn("▼", 58, function(v) flyDown = v end)

local function stopFly()
	if flyConn then flyConn:Disconnect() flyConn = nil end
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyBG then flyBG:Destroy() flyBG = nil end
	flyUp, flyDown = false, false
	local h = hum()
	if h then h.PlatformStand = false end
end
local function startFly()
	stopFly()
	local r, h = root(), hum()
	if not (r and h) then return end
	flyBV = mk("BodyVelocity", {MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero}, r)
	flyBG = mk("BodyGyro", {MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, CFrame = r.CFrame}, r)
	h.PlatformStand = true
	flyConn = RS.RenderStepped:Connect(function()
		local rr, hh, cam = root(), hum(), Workspace.CurrentCamera
		if not (rr and hh and cam and flyBV and flyBV.Parent) then return end
		local mv = cam.CFrame:VectorToObjectSpace(hh.MoveDirection)
		local dir = cam.CFrame.LookVector * (-mv.Z) + cam.CFrame.RightVector * mv.X
		local up = (flyUp and 1 or 0) - (flyDown and 1 or 0)
		if UIS:IsKeyDown(Enum.KeyCode.E) then up = up + 1 end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then up = up - 1 end
		dir = dir + Vector3.new(0, up, 0)
		if dir.Magnitude > 1 then dir = dir.Unit end
		flyBV.Velocity = dir * flySpeed
		flyBG.CFrame = cam.CFrame
	end)
end

----------------------------------------------------------------
-- FITUR: Fling
----------------------------------------------------------------
local flingOn, flingBAV, flingNoclip = false, nil, nil
local function stopFling()
	flingOn = false
	if flingNoclip then flingNoclip:Disconnect() flingNoclip = nil end
	if flingBAV then flingBAV:Destroy() flingBAV = nil end
	local c = char()
	if c then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CustomPhysicalProperties = nil
				p.Massless = false
				p.AssemblyLinearVelocity = Vector3.zero
				p.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end
end
local function startFling()
	stopFling()
	local c, r = char(), root()
	if not (c and r) then return end
	flingOn = true
	for _, p in ipairs(c:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0.5)
			p.Massless = true
		end
	end
	flingNoclip = RS.Stepped:Connect(function()
		local cc = char()
		if cc then
			for _, p in ipairs(cc:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end
	end)
	local bav = mk("BodyAngularVelocity", {
		MaxTorque = Vector3.new(0, math.huge, 0), P = math.huge, AngularVelocity = Vector3.new(0, 99999, 0),
	}, r)
	flingBAV = bav
	task.spawn(function()
		while flingOn and bav.Parent do
			bav.AngularVelocity = Vector3.new(0, 99999, 0)
			task.wait(0.2)
			bav.AngularVelocity = Vector3.zero
			task.wait(0.1)
		end
	end)
end

-- Aktifkan ulang fly/fling setelah respawn
track(LP.CharacterAdded:Connect(function()
	task.wait(1)
	if flyOn then startFly() end
	if flingOn then startFling() end
end))

----------------------------------------------------------------
-- FITUR: Spectate & Teleport
----------------------------------------------------------------
local specTarget, specLabel
local function setSpecText()
	if specLabel then specLabel.Text = specTarget and ("Spectate: " .. specTarget.DisplayName) or "Spectate: mati" end
end
local function stopSpectate()
	specTarget = nil
	local cam, h = Workspace.CurrentCamera, hum()
	if cam and h then cam.CameraSubject = h end
	setSpecText()
end
local function spectate(p)
	specTarget = p
	setSpecText()
end
track(RS.RenderStepped:Connect(function()
	if specTarget then
		local c = specTarget.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local cam = Workspace.CurrentCamera
		if h and cam and cam.CameraSubject ~= h then cam.CameraSubject = h end
	end
end))

local function teleportTo(p)
	local r, tr = root(), root(p.Character)
	if r and tr then r.CFrame = tr.CFrame * CFrame.new(0, 0, 3) end
end

----------------------------------------------------------------
-- FITUR: ESP
----------------------------------------------------------------
local espOn, espObjs = false, {}
local function clearEsp(p)
	local o = espObjs[p]
	if o then
		o.hl:Destroy(); o.bb:Destroy()
		espObjs[p] = nil
	end
end
local function makeEsp(p)
	clearEsp(p)
	local c = p.Character
	if p == LP or not c then return end
	local head = c:FindFirstChild("Head") or root(c)
	if not head then return end
	local hl = mk("Highlight", {
		Adornee = c, FillColor = ACC, FillTransparency = 0.6, OutlineColor = Color3.new(1, 1, 1),
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, espFolder)
	local bb = mk("BillboardGui", {
		Adornee = head, Size = UDim2.fromOffset(140, 22), StudsOffset = Vector3.new(0, 2.5, 0), AlwaysOnTop = true,
	}, espFolder)
	local t = mk("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = p.DisplayName, TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3, Font = FONTB, TextSize = 13,
	}, bb)
	espObjs[p] = {hl = hl, bb = bb, t = t, char = c}
end
local function clearAllEsp() for p in pairs(espObjs) do clearEsp(p) end end

local espTick = 0
track(RS.Heartbeat:Connect(function(dt)
	if not espOn then return end
	espTick = espTick + dt
	if espTick < 0.3 then return end
	espTick = 0
	local myRoot = root()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local o = espObjs[p]
			if (not o) or o.char ~= p.Character then makeEsp(p) o = espObjs[p] end
			if o and myRoot then
				local tr = root(p.Character)
				if tr then
					o.t.Text = p.DisplayName .. " [" .. math.floor((myRoot.Position - tr.Position).Magnitude) .. "m]"
				end
			end
		end
	end
end))
track(Players.PlayerRemoving:Connect(function(p)
	clearEsp(p)
	if specTarget == p then stopSpectate() end
end))

----------------------------------------------------------------
-- FITUR: Fullbright, No Fog, Day, Night
----------------------------------------------------------------
local fbOn, nfOn = false, false
local fbOld, nfOld = nil, nil

local function saveFB()
	fbOld = {
		Brightness = Lighting.Brightness, GlobalShadows = Lighting.GlobalShadows,
		OutdoorAmbient = Lighting.OutdoorAmbient, Ambient = Lighting.Ambient,
	}
end
local function restoreFB()
	if fbOld then for k, v in pairs(fbOld) do pcall(function() Lighting[k] = v end) end end
end
local function saveNF()
	nfOld = {FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart, atm = {}}
	for _, v in ipairs(Lighting:GetDescendants()) do
		if v:IsA("Atmosphere") then nfOld.atm[v] = {Density = v.Density, Haze = v.Haze} end
	end
end
local function restoreNF()
	if not nfOld then return end
	Lighting.FogEnd, Lighting.FogStart = nfOld.FogEnd, nfOld.FogStart
	for a, s in pairs(nfOld.atm) do
		if a.Parent then a.Density, a.Haze = s.Density, s.Haze end
	end
end
track(RS.Heartbeat:Connect(function()
	if fbOn then
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
		Lighting.Ambient = Color3.fromRGB(128, 128, 128)
	end
	if nfOn then
		Lighting.FogEnd = 100000
		for _, v in ipairs(Lighting:GetDescendants()) do
			if v:IsA("Atmosphere") then v.Density = 0 v.Haze = 0 end
		end
	end
end))

----------------------------------------------------------------
-- Isi halaman
----------------------------------------------------------------
local pPlayer   = newPage("Player")
local pTeleport = newPage("Teleport")
local pVisual   = newPage("Visual")

-- Player
toggle(pPlayer, "WalkSpeed", function(v)
	wsOn = v
	local h = hum()
	if v then wsOrig = (h and h.WalkSpeed) or 16 elseif h then h.WalkSpeed = wsOrig end
end)
numInput(pPlayer, "Speed", wsValue, function(n) wsValue = math.clamp(n, 0, 500) end)
toggle(pPlayer, "Infinite Jump", function(v) ijOn = v end)
toggle(pPlayer, "FlyJump (tahan lompat)", function(v) fjOn = v end)
numInput(pPlayer, "Power FlyJump", fjPower, function(n) fjPower = math.clamp(n, 10, 300) end)
toggle(pPlayer, "Fly", function(v)
	flyOn = v
	FlyPad.Visible = v
	if v then startFly() else stopFly() end
end)
numInput(pPlayer, "Speed Fly", flySpeed, function(n) flySpeed = math.clamp(n, 1, 500) end)
toggle(pPlayer, "Fling", function(v)
	if v then startFling() else stopFling() end
end)

-- Teleport + Spectate
specLabel = mk("TextLabel", {
	Size = UDim2.new(1, -6, 0, 20), BackgroundTransparency = 1, Text = "Spectate: mati", TextColor3 = MUT,
	Font = FONT, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, pTeleport)
button(pTeleport, "Stop Spectate", stopSpectate)

local savedCF
button(pTeleport, "Simpan Posisi", function()
	local r = root()
	if r then savedCF = r.CFrame end
end)
button(pTeleport, "TP ke Posisi Tersimpan", function()
	local r = root()
	if r and savedCF then r.CFrame = savedCF end
end)

local search = mk("TextBox", {
	Size = UDim2.new(1, -6, 0, 28), BackgroundColor3 = PANEL, Text = "", PlaceholderText = "Cari pemain...",
	PlaceholderColor3 = MUT, TextColor3 = TXT, Font = FONT, TextSize = 12, ClearTextOnFocus = false,
}, pTeleport)
corner(search, 6)
local listHolder = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, pTeleport)
mk("UIListLayout", {Padding = UDim.new(0, 4)}, listHolder)

local function refreshList()
	for _, c in ipairs(listHolder:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local q = string.lower(search.Text)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and (q == "" or string.find(string.lower(p.Name), q, 1, true) or string.find(string.lower(p.DisplayName), q, 1, true)) then
			local f = mk("Frame", {Size = UDim2.new(1, -6, 0, 30), BackgroundColor3 = PANEL, BorderSizePixel = 0}, listHolder)
			corner(f, 6)
			label(f, p.DisplayName, 0.55)
			local function small(txt, x, cb)
				local b = mk("TextButton", {
					Size = UDim2.fromOffset(40, 22), Position = UDim2.new(1, x, 0.5, -11), BackgroundColor3 = OFFC,
					Text = txt, TextColor3 = TXT, Font = FONTB, TextSize = 11,
				}, f)
				corner(b, 5)
				b.Activated:Connect(cb)
			end
			small("TP", -88, function() teleportTo(p) end)
			small("View", -44, function() spectate(p) end)
		end
	end
end
search:GetPropertyChangedSignal("Text"):Connect(refreshList)
track(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshList() end))
track(Players.PlayerRemoving:Connect(function() task.defer(refreshList) end))
refreshList()

-- Visual
toggle(pVisual, "ESP", function(v)
	espOn = v
	if not v then clearAllEsp() end
end)
toggle(pVisual, "Fullbright", function(v)
	if v then saveFB() else restoreFB() end
	fbOn = v
end)
toggle(pVisual, "No Fog", function(v)
	if v then saveNF() else restoreNF() end
	nfOn = v
end)
button(pVisual, "Day", function() Lighting.ClockTime = 14 end)
button(pVisual, "Night", function() Lighting.ClockTime = 0 end)

----------------------------------------------------------------
-- Tutup & cleanup
----------------------------------------------------------------
local function cleanup()
	local wasWs = wsOn
	wsOn, ijOn, fjOn, espOn = false, false, false, false
	if wasWs and hum() then pcall(function() hum().WalkSpeed = wsOrig end) end
	stopFly(); stopFling(); stopSpectate(); clearAllEsp()
	if fbOn then restoreFB() end
	if nfOn then restoreNF() end
	fbOn, nfOn = false, false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	if gui then gui:Destroy() end
	genv.CULEX_UTIL_CLEANUP = nil
end
genv.CULEX_UTIL_CLEANUP = cleanup
btnClose.Activated:Connect(cleanup)

showTab("Player")
