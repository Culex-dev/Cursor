--[[
	CULEX UTILITY v1.0.0
	Fitur: WalkSpeed, Infinite Jump, Power Jump, Fly, Vehicle Fly, Fling, Noclip,
	       Teleport, Spectate, Simpan Posisi, ESP, Fullbright, Day, Night, No Fog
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
local Stats     = svc("Stats")
local MarketplaceService = svc("MarketplaceService")
local LP        = Players.LocalPlayer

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
-- Tema & helper UI
----------------------------------------------------------------
local ACC    = Color3.fromRGB(30, 144, 255)
local BG     = Color3.fromRGB(10, 10, 12)
local TOP    = Color3.fromRGB(13, 13, 16)
local CARD   = Color3.fromRGB(16, 16, 20)
local ROW    = Color3.fromRGB(11, 11, 14)
local LINE   = Color3.fromRGB(38, 38, 46)
local ACTIVE = Color3.fromRGB(30, 30, 37)
local TXT    = Color3.fromRGB(235, 238, 245)
local MUT    = Color3.fromRGB(140, 146, 160)
local OFFC   = Color3.fromRGB(60, 60, 70)
local FONT   = Enum.Font.GothamMedium
local FONTB  = Enum.Font.GothamBold

local function mk(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end
local function corner(p, r) mk("UICorner", {CornerRadius = UDim.new(0, r or 6)}, p) end

local gui = mk("ScreenGui", {
	Name = "CulexUtility", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
local okParent = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not okParent or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
local espFolder = mk("Folder", {Name = "CulexESP"}, gui)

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
-- FITUR: Infinite Jump & Power Jump
----------------------------------------------------------------
local ijOn = false
track(UIS.JumpRequest:Connect(function()
	if ijOn then
		local h = hum()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))

local pjOn, pjValue, pjOrig, pjOrigUse = false, 100, 50, true
track(RS.Heartbeat:Connect(function()
	if pjOn then
		local h = hum()
		if h then
			if not h.UseJumpPower then h.UseJumpPower = true end
			if h.JumpPower ~= pjValue then h.JumpPower = pjValue end
		end
	end
end))

----------------------------------------------------------------
-- FITUR: Fly
----------------------------------------------------------------
local flySpeed, flyUp, flyDown = 60, false, false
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
local flyOn, vfOn = false, false
local function updatePad() FlyPad.Visible = (flyOn or vfOn) end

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

----------------------------------------------------------------
-- FITUR: Vehicle Fly
----------------------------------------------------------------
local vfSpeed = 80
local vfBV, vfBG, vfPart, vfRot
local function stopVF()
	if vfBV then vfBV:Destroy() vfBV = nil end
	if vfBG then vfBG:Destroy() vfBG = nil end
	vfPart = nil
end
track(RS.RenderStepped:Connect(function()
	if not vfOn then return end
	local h, cam = hum(), Workspace.CurrentCamera
	local seat = h and h.SeatPart
	if not (seat and cam) then
		if vfPart then stopVF() end
		return
	end
	local part = seat.AssemblyRootPart or seat
	if part ~= vfPart or not (vfBV and vfBV.Parent) then
		stopVF()
		vfPart = part
		vfRot = part.CFrame.Rotation
		vfBV = mk("BodyVelocity", {MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero}, part)
		vfBG = mk("BodyGyro", {MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, CFrame = part.CFrame}, part)
	end
	local mv = cam.CFrame:VectorToObjectSpace(h.MoveDirection)
	if mv.Magnitude < 0.05 and seat:IsA("VehicleSeat") then
		mv = Vector3.new(seat.SteerFloat, 0, -seat.ThrottleFloat)
	end
	local dir = cam.CFrame.LookVector * (-mv.Z) + cam.CFrame.RightVector * mv.X
	local up = (flyUp and 1 or 0) - (flyDown and 1 or 0)
	if UIS:IsKeyDown(Enum.KeyCode.E) then up = up + 1 end
	if UIS:IsKeyDown(Enum.KeyCode.Q) then up = up - 1 end
	dir = dir + Vector3.new(0, up, 0)
	if dir.Magnitude > 1 then dir = dir.Unit end
	vfBV.Velocity = dir * vfSpeed
	vfBG.CFrame = CFrame.new(part.Position) * vfRot
end))

----------------------------------------------------------------
-- FITUR: Noclip
----------------------------------------------------------------
local npOn, npTouched = false, {}
track(RS.Stepped:Connect(function()
	if not npOn then return end
	local c = char()
	if c then
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") and p.CanCollide then
				p.CanCollide = false
				npTouched[p] = true
			end
		end
	end
end))
local function stopNoclip()
	npOn = false
	for p in pairs(npTouched) do
		if p.Parent then p.CanCollide = true end
	end
	npTouched = {}
end

track(LP.CharacterAdded:Connect(function()
	task.wait(1)
	if flyOn then startFly() end
	if flingOn then startFling() end
end))

----------------------------------------------------------------
-- FITUR: Spectator
----------------------------------------------------------------
local specTarget, specLabel
local function setSpecText()
	if specLabel then
		specLabel.Text = specTarget and ("Spectating: " .. specTarget.DisplayName) or "Tidak sedang spectate"
	end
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
local function cycleSpec(d)
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then t[#t + 1] = p end
	end
	if #t == 0 then return end
	local idx = 0
	for i, p in ipairs(t) do if p == specTarget then idx = i end end
	if idx == 0 then idx = (d > 0) and 1 or #t else idx = ((idx - 1 + d) % #t) + 1 end
	spectate(t[idx])
end
track(RS.RenderStepped:Connect(function()
	if specTarget then
		local c = specTarget.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local cam = Workspace.CurrentCamera
		if h and cam and cam.CameraSubject ~= h then cam.CameraSubject = h end
	end
end))

----------------------------------------------------------------
-- FITUR: Teleport
----------------------------------------------------------------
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
-- UI: jendela utama (gaya Chloe X)
----------------------------------------------------------------
local vp = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 400)
local winW = math.clamp(math.floor(vp.X * 0.66), 380, 560)
local winH = math.clamp(math.floor(vp.Y * 0.80), 230, 320)

local Main = mk("Frame", {
	Size = UDim2.fromOffset(winW, winH), Position = UDim2.new(0.5, -winW / 2, 0.5, -winH / 2),
	BackgroundColor3 = BG, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(Main, 10)
mk("UIStroke", {Color = LINE, Thickness = 1}, Main)

local Top = mk("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = TOP, BorderSizePixel = 0}, Main)
mk("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BorderSizePixel = 0}, Top)
mk("TextLabel", {
	Size = UDim2.fromOffset(70, 36), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1,
	Text = "CULEX", TextColor3 = ACC, Font = FONTB, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
mk("TextLabel", {
	Size = UDim2.fromOffset(60, 36), Position = UDim2.fromOffset(84, 2), BackgroundTransparency = 1,
	Text = "v1.0.0", TextColor3 = MUT, Font = FONTB, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
local btnMin = mk("TextButton", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -74, 0, 2), BackgroundTransparency = 1,
	Text = "—", TextColor3 = MUT, Font = FONTB, TextSize = 14,
}, Top)
local btnClose = mk("TextButton", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -38, 0, 2), BackgroundTransparency = 1,
	Text = "✕", TextColor3 = MUT, Font = FONTB, TextSize = 14,
}, Top)
makeDraggable(Top, Main)

-- Bulatan "C" saat menu diminimize
local Bubble = mk("TextButton", {
	Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 10, 0, 70), BackgroundColor3 = BG,
	Text = "C", TextColor3 = ACC, Font = FONTB, TextSize = 20, Visible = false, AutoButtonColor = false,
}, gui)
corner(Bubble, 20)
mk("UIStroke", {Color = ACC, Thickness = 2}, Bubble)
local bubbleDragged = makeDraggable(Bubble, Bubble)
Bubble.Activated:Connect(function()
	if bubbleDragged() then return end
	Main.Visible = true; Bubble.Visible = false
end)
btnMin.Activated:Connect(function() Main.Visible = false; Bubble.Visible = true end)

local Body = mk("Frame", {Size = UDim2.new(1, 0, 1, -36), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1}, Main)

-- Sidebar
local SIDE_W = 0.27
local Side = mk("Frame", {Size = UDim2.new(SIDE_W, 0, 1, 0), BackgroundColor3 = BG, BorderSizePixel = 0}, Body)
mk("Frame", {Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = LINE, BorderSizePixel = 0}, Side)

local searchBox = mk("TextBox", {
	Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = CARD,
	Text = "", PlaceholderText = "Search...", PlaceholderColor3 = MUT, TextColor3 = TXT,
	Font = FONT, TextSize = 13, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
}, Side)
corner(searchBox, 8)
mk("UIStroke", {Color = LINE}, searchBox)
mk("UIPadding", {PaddingLeft = UDim.new(0, 10)}, searchBox)

local SideScroll = mk("ScrollingFrame", {
	Size = UDim2.new(1, -2, 1, -96), Position = UDim2.fromOffset(0, 46), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 2, ScrollBarImageColor3 = ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Side)
mk("UIListLayout", {Padding = UDim.new(0, 2)}, SideScroll)
mk("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, SideScroll)

-- Profil di bawah sidebar
local Prof = mk("Frame", {Size = UDim2.new(1, -2, 0, 44), Position = UDim2.new(0, 0, 1, -44), BackgroundColor3 = BG, BorderSizePixel = 0}, Side)
mk("Frame", {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BorderSizePixel = 0}, Prof)
local av = mk("ImageLabel", {
	Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = CARD, Image = "",
}, Prof)
corner(av, 15)
mk("TextLabel", {
	Size = UDim2.new(1, -50, 1, 0), Position = UDim2.fromOffset(44, 0), BackgroundTransparency = 1,
	Text = "Welcome, " .. LP.DisplayName, TextColor3 = TXT, Font = FONT, TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
}, Prof)
local function loadThumb(lbl)
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and lbl.Parent then lbl.Image = img end
	end)
end
loadThumb(av)

-- Area konten
local Content = mk("Frame", {
	Size = UDim2.new(1 - SIDE_W, -14, 1, -12), Position = UDim2.new(SIDE_W, 8, 0, 6), BackgroundTransparency = 1,
}, Body)

-- Grip untuk resize
local grip = mk("TextButton", {
	Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -22, 1, -22), BackgroundTransparency = 1,
	Text = "◢", TextColor3 = MUT, Font = FONT, TextSize = 12, ZIndex = 10,
}, Main)
do
	local resizing, startSize, startPos
	grip.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			resizing = true; startSize = Main.AbsoluteSize; startPos = i.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then resizing = false end
			end)
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if resizing and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startPos
			Main.Size = UDim2.fromOffset(math.clamp(startSize.X + d.X, 380, 760), math.clamp(startSize.Y + d.Y, 230, 460))
		end
	end))
end

----------------------------------------------------------------
-- Tab, grup, dan kolom
----------------------------------------------------------------
local pages, tabBtns, groups = {}, {}, {}

local function showTab(name)
	for n, p in pairs(pages) do p.frame.Visible = (n == name) end
	for n, b in pairs(tabBtns) do
		local on = (n == name)
		b.btn.TextColor3 = on and TXT or MUT
		b.btn.BackgroundTransparency = on and 0 or 1
		b.bar.Visible = on
	end
end

local function newGroup(title)
	local header = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = title, TextColor3 = MUT,
		Font = FONTB, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
	}, SideScroll)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 8)}, header)
	local chev = mk("TextLabel", {
		Size = UDim2.fromOffset(20, 30), Position = UDim2.new(1, -22, 0, 0), BackgroundTransparency = 1,
		Text = "▼", TextColor3 = MUT, Font = FONT, TextSize = 9,
	}, header)
	local holder = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, SideScroll)
	mk("UIListLayout", {Padding = UDim.new(0, 2)}, holder)
	local g = {header = header, holder = holder, tabs = {}, open = true}
	header.Activated:Connect(function()
		g.open = not g.open
		holder.Visible = g.open
		chev.Text = g.open and "▼" or "▶"
	end)
	groups[#groups + 1] = g
	return g
end

local function newPage(group, name)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = ACTIVE, BackgroundTransparency = 1, Text = name,
		TextColor3 = MUT, Font = FONTB, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
	}, group.holder)
	corner(b, 7)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 16)}, b)
	local bar = mk("Frame", {
		Size = UDim2.fromOffset(3, 18), Position = UDim2.new(0, -10, 0.5, -9), BackgroundColor3 = ACC,
		BorderSizePixel = 0, Visible = false,
	}, b)
	corner(bar, 2)

	local f = mk("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false}, Content)
	local function col(xs, xo)
		local s = mk("ScrollingFrame", {
			Size = UDim2.new(0.5, -4, 1, 0), Position = UDim2.new(xs, xo, 0, 0), BackgroundTransparency = 1,
			BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = ACC, CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, f)
		mk("UIListLayout", {Padding = UDim.new(0, 8)}, s)
		mk("UIPadding", {PaddingRight = UDim.new(0, 3)}, s)
		return s
	end
	local page = {frame = f, L = col(0, 0), R = col(0.5, 4)}
	pages[name] = page
	tabBtns[name] = {btn = b, bar = bar}
	group.tabs[#group.tabs + 1] = name
	b.Activated:Connect(function() showTab(name) end)
	return page
end

-- Filter pencarian sidebar
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(searchBox.Text)
	for _, g in ipairs(groups) do
		local any = false
		for _, n in ipairs(g.tabs) do
			local show = (q == "") or (string.find(string.lower(n), q, 1, true) ~= nil)
			tabBtns[n].btn.Visible = show
			if show then any = true end
		end
		g.header.Visible = any
		g.holder.Visible = any and (g.open or q ~= "")
	end
end)

----------------------------------------------------------------
-- Komponen kartu
----------------------------------------------------------------
local function section(col, title)
	local card = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CARD, BorderSizePixel = 0,
	}, col)
	corner(card, 10)
	mk("UIStroke", {Color = LINE}, card)
	mk("UIListLayout", {}, card)
	local head = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, card)
	mk("TextLabel", {
		Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1, Text = title,
		TextColor3 = ACC, Font = FONTB, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
	}, head)
	local chev = mk("TextLabel", {
		Size = UDim2.fromOffset(24, 38), Position = UDim2.new(1, -30, 0, 0), BackgroundTransparency = 1,
		Text = "▼", TextColor3 = TXT, Font = FONT, TextSize = 10,
	}, head)
	local body = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, card)
	mk("UIListLayout", {Padding = UDim.new(0, 5)}, body)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)}, body)
	local open = true
	head.Activated:Connect(function()
		open = not open
		body.Visible = open
		chev.Text = open and "▼" or "▶"
	end)
	return body
end

local function rowF(parent, h)
	local f = mk("Frame", {Size = UDim2.new(1, 0, 0, h or 38), BackgroundColor3 = ROW, BorderSizePixel = 0}, parent)
	corner(f, 8)
	mk("UIStroke", {Color = LINE}, f)
	return f
end
local function rowLabel(parent, text, rightPad)
	return mk("TextLabel", {
		Size = UDim2.new(1, -(rightPad or 10) - 10, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
		Text = text, TextColor3 = TXT, Font = FONTB, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
end
local function toggle(body, text, cb)
	local f = rowF(body)
	rowLabel(f, text, 56)
	local sw = mk("TextButton", {
		Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -50, 0.5, -10), BackgroundColor3 = OFFC,
		Text = "", AutoButtonColor = false,
	}, f)
	corner(sw, 10)
	local knob = mk("Frame", {Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = TXT}, sw)
	corner(knob, 8)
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
local function numInput(body, text, default, cb)
	local f = rowF(body)
	rowLabel(f, text, 80)
	local tb = mk("TextBox", {
		Size = UDim2.fromOffset(66, 24), Position = UDim2.new(1, -76, 0.5, -12), BackgroundColor3 = CARD,
		Text = tostring(default), TextColor3 = ACC, Font = FONTB, TextSize = 13, ClearTextOnFocus = false,
	}, f)
	corner(tb, 6)
	mk("UIStroke", {Color = LINE}, tb)
	tb.FocusLost:Connect(function()
		local n = tonumber(tb.Text)
		if n then cb(n) else tb.Text = tostring(default) end
	end)
	return tb
end
local function button(body, text, cb)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = ROW, Text = text, TextColor3 = TXT,
		Font = FONTB, TextSize = 13, AutoButtonColor = true,
	}, body)
	corner(b, 8)
	mk("UIStroke", {Color = LINE}, b)
	b.Activated:Connect(cb)
	return b
end

-- Daftar pemain (dipakai Teleport & Spectator)
local refreshers = {}
local function playerList(body, actions)
	local search = mk("TextBox", {
		Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = ROW, Text = "", PlaceholderText = "Cari pemain...",
		PlaceholderColor3 = MUT, TextColor3 = TXT, Font = FONT, TextSize = 13, ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, body)
	corner(search, 8)
	mk("UIStroke", {Color = LINE}, search)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 10)}, search)
	local holder = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, body)
	mk("UIListLayout", {Padding = UDim.new(0, 4)}, holder)

	local function refresh()
		for _, c in ipairs(holder:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		local q = string.lower(search.Text)
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and (q == "" or string.find(string.lower(p.Name), q, 1, true) or string.find(string.lower(p.DisplayName), q, 1, true)) then
				local f = rowF(holder, 36)
				rowLabel(f, p.DisplayName, #actions * 50 + 4)
				for idx, a in ipairs(actions) do
					local b = mk("TextButton", {
						Size = UDim2.fromOffset(46, 24), Position = UDim2.new(1, -(#actions - idx + 1) * 50 + 2, 0.5, -12),
						BackgroundColor3 = ACC, Text = a[1], TextColor3 = Color3.new(1, 1, 1), Font = FONTB, TextSize = 12,
					}, f)
					corner(b, 6)
					b.Activated:Connect(function() a[2](p) end)
				end
			end
		end
	end
	search:GetPropertyChangedSignal("Text"):Connect(refresh)
	refreshers[#refreshers + 1] = refresh
	refresh()
end
local function refreshAll() for _, r in ipairs(refreshers) do r() end end
track(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshAll() end))
track(Players.PlayerRemoving:Connect(function(p)
	clearEsp(p)
	if specTarget == p then stopSpectate() end
	task.defer(refreshAll)
end))

----------------------------------------------------------------
-- Isi halaman
----------------------------------------------------------------
local gInfo = newGroup("Information")
local gUser = newGroup("User Modification")
local gMap  = newGroup("Maps Modification")
local pProfil  = newPage(gInfo, "Profil")
local pPlayer  = newPage(gUser, "Player")
local pFeature = newPage(gUser, "Feature")
local pTools   = newPage(gUser, "Tools")
local pVisual  = newPage(gMap, "Visual")

-- Profil
do
	local function infoRow(body, name)
		local f = rowF(body, 32)
		mk("TextLabel", {
			Size = UDim2.new(0.42, 0, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
			Text = name, TextColor3 = MUT, Font = FONT, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		}, f)
		return mk("TextLabel", {
			Size = UDim2.new(0.58, -14, 1, 0), Position = UDim2.new(0.42, 0, 0, 0), BackgroundTransparency = 1,
			Text = "-", TextColor3 = TXT, Font = FONTB, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
	end

	local su = section(pProfil.L, "Session User")
	local hf = rowF(su, 62)
	local big = mk("ImageLabel", {
		Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(9, 9), BackgroundColor3 = CARD, Image = "",
	}, hf)
	corner(big, 22)
	mk("UIStroke", {Color = ACC, Thickness = 2}, big)
	loadThumb(big)
	mk("TextLabel", {
		Size = UDim2.new(1, -66, 0, 22), Position = UDim2.fromOffset(62, 10), BackgroundTransparency = 1,
		Text = "Welcome, " .. LP.DisplayName, TextColor3 = TXT, Font = FONTB, TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, hf)
	mk("TextLabel", {
		Size = UDim2.new(1, -66, 0, 18), Position = UDim2.fromOffset(62, 32), BackgroundTransparency = 1,
		Text = "@" .. LP.Name, TextColor3 = MUT, Font = FONT, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, hf)
	infoRow(su, "User ID").Text = tostring(LP.UserId)
	infoRow(su, "Umur Akun").Text = LP.AccountAge .. " hari"
	local exec = "Unknown"
	pcall(function() if identifyexecutor then exec = tostring((identifyexecutor())) end end)
	infoRow(su, "Executor").Text = exec
	infoRow(su, "Device").Text = (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "Mobile" or "PC"

	local cd = section(pProfil.R, "Condition")
	local vFps = infoRow(cd, "FPS")
	local vPing = infoRow(cd, "Ping")
	local vMem = infoRow(cd, "Memory")

	local sv = section(pProfil.R, "Server")
	local vGame = infoRow(sv, "Game")
	local vPlayers = infoRow(sv, "Players")
	vGame.Text = tostring(game.Name)
	task.spawn(function()
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
		if ok and info and info.Name and vGame.Parent then vGame.Text = info.Name end
	end)

	local fpsAcc, fpsN, tick = 0, 0, 0
	track(RS.Heartbeat:Connect(function(dt)
		fpsAcc = fpsAcc + dt; fpsN = fpsN + 1; tick = tick + dt
		if tick >= 1 then
			vFps.Text = tostring(math.floor(fpsN / fpsAcc + 0.5))
			local okP, ping = pcall(function() return LP:GetNetworkPing() end)
			if okP then vPing.Text = math.floor(ping * 1000) .. " ms" end
			local okM, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
			if okM then vMem.Text = string.format("%.0f MB", mem) end
			vPlayers.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
			fpsAcc, fpsN, tick = 0, 0, 0
		end
	end))
end

-- Player: WalkSpeed, Infinite Jump, Power Jump
do
	local ws = section(pPlayer.L, "Walk Speed")
	toggle(ws, "WalkSpeed", function(v)
		wsOn = v
		local h = hum()
		if v then wsOrig = (h and h.WalkSpeed) or 16 elseif h then h.WalkSpeed = wsOrig end
	end)
	numInput(ws, "Speed", wsValue, function(n) wsValue = math.clamp(n, 0, 500) end)

	local jp = section(pPlayer.R, "Jump")
	toggle(jp, "Infinite Jump", function(v) ijOn = v end)
	toggle(jp, "Power Jump", function(v)
		pjOn = v
		local h = hum()
		if v then
			if h then pjOrig, pjOrigUse = h.JumpPower, h.UseJumpPower end
		elseif h then
			h.UseJumpPower = pjOrigUse
			h.JumpPower = pjOrig
		end
	end)
	numInput(jp, "Power Jump", pjValue, function(n) pjValue = math.clamp(n, 0, 1000) end)
end

-- Feature: Fly, Vehicle Fly, Fling, Noclip
do
	local fl = section(pFeature.L, "Fly")
	toggle(fl, "Fly", function(v)
		flyOn = v
		updatePad()
		if v then startFly() else stopFly() end
	end)
	numInput(fl, "Speed Fly", flySpeed, function(n) flySpeed = math.clamp(n, 1, 500) end)

	local vf = section(pFeature.L, "Vehicle Fly")
	toggle(vf, "Vehicle Fly", function(v)
		vfOn = v
		updatePad()
		if not v then stopVF() end
	end)
	numInput(vf, "Speed Vehicle", vfSpeed, function(n) vfSpeed = math.clamp(n, 1, 500) end)

	local fg = section(pFeature.R, "Fling")
	toggle(fg, "Fling", function(v)
		if v then startFling() else stopFling() end
	end)

	local nc = section(pFeature.R, "Noclip")
	toggle(nc, "Noclip", function(v)
		if v then npOn = true else stopNoclip() end
	end)
end

-- Tools: Teleport, Saved Position, Spectate
do
	local tp = section(pTools.L, "Teleport")
	playerList(tp, {{"TP", teleportTo}})

	local sp = section(pTools.L, "Saved Position")
	local savedCF
	button(sp, "Simpan Posisi", function()
		local r = root()
		if r then savedCF = r.CFrame end
	end)
	button(sp, "TP ke Posisi Tersimpan", function()
		local r = root()
		if r and savedCF then r.CFrame = savedCF end
	end)

	local st = section(pTools.R, "Spectate")
	local lf = rowF(st, 36)
	specLabel = rowLabel(lf, "Tidak sedang spectate", 10)
	specLabel.TextColor3 = MUT
	button(st, "◀ Sebelumnya", function() cycleSpec(-1) end)
	button(st, "Selanjutnya ▶", function() cycleSpec(1) end)
	button(st, "Stop Spectate", stopSpectate)
	playerList(st, {{"View", spectate}})
end

-- Visual
do
	local es = section(pVisual.L, "ESP")
	toggle(es, "ESP Player", function(v)
		espOn = v
		if not v then clearAllEsp() end
	end)

	local lt = section(pVisual.R, "Lighting")
	toggle(lt, "Fullbright", function(v)
		if v then saveFB() else restoreFB() end
		fbOn = v
	end)
	toggle(lt, "No Fog", function(v)
		if v then saveNF() else restoreNF() end
		nfOn = v
	end)
	button(lt, "Day", function() Lighting.ClockTime = 14 end)
	button(lt, "Night", function() Lighting.ClockTime = 0 end)
end

----------------------------------------------------------------
-- Tutup & cleanup
----------------------------------------------------------------
local function cleanup()
	local wasWs, wasPj = wsOn, pjOn
	wsOn, ijOn, pjOn, espOn, vfOn, flyOn = false, false, false, false, false, false
	local h0 = hum()
	if wasWs and h0 then pcall(function() h0.WalkSpeed = wsOrig end) end
	if wasPj and h0 then pcall(function() h0.UseJumpPower = pjOrigUse; h0.JumpPower = pjOrig end) end
	stopFly(); stopVF(); stopNoclip(); stopFling(); stopSpectate(); clearAllEsp()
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

showTab("Profil")
