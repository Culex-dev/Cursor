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
local VirtualUser = svc("VirtualUser")
local TeleportService = svc("TeleportService")
local HttpService = svc("HttpService")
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
local FONT   = Enum.Font.GothamMedium
local FONTB  = Enum.Font.GothamBold

-- Transparansi background menu (0 = pekat, 1 = hilang). Ubah angka di sini kalau mau lebih/kurang transparan.
local ALPHA = {{BG, 0.35}, {TOP, 0.45}, {CARD, 0.5}, {ROW, 0.55}, {ACTIVE, 0.45}}

local function mk(class, props, parent)
	local i = Instance.new(class)
	if class == "UIListLayout" then i.SortOrder = Enum.SortOrder.LayoutOrder end
	if props.BackgroundColor3 and props.BackgroundTransparency == nil then
		for _, e in ipairs(ALPHA) do
			if props.BackgroundColor3 == e[1] then
				i.BackgroundTransparency = e[2]
				break
			end
		end
	end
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
local lineGui = mk("ScreenGui", {
	Name = "CulexLines", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 997,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(lineGui) end end)
lineGui.Parent = gui.Parent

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

local flyOn, vfOn = false, false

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
-- FITUR: Walk Fling (deklarasi; isi di bawah setelah Noclip)
----------------------------------------------------------------
local flingOn = false
local startFling, stopFling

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

----------------------------------------------------------------
-- FITUR: Walk Fling (diadaptasi dari Infinite Yield: fling tanpa berputar)
----------------------------------------------------------------
do
	local flingTok = 0
	local flingNp = false

	function stopFling()
		flingOn = false
		flingTok = flingTok + 1
		if flingNp then
			flingNp = false
			stopNoclip()
		end
	end

	function startFling()
		stopFling()
		flingOn = true
		flingTok = flingTok + 1
		local my = flingTok
		if not npOn then
			npOn = true
			flingNp = true
		end
		task.spawn(function()
			local movel = 0.1
			while flingOn and my == flingTok do
				RS.Heartbeat:Wait()
				local c = LP.Character
				local r = c and root(c)
				if c and c.Parent and r and r.Parent then
					local vel = r.AssemblyLinearVelocity
					r.AssemblyLinearVelocity = vel * 10000 + Vector3.new(0, 10000, 0)
					RS.RenderStepped:Wait()
					if c.Parent and r.Parent then r.AssemblyLinearVelocity = vel end
					RS.Stepped:Wait()
					if c.Parent and r.Parent then
						r.AssemblyLinearVelocity = vel + Vector3.new(0, movel, 0)
						movel = -movel
					end
				end
			end
		end)
	end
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
-- FITUR: ESP (semua pemain / khusus target, tracer, health bar, box)
----------------------------------------------------------------
local espOn, espObjs = false, {}
local espTargets = {}
local espTracer, espHealth, espBox = false, false, false
local TARGET_COLOR = Color3.fromRGB(255, 70, 70)
-- Pengaturan ESP (Player dan Item dipisah). strength = kepekatan warna (0-100%)
local espCfg = {
	player = {strength = 40, name = true, dist = true},
	item = {strength = 40, name = true, dist = true, range = 100},
}
local function paintHl(hl, strength)
	hl.FillTransparency = 1 - strength / 100
	hl.OutlineTransparency = 1 - math.min(1, strength / 40)
end
local function clearEsp(p)
	local o = espObjs[p]
	if o then
		o.hl:Destroy(); o.bb:Destroy(); o.line:Destroy(); o.box:Destroy()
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
		Adornee = head, Size = UDim2.fromOffset(140, 34), StudsOffset = Vector3.new(0, 2.8, 0), AlwaysOnTop = true,
	}, espFolder)
	local t = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = p.DisplayName, TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0.3, Font = FONTB, TextSize = 13,
	}, bb)
	local barBG = mk("Frame", {
		Size = UDim2.fromOffset(100, 5), Position = UDim2.new(0.5, -50, 0, 22), BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BorderSizePixel = 0, Visible = false,
	}, bb)
	local barFill = mk("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(70, 200, 90), BorderSizePixel = 0}, barBG)
	local box = mk("SelectionBox", {
		Adornee = c, Color3 = Color3.new(1, 1, 1), LineThickness = 0.03, SurfaceTransparency = 1, Visible = false,
	}, espFolder)
	local line = mk("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = ACC, Size = UDim2.fromOffset(0, 2), Visible = false,
	}, lineGui)
	espObjs[p] = {hl = hl, bb = bb, t = t, barBG = barBG, barFill = barFill, box = box, line = line, char = c}
end
local function clearAllEsp() for p in pairs(espObjs) do clearEsp(p) end end

local espTick = 0
track(RS.Heartbeat:Connect(function(dt)
	espTick = espTick + dt
	if espTick < 0.3 then return end
	espTick = 0
	local anyTarget = next(espTargets) ~= nil
	if not espOn and not anyTarget then
		if next(espObjs) then clearAllEsp() end
		return
	end
	local myRoot = root()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local isT = espTargets[p] == true
			if espOn or isT then
				local o = espObjs[p]
				if (not o) or o.char ~= p.Character then makeEsp(p) o = espObjs[p] end
				if o then
					local col = isT and TARGET_COLOR or ACC
					o.hl.FillColor = col
					paintHl(o.hl, espCfg.player.strength)
					o.t.Visible = espCfg.player.name or espCfg.player.dist
					o.line.BackgroundColor3 = col
					o.box.Visible = espBox
					o.barBG.Visible = espHealth
					if espHealth then
						local hh = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
						if hh then
							local ratio = math.clamp(hh.Health / math.max(hh.MaxHealth, 1), 0, 1)
							o.barFill.Size = UDim2.new(ratio, 0, 1, 0)
							o.barFill.BackgroundColor3 = Color3.fromHSV(ratio * 0.33, 0.8, 0.9)
						end
					end
					local tr = root(p.Character)
					if myRoot and tr then
						local cfg, text = espCfg.player, ""
						if cfg.name then text = p.DisplayName end
						if cfg.dist then text = text .. (cfg.name and " " or "") .. "[" .. math.floor((myRoot.Position - tr.Position).Magnitude) .. "m]" end
						o.t.Text = text
					end
				end
			else
				clearEsp(p)
			end
		end
	end
end))

-- Garis tracer (dari bawah-tengah layar ke tiap pemain)
track(RS.RenderStepped:Connect(function()
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vs = cam.ViewportSize
	for p, o in pairs(espObjs) do
		local line = o.line
		local shown = false
		if espTracer then
			local tr = root(p.Character)
			if tr then
				local sp = cam:WorldToViewportPoint(tr.Position)
				if sp.Z > 0 then
					local a = Vector2.new(vs.X / 2, vs.Y)
					local b2 = Vector2.new(sp.X, sp.Y)
					local d = b2 - a
					line.Size = UDim2.fromOffset(d.Magnitude, 2)
					line.Position = UDim2.fromOffset((a.X + b2.X) / 2, (a.Y + b2.Y) / 2)
					line.Rotation = math.deg(math.atan2(d.Y, d.X))
					shown = true
				end
			end
		end
		line.Visible = shown
	end
end))

----------------------------------------------------------------
-- FITUR: Item ESP (benda yang punya ProximityPrompt / tombol interaksi)
----------------------------------------------------------------
local itemEsp = {on = false, listOn = false, sources = {}, objs = {}, conns = {}, beams = {}}
do
	local COLOR = Color3.fromRGB(255, 200, 60)
	local MAX_LABEL, MAX_HL = 60, 20 -- Roblox hanya menampilkan sekitar 31 Highlight sekaligus
	local GENERIC = {part = true, handle = true, meshpart = true, union = true, model = true, main = true, hitbox = true, prompt = true}

	-- Kembalikan (benda yang ditandai, part penempel tulisan)
	local function resolve(src)
		local holder = src:IsA("Tool") and src or src.Parent
		if holder and holder:IsA("Attachment") then holder = holder.Parent end
		if not holder then return end
		local part = holder:IsA("BasePart") and holder or holder:FindFirstChildWhichIsA("BasePart", true)
		if not part then return end
		local obj = holder:IsA("Tool") and holder or holder:FindFirstAncestorOfClass("Tool")
		if not obj then
			local m = holder:IsA("Model") and holder or holder.Parent
			-- hanya pakai Model kalau ukurannya kecil, supaya satu bangunan tidak ikut menyala
			if m and m:IsA("Model") and m ~= Workspace and m:GetExtentsSize().Magnitude < 30 then obj = m end
		end
		obj = obj or holder
		local ch = obj
		while ch and ch ~= Workspace do
			if ch:IsA("Model") and Players:GetPlayerFromCharacter(ch) then return end
			ch = ch.Parent
		end
		return obj, part
	end

	local function nameOf(obj, prompt)
		if not GENERIC[obj.Name:lower()] or not prompt:IsA("ProximityPrompt") then return obj.Name end
		if prompt.ObjectText ~= "" then return prompt.ObjectText end
		if prompt.ActionText ~= "" then return prompt.ActionText end
		return obj.Name
	end

	local function remove(obj)
		local o = itemEsp.objs[obj]
		if not o then return end
		if o.hl then o.hl:Destroy() end
		o.bb:Destroy()
		itemEsp.objs[obj] = nil
	end

	local function add(d)
		if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("Tool") then itemEsp.sources[d] = true end
	end

	-- Jalur garis neon (biru ke ungu) ke barang yang dipilih. Ketutup tembok, tidak tembus.
	local Path = svc("PathfindingService")
	local BLUE, PURPLE = ACC, Color3.fromRGB(170, 80, 255)
	local MAX_SEG, pathTime, busy, run = 150, 0, false, 0
	local mark, markText, route, follow
	local sync

	local function hideBeams(from)
		for i = from, #itemEsp.beams do itemEsp.beams[i].beam.Enabled = false end
	end

	local function segment(n)
		local o = itemEsp.beams[n]
		if not o then
			local a0 = mk("Attachment", {Name = "CulexPath"}, Workspace.Terrain)
			local a1 = mk("Attachment", {Name = "CulexPath"}, Workspace.Terrain)
			local beam = mk("Beam", {
				Attachment0 = a0, Attachment1 = a1, FaceCamera = true, Width0 = 0.45, Width1 = 0.45,
				LightEmission = 1, LightInfluence = 0, Transparency = NumberSequence.new(0), Segments = 1,
			}, a0) -- Beam harus di dalam Workspace, kalau tidak, tidak kelihatan
			o = {a0 = a0, a1 = a1, beam = beam}
			itemEsp.beams[n] = o
		end
		return o
	end

	local function feet()
		local r = root()
		local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if not r then return end
		return r.Position - Vector3.new(0, (hum and hum.HipHeight or 2) + r.Size.Y / 2 - 0.4, 0)
	end

	-- Digambar ulang tiap frame supaya ujung garis selalu menempel di kaki
	local function draw()
		local start = feet()
		if not (route and start) then return hideBeams(1) end
		local best, index = math.huge, 2
		for i = 2, #route do
			local a, ab = route[i - 1], route[i] - route[i - 1]
			local t = math.clamp((start - a):Dot(ab) / math.max(ab:Dot(ab), 0.001), 0, 1)
			local d = (start - (a + ab * t)).Magnitude
			if d < best then best, index = d, i end
		end
		local points = {start}
		for i = index, #route do points[#points + 1] = route[i] end
		local count = math.min(#points - 1, MAX_SEG)
		for n = 1, count do
			local o = segment(n)
			o.a0.WorldPosition, o.a1.WorldPosition = points[n], points[n + 1]
			o.beam.Color = ColorSequence.new(BLUE:Lerp(PURPLE, (n - 1) / count), BLUE:Lerp(PURPLE, n / count))
			o.beam.Enabled = true
		end
		hideBeams(count + 1)
	end

	-- Haluskan belokan (sedikit saja supaya tidak memotong tembok)
	local function smooth(points)
		local out = {points[1]}
		for i = 2, #points - 1 do
			local p = points[i]
			local u, v = points[i - 1] - p, points[i + 1] - p
			local a = p + u * math.min(0.3, 1.5 / math.max(u.Magnitude, 0.01))
			local b = p + v * math.min(0.3, 1.5 / math.max(v.Magnitude, 0.01))
			for k = 0, 3 do
				local t = k / 3
				out[#out + 1] = a:Lerp(p, t):Lerp(p:Lerp(b, t), t)
			end
		end
		out[#out + 1] = points[#points]
		return out
	end

	local function compute(from, to)
		local path = Path:CreatePath({AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6})
		path:ComputeAsync(from, to)
		if path.Status ~= Enum.PathStatus.Success then return end
		local points = {}
		for _, w in ipairs(path:GetWaypoints()) do points[#points + 1] = w.Position + Vector3.new(0, 0.4, 0) end
		if #points >= 2 then return smooth(points) end
	end

	function itemEsp.clearTarget()
		itemEsp.target, itemEsp.noPath, route = nil, false, nil
		run = run + 1
		if follow then follow:Disconnect() follow = nil end
		hideBeams(1)
		if mark then mark.Enabled = false end
		sync()
	end

	function itemEsp.pick(obj)
		local same = itemEsp.target == obj
		itemEsp.clearTarget()
		if not same then
			itemEsp.target, pathTime = obj, 0
			follow = RS.RenderStepped:Connect(draw)
			sync()
		end
	end

	local function guide(f, myRoot)
		if not mark then
			mark = mk("BillboardGui", {Size = UDim2.fromOffset(220, 34), StudsOffset = Vector3.new(0, 3.5, 0), AlwaysOnTop = true}, espFolder)
			markText = mk("TextLabel", {
				Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(190, 150, 255),
				TextStrokeTransparency = 0.2, Font = FONTB, TextSize = 14,
			}, mark)
		end
		mark.Adornee, mark.Enabled = f.part, true
		markText.Text = "▼ " .. nameOf(f.obj, f.src) .. (itemEsp.noPath and "\nJalur tidak ketemu" or "")

		if busy or os.clock() - pathTime < 1 then return end
		busy, pathTime = true, os.clock()
		local id, from, part, obj = run, myRoot.Position, f.part, f.obj
		task.spawn(function()
			local points
			pcall(function()
				points = compute(from, part.Position)
				if not points then
					-- barang di atas meja/rak: coba lantai di bawahnya
					local rp = RaycastParams.new()
					rp.FilterType = Enum.RaycastFilterType.Exclude
					rp.FilterDescendantsInstances = {obj, part, LP.Character}
					local hit = Workspace:Raycast(part.Position, Vector3.new(0, -30, 0), rp)
					if hit then points = compute(from, hit.Position) end
				end
			end)
			busy = false
			if id == run then
				route, itemEsp.noPath = points, points == nil
			end
		end)
	end

	function itemEsp.update()
		if not (itemEsp.on or itemEsp.listOn or itemEsp.target) then return end
		local cfg, myRoot = espCfg.item, root()
		if not myRoot then return end
		local found, seen, target = {}, {}, nil
		for src in pairs(itemEsp.sources) do
			if not src:IsDescendantOf(Workspace) then
				itemEsp.sources[src] = nil
			elseif not (src:IsA("ProximityPrompt") and not src.Enabled) then
				local obj, part = resolve(src)
				if obj and not seen[obj] then
					seen[obj] = true
					local f = {obj = obj, part = part, src = src, dist = (myRoot.Position - part.Position).Magnitude}
					if obj == itemEsp.target then target = f end
					if f.dist <= cfg.range then found[#found + 1] = f end
				end
			end
		end
		table.sort(found, function(a, b) return a.dist < b.dist end)

		-- barang terpilih sudah hilang/diambil: matikan jalur
		if itemEsp.target then
			if target then guide(target, myRoot) else itemEsp.clearTarget() end
		end
		if itemEsp.render then
			local list = {}
			if itemEsp.listOn then
				for i = 1, math.min(#found, 30) do
					local f = found[i]
					list[i] = {obj = f.obj, text = nameOf(f.obj, f.src) .. "  [" .. math.floor(f.dist) .. "m]", order = math.floor(f.dist)}
				end
			end
			itemEsp.render(list)
		end

		local used = 0
		for _ in pairs(espObjs) do used = used + 1 end
		local hlLeft = math.clamp(31 - used, 0, MAX_HL)

		local keep = {}
		for i = 1, itemEsp.on and math.min(#found, MAX_LABEL) or 0 do
			local f = found[i]
			keep[f.obj] = true
			local o = itemEsp.objs[f.obj]
			if not o then
				local bb = mk("BillboardGui", {Size = UDim2.fromOffset(160, 18), StudsOffset = Vector3.new(0, 1.8, 0), AlwaysOnTop = true}, espFolder)
				local t = mk("TextLabel", {
					Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", TextColor3 = COLOR,
					TextStrokeTransparency = 0.3, Font = FONTB, TextSize = 13,
				}, bb)
				o = {bb = bb, t = t}
				itemEsp.objs[f.obj] = o
			end
			o.bb.Adornee = f.part
			local text = ""
			if cfg.name then text = nameOf(f.obj, f.src) end
			if cfg.dist then text = text .. (cfg.name and " " or "") .. "[" .. math.floor(f.dist) .. "m]" end
			o.t.Text = text
			if i <= hlLeft and cfg.strength > 0 then
				if not o.hl then
					o.hl = mk("Highlight", {Adornee = f.obj, FillColor = COLOR, OutlineColor = COLOR, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espFolder)
				end
				paintHl(o.hl, cfg.strength)
			elseif o.hl then
				o.hl:Destroy()
				o.hl = nil
			end
		end
		for obj in pairs(itemEsp.objs) do
			if not keep[obj] then remove(obj) end
		end
	end

	-- Pemindaian jalan kalau highlight, daftar barang, ATAU jalur aktif
	function sync()
		local need = itemEsp.on or itemEsp.listOn or itemEsp.target ~= nil
		if need and #itemEsp.conns == 0 then
			for _, d in ipairs(Workspace:GetDescendants()) do add(d) end
			itemEsp.conns[1] = Workspace.DescendantAdded:Connect(add)
			local tick = 0
			itemEsp.conns[2] = RS.Heartbeat:Connect(function(dt)
				tick = tick + dt
				if tick < 0.3 then return end
				tick = 0
				itemEsp.update()
			end)
		elseif not need then
			for _, c in ipairs(itemEsp.conns) do c:Disconnect() end
			itemEsp.conns = {}
			itemEsp.sources = {}
		end
		if not itemEsp.on then
			for obj in pairs(itemEsp.objs) do remove(obj) end
		end
		itemEsp.update()
	end

	function itemEsp.setOn(v)
		itemEsp.on = v
		sync()
	end

	function itemEsp.setList(v)
		itemEsp.listOn = v
		sync()
	end

	function itemEsp.stop()
		itemEsp.listOn, itemEsp.on = false, false
		itemEsp.clearTarget()
		for _, o in ipairs(itemEsp.beams) do o.a0:Destroy() o.a1:Destroy() end
		itemEsp.beams = {}
	end
end

----------------------------------------------------------------
-- FITUR: Anti-Void, Anti-AFK, FOV, Gravity
----------------------------------------------------------------
local avOn, avSafe, avTick = false, nil, 0
track(RS.Heartbeat:Connect(function(dt)
	if not avOn then return end
	avTick = avTick + dt
	if avTick < 0.25 then return end
	avTick = 0
	local h, r = hum(), root()
	if not (h and r) then return end
	if h.FloorMaterial ~= Enum.Material.Air and not flyOn and not vfOn and not npOn and not flingOn then
		avSafe = r.CFrame + Vector3.new(0, 3, 0)
	end
	if avSafe then
		local killY = Workspace.FallenPartsDestroyHeight
		if r.Position.Y < killY + 60 or r.Position.Y < avSafe.Position.Y - 400 then
			r.AssemblyLinearVelocity = Vector3.zero
			r.CFrame = avSafe
		end
	end
end))

local afkConn
local function setAntiAfk(v)
	if afkConn then afkConn:Disconnect() afkConn = nil end
	if v then
		afkConn = LP.Idled:Connect(function()
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.new())
			end)
		end)
	end
end

local fovOn, fovValue, fovOrig = false, 90, 70
track(RS.RenderStepped:Connect(function()
	if fovOn then
		local cam = Workspace.CurrentCamera
		if cam and cam.FieldOfView ~= fovValue then cam.FieldOfView = fovValue end
	end
end))
local gravOn, gravValue, gravOrig = false, 100, 196.2
track(RS.Heartbeat:Connect(function()
	if gravOn and Workspace.Gravity ~= gravValue then Workspace.Gravity = gravValue end
end))

----------------------------------------------------------------
-- FITUR: Freecam
----------------------------------------------------------------
local fcSpeed = 60
local fcPart, fcConn
local function stopFreecam()
	if fcConn then fcConn:Disconnect() fcConn = nil end
	if fcPart then
		fcPart:Destroy()
		fcPart = nil
		local r, h, cam = root(), hum(), Workspace.CurrentCamera
		if r then r.Anchored = false end
		if cam and h then cam.CameraSubject = h end
	end
end
local function startFreecam()
	stopFreecam()
	local cam, r, h = Workspace.CurrentCamera, root(), hum()
	if not (cam and r and h) then return end
	fcPart = mk("Part", {
		Name = "CulexFreecam", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1,
		Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(r.Position + Vector3.new(0, 2, 0)),
	}, Workspace)
	r.Anchored = true
	cam.CameraSubject = fcPart
	fcConn = RS.RenderStepped:Connect(function(dt)
		local c, hh = Workspace.CurrentCamera, hum()
		if not (fcPart and fcPart.Parent and c) then return end
		if c.CameraSubject ~= fcPart then c.CameraSubject = fcPart end
		local mv = hh and c.CFrame:VectorToObjectSpace(hh.MoveDirection) or Vector3.zero
		local dir = c.CFrame.LookVector * (-mv.Z) + c.CFrame.RightVector * mv.X
		local up = 0
		if UIS:IsKeyDown(Enum.KeyCode.E) then up = up + 1 end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then up = up - 1 end
		dir = dir + Vector3.new(0, up, 0)
		if dir.Magnitude > 1 then dir = dir.Unit end
		fcPart.CFrame = fcPart.CFrame + dir * fcSpeed * dt
	end)
end

----------------------------------------------------------------
-- FITUR: Invisible (diadaptasi dari Infinite Yield, kredit AmokahFox)
----------------------------------------------------------------
local invisOn = false
local invisStopped -- diisi UI, dipanggil saat invisible berhenti sendiri
local startInvisible, stopInvisible
do
	local st -- {char, clone, fix, died}

	local function toggleAnimate(c)
		local a = c and c:FindFirstChild("Animate")
		if a then
			a.Disabled = true
			a.Disabled = false
		end
	end
	local function fixCam(hh)
		local cam = Workspace.CurrentCamera
		if cam and hh then
			cam.CameraSubject = hh
			cam.CameraType = Enum.CameraType.Custom
		end
	end

	-- Jaga tombol/UI milik game: ganti karakter bisa bikin UI ke-reset atau disembunyikan
	local held = {} -- gui yang ResetOnSpawn-nya dimatikan sementara
	local function releaseGui()
		for g in pairs(held) do pcall(function() g.ResetOnSpawn = true end) end
		held = {}
	end
	local function keepGui()
		local pg = LP:FindFirstChildOfClass("PlayerGui")
		if not pg then return end
		local shown = {}
		for _, g in ipairs(pg:GetDescendants()) do
			if g:IsA("LayerCollector") then
				if g.ResetOnSpawn then held[g] = true g.ResetOnSpawn = false end
				if g.Enabled then shown[g] = "Enabled" end
			elseif g:IsA("GuiObject") and g.Visible then
				shown[g] = "Visible"
			end
		end
		local function restore()
			for g, prop in pairs(shown) do
				pcall(function() if g.Parent and not g[prop] then g[prop] = true end end)
			end
		end
		for _, t in ipairs({0.1, 0.5, 1.5}) do task.delay(t, restore) end
	end

	-- Kembali terlihat di posisi terakhir
	function stopInvisible()
		if not st then return end
		local s0 = st
		st = nil
		invisOn = false
		if s0.fix then s0.fix:Disconnect() end
		if s0.died then s0.died:Disconnect() end
		keepGui()
		task.delay(2, function() if not st then releaseGui() end end)
		pcall(function()
			local cr, orr = root(s0.clone), root(s0.char)
			if cr and orr then orr.CFrame = cr.CFrame end
			if s0.clone then s0.clone:Destroy() end
			LP.Character = s0.char
			s0.char.Parent = Workspace
			toggleAnimate(s0.char)
			fixCam(s0.char:FindFirstChildOfClass("Humanoid"))
		end)
	end

	-- Karakter palsu mati / jatuh ke void: respawn normal
	local function respawnFromInvis()
		if not st then return end
		local s0 = st
		st = nil
		invisOn = false
		if s0.fix then s0.fix:Disconnect() end
		if s0.died then s0.died:Disconnect() end
		pcall(function()
			LP.Character = s0.char
			task.wait()
			s0.char.Parent = Workspace
			local h0 = s0.char:FindFirstChildWhichIsA("Humanoid")
			if h0 then h0:Destroy() end
			if s0.clone then s0.clone:Destroy() end
		end)
		releaseGui() -- mati: biarkan UI reset normal saat respawn
		if invisStopped then invisStopped() end
	end

	function startInvisible()
		if st then return true end
		local char = LP.Character
		local r = char and root(char)
		local cam = Workspace.CurrentCamera
		if not (char and r and cam and char:FindFirstChildOfClass("Humanoid")) then return false end
		char.Archivable = true
		local clone = char:Clone()
		clone.Name = ""
		clone.Parent = Lighting
		for _, v in ipairs(clone:GetDescendants()) do
			if v:IsA("BasePart") then
				v.Transparency = (v.Name == "HumanoidRootPart") and 1 or 0.5
			end
		end
		local void = Workspace.FallenPartsDestroyHeight
		local me = {char = char, clone = clone}
		st = me
		invisOn = true
		me.fix = RS.Stepped:Connect(function()
			local cr = root(clone)
			if cr and cr.Position.Y <= void + 5 then respawnFromInvis() end
		end)
		keepGui()
		local cf1 = r.CFrame
		if Workspace.StreamingEnabled then
			-- game streaming: sembunyi di atas tapi masih di dalam radius streaming (agar tidak "Gameplay Paused")
			local up = math.clamp(Workspace.StreamingTargetRadius * 0.6, 300, 1200)
			char:MoveTo(cf1.Position + Vector3.new(0, up, 0))
		else
			char:MoveTo(Vector3.new(0, math.pi * 1000000, 0))
		end
		cam.CameraType = Enum.CameraType.Scriptable
		task.wait(0.2)
		cam.CameraType = Enum.CameraType.Custom
		if st ~= me then return false end
		char.Parent = Lighting
		clone.Parent = Workspace
		local cr = root(clone)
		if cr then cr.CFrame = cf1 end
		LP.Character = clone
		local hh = clone:FindFirstChildOfClass("Humanoid")
		fixCam(hh)
		toggleAnimate(clone)
		if hh then me.died = hh.Died:Connect(respawnFromInvis) end
		return true
	end
end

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
-- Logo CULEX (di-embed, ditulis ke workspace lalu dimuat)
----------------------------------------------------------------
local LOGO_B64 = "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"

local function b64decode(data)
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local map = {}
	for i = 1, #chars do map[string.sub(chars, i, i)] = i - 1 end
	local out, buf, bits = {}, 0, 0
	for i = 1, #data do
		local v = map[string.sub(data, i, i)]
		if v then
			buf = buf * 64 + v
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				local p = 2 ^ bits
				out[#out + 1] = string.char(math.floor(buf / p) % 256)
				buf = buf % p
			end
		end
	end
	return table.concat(out)
end

local logoAsset
pcall(function()
	local getAsset = getcustomasset or getsynasset
	if writefile and getAsset then
		writefile("culex_logo_v2.png", b64decode(LOGO_B64))
		logoAsset = getAsset("culex_logo_v2.png")
	end
end)

local function makeLogo(parent, size, pos)
	if logoAsset then
		return mk("ImageLabel", {
			Size = UDim2.fromOffset(size, size), Position = pos, BackgroundTransparency = 1, Image = logoAsset,
		}, parent)
	end
	local l = mk("TextLabel", {
		Size = UDim2.fromOffset(size, size), Position = pos, BackgroundColor3 = BG, Text = "C", TextColor3 = ACC,
		Font = FONTB, TextSize = math.floor(size * 0.65),
	}, parent)
	corner(l, size / 2)
	mk("UIStroke", {Color = ACC, Thickness = 2}, l)
	return l
end

local function getPingMs()
	local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok and v then return v end
	local ok2, p = pcall(function() return LP:GetNetworkPing() * 1000 end)
	return ok2 and p or nil
end

----------------------------------------------------------------
-- UI: jendela utama
----------------------------------------------------------------
local vp = (Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 400)
local winW = math.clamp(math.floor(vp.X * 0.74), 420, 640)
local winH = math.clamp(math.floor(vp.Y * 0.84), 240, 340)

local Main = mk("Frame", {
	Size = UDim2.fromOffset(winW, winH), Position = UDim2.new(0.5, -winW / 2, 0.5, -winH / 2),
	BackgroundColor3 = BG, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
corner(Main, 10)
mk("UIStroke", {Color = LINE, Thickness = 1}, Main)

local Top = mk("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = TOP, BorderSizePixel = 0}, Main)
mk("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = LINE, BorderSizePixel = 0}, Top)
makeLogo(Top, 26, UDim2.fromOffset(10, 5))
mk("TextLabel", {
	Size = UDim2.fromOffset(64, 36), Position = UDim2.fromOffset(42, 0), BackgroundTransparency = 1,
	Text = "CULEX", TextColor3 = ACC, Font = FONTB, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
mk("TextLabel", {
	Size = UDim2.fromOffset(46, 36), Position = UDim2.fromOffset(106, 2), BackgroundTransparency = 1,
	Text = "v1.0.0", TextColor3 = MUT, Font = FONTB, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
local pingPill = mk("TextLabel", {
	Size = UDim2.fromOffset(88, 20), Position = UDim2.fromOffset(156, 8), BackgroundColor3 = Color3.fromRGB(230, 150, 30),
	Text = "Ping: --", TextColor3 = Color3.fromRGB(15, 15, 15), Font = FONTB, TextSize = 11,
}, Top)
corner(pingPill, 10)
do
	local t = 1
	track(RS.Heartbeat:Connect(function(dt)
		t = t + dt
		if t < 1 then return end
		t = 0
		local p = getPingMs()
		if p then
			pingPill.Text = string.format("Ping: %dms", math.floor(p + 0.5))
			pingPill.BackgroundColor3 = (p < 120 and Color3.fromRGB(70, 190, 100)) or (p < 200 and Color3.fromRGB(230, 150, 30)) or Color3.fromRGB(220, 65, 65)
		end
	end))
end
local btnMin = mk("TextButton", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -74, 0, 2), BackgroundTransparency = 1,
	Text = "—", TextColor3 = MUT, Font = FONTB, TextSize = 14,
}, Top)
local btnClose = mk("TextButton", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -38, 0, 2), BackgroundTransparency = 1,
	Text = "X", TextColor3 = MUT, Font = FONTB, TextSize = 14,
}, Top)
makeDraggable(Top, Main)

-- Tombol buka menu: pil di tengah atas, di luar bar Roblox (geser lewat ikon panah di kiri, tap sisi kanan untuk buka)
local Bubble = mk("Frame", {
	Size = UDim2.fromOffset(200, 44), Position = UDim2.new(0.5, -100, 0, 6), BackgroundColor3 = BG, Visible = false,
}, lineGui)
do
	corner(Bubble, 14)
	local st = mk("UIStroke", {Thickness = 2, Color = Color3.new(1, 1, 1)}, Bubble)
	mk("UIGradient", {Color = ColorSequence.new(ACC, Color3.fromRGB(170, 70, 255))}, st)
	local handle = mk("TextButton", {
		Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, Bubble)
	-- ikon geser: tanda plus dengan ujung belah ketupat
	local function bar(w, h)
		local f = mk("Frame", {
			Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 22),
			BackgroundColor3 = MUT, BorderSizePixel = 0,
		}, handle)
		corner(f, 1)
	end
	bar(18, 2)
	bar(2, 18)
	for _, p in ipairs({{22, 9}, {22, 35}, {9, 22}, {35, 22}}) do
		mk("Frame", {
			Size = UDim2.fromOffset(5, 5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p[1], p[2]),
			BackgroundColor3 = MUT, BorderSizePixel = 0, Rotation = 45,
		}, handle)
	end
	makeDraggable(handle, Bubble)
	mk("Frame", {Size = UDim2.fromOffset(1, 26), Position = UDim2.fromOffset(44, 9), BackgroundColor3 = LINE, BorderSizePixel = 0}, Bubble)
	makeLogo(Bubble, 26, UDim2.fromOffset(54, 9))
	mk("TextLabel", {
		Size = UDim2.new(1, -92, 1, 0), Position = UDim2.fromOffset(90, 0), BackgroundTransparency = 1,
		Text = "CULEX", TextColor3 = TXT, Font = FONTB, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
	}, Bubble)
	local openB = mk("TextButton", {
		Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(44, 0), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 2,
	}, Bubble)
	openB.Activated:Connect(function()
		Main.Visible = true
		Bubble.Visible = false
	end)
end
btnMin.Activated:Connect(function() Main.Visible = false; Bubble.Visible = true end)

local Body = mk("Frame", {Size = UDim2.new(1, 0, 1, -36), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1}, Main)

-- Sidebar
local SIDE_W = 0.24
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
	Size = UDim2.new(1, -2, 1, -100), Position = UDim2.fromOffset(0, 46), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 2, ScrollBarImageColor3 = ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Side)
mk("UIListLayout", {Padding = UDim.new(0, 3)}, SideScroll)
mk("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2)}, SideScroll)

-- Profil kecil di bawah sidebar (avatar, nama, @username)
local Prof = mk("Frame", {Size = UDim2.new(1, -2, 0, 50), Position = UDim2.new(0, 0, 1, -50), BackgroundColor3 = BG, BorderSizePixel = 0}, Side)
mk("Frame", {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BorderSizePixel = 0}, Prof)
local av = mk("ImageLabel", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(8, 9), BackgroundColor3 = CARD,
	Image = "rbxthumb://type=AvatarHeadShot&id=" .. LP.UserId .. "&w=150&h=150",
}, Prof)
corner(av, 16)
mk("TextLabel", {
	Size = UDim2.new(1, -52, 0, 18), Position = UDim2.fromOffset(46, 8), BackgroundTransparency = 1,
	Text = LP.DisplayName, TextColor3 = TXT, Font = FONTB, TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
}, Prof)
mk("TextLabel", {
	Size = UDim2.new(1, -52, 0, 14), Position = UDim2.fromOffset(46, 26), BackgroundTransparency = 1,
	Text = "@" .. LP.Name, TextColor3 = MUT, Font = FONT, TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
}, Prof)

local Content = mk("Frame", {
	Size = UDim2.new(1 - SIDE_W, -14, 1, -12), Position = UDim2.new(SIDE_W, 8, 0, 6), BackgroundTransparency = 1,
}, Body)

-- Grip resize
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
-- Tab (daftar rata, tanpa grup)
----------------------------------------------------------------
local pages, tabBtns, tabOrder = {}, {}, {}

local function showTab(name)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, b in pairs(tabBtns) do
		local on = (n == name)
		b.btn.TextColor3 = on and TXT or MUT
		b.btn.BackgroundTransparency = on and 0.35 or 1
		b.bar.Visible = on
	end
end

local function newPage(name)
	local b = mk("TextButton", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = ACTIVE, BackgroundTransparency = 1, Text = name,
		TextColor3 = MUT, Font = FONTB, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
	}, SideScroll)
	corner(b, 7)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 14)}, b)
	local bar = mk("Frame", {
		Size = UDim2.fromOffset(3, 18), Position = UDim2.new(0, -10, 0.5, -9), BackgroundColor3 = ACC,
		BorderSizePixel = 0, Visible = false,
	}, b)
	corner(bar, 2)
	local f = mk("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		ScrollBarImageColor3 = ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, Content)
	mk("UIListLayout", {Padding = UDim.new(0, 8)}, f)
	mk("UIPadding", {PaddingRight = UDim.new(0, 4)}, f)
	pages[name] = f
	tabBtns[name] = {btn = b, bar = bar}
	tabOrder[#tabOrder + 1] = name
	b.Activated:Connect(function() showTab(name) end)
	return f
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(searchBox.Text)
	for _, n in ipairs(tabOrder) do
		tabBtns[n].btn.Visible = (q == "") or (string.find(string.lower(n), q, 1, true) ~= nil)
	end
end)

----------------------------------------------------------------
-- Notifikasi (toast)
----------------------------------------------------------------
local ToastHolder = mk("Frame", {
	Size = UDim2.fromOffset(250, 220), Position = UDim2.new(1, -266, 0, 64), BackgroundTransparency = 1,
}, gui)
mk("UIListLayout", {Padding = UDim.new(0, 6)}, ToastHolder)
local function notify(title, text)
	local old = {}
	for _, c in ipairs(ToastHolder:GetChildren()) do
		if c:IsA("Frame") then old[#old + 1] = c end
	end
	if #old >= 3 then old[1]:Destroy() end
	local t = mk("Frame", {Size = UDim2.new(1, 0, 0, 50), BackgroundColor3 = Color3.fromRGB(32, 32, 38), BorderSizePixel = 0}, ToastHolder)
	corner(t, 10)
	mk("UIStroke", {Color = LINE}, t)
	mk("TextLabel", {
		Size = UDim2.new(1, -40, 0, 20), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1, Text = title,
		TextColor3 = TXT, Font = FONTB, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, t)
	mk("TextLabel", {
		Size = UDim2.new(1, -40, 0, 18), Position = UDim2.fromOffset(12, 26), BackgroundTransparency = 1, Text = text,
		TextColor3 = MUT, Font = FONT, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, t)
	local cb = mk("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -32, 0, 4), BackgroundTransparency = 1,
		Text = "X", TextColor3 = MUT, Font = FONTB, TextSize = 12,
	}, t)
	cb.Activated:Connect(function() t:Destroy() end)
	task.delay(2.5, function() if t.Parent then t:Destroy() end end)
end

----------------------------------------------------------------
-- Komponen (gaya baris: judul + deskripsi + kontrol di kanan)
----------------------------------------------------------------
local function section(page, title)
	local card = mk("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CARD, BorderSizePixel = 0,
	}, page)
	corner(card, 10)
	mk("UIStroke", {Color = LINE}, card)
	mk("UIListLayout", {}, card)
	local head = mk("TextButton", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = 1}, card)
	local dot = mk("Frame", {Size = UDim2.fromOffset(3, 14), Position = UDim2.fromOffset(12, 10), BackgroundColor3 = ACC, BorderSizePixel = 0}, head)
	corner(dot, 2)
	mk("TextLabel", {
		Size = UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(24, 0), BackgroundTransparency = 1, Text = title,
		TextColor3 = TXT, Font = FONTB, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
	}, head)
	local chev = mk("TextLabel", {
		Size = UDim2.fromOffset(24, 34), Position = UDim2.new(1, -30, 0, 0), BackgroundTransparency = 1,
		Text = "▼", TextColor3 = MUT, Font = FONT, TextSize = 10,
	}, head)
	local body = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2}, card)
	mk("UIListLayout", {Padding = UDim.new(0, 5)}, body)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6)}, body)
	local open = false
	body.Visible = false
	chev.Text = "▶"
	head.Activated:Connect(function()
		open = not open
		body.Visible = open
		chev.Text = open and "▼" or "▶"
	end)
	return body
end

-- Baris dasar: judul + deskripsi. Mengembalikan (frame, labelDeskripsi)
-- COMPACT = true: baris satu garis tanpa deskripsi (lebih banyak baris terlihat). Ubah ke false untuk menampilkan deskripsi.
local COMPACT = true

local function item(body, title, desc)
	local showDesc = desc and not COMPACT
	local f = mk("Frame", {Size = UDim2.new(1, 0, 0, showDesc and 54 or 38), BackgroundColor3 = ROW, BorderSizePixel = 0}, body)
	corner(f, 8)
	mk("UIStroke", {Color = LINE}, f)
	mk("TextLabel", {
		Size = UDim2.new(1, -124, 0, 18), Position = UDim2.fromOffset(12, showDesc and 8 or 10), BackgroundTransparency = 1,
		Text = title, TextColor3 = TXT, Font = FONTB, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, f)
	local d
	if showDesc then
		d = mk("TextLabel", {
			Size = UDim2.new(1, -124, 0, 24), Position = UDim2.fromOffset(12, 27), BackgroundTransparency = 1, Text = desc,
			TextColor3 = MUT, Font = FONT, TextSize = 11, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		}, f)
	end
	return f, d
end

-- Slider: ON = garis luar biru tua, OFF = garis abu gelap. Bagian dalam transparan, tombol hitam dengan ring biru tua. Bisa di-tap atau digeser.
local function makeSwitch(parent, pos, onRequest)
	local sw = mk("TextButton", {
		Size = UDim2.fromOffset(48, 24), Position = pos, BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false,
	}, parent)
	corner(sw, 12)
	local line = mk("UIStroke", {Color = Color3.fromRGB(62, 72, 88), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, sw)
	local knob = mk("Frame", {
		Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = BG, BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
	}, sw)
	corner(knob, 9)
	mk("UIStroke", {Color = Color3.fromRGB(22, 92, 180), Thickness = 1.5}, knob)

	local state, startPos, swiped = false, nil, false
	local info = TweenInfo.new(0.15)
	local function paint(v)
		state = v
		TweenService:Create(line, info, {Color = v and Color3.fromRGB(22, 92, 180) or Color3.fromRGB(62, 72, 88)}):Play()
		TweenService:Create(knob, info, {Position = UDim2.fromOffset(v and 27 or 3, 3)}):Play()
	end
	sw.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			startPos, swiped = i.Position, false
		end
	end)
	sw.InputChanged:Connect(function(i)
		if not startPos or swiped then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local d = i.Position - startPos
		if math.abs(d.X) > 10 and math.abs(d.X) > math.abs(d.Y) then
			swiped = true
			local want = d.X > 0
			if want ~= state then onRequest(want) end
		end
	end)
	sw.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			startPos = nil
		end
	end)
	sw.Activated:Connect(function()
		if swiped then swiped = false return end
		onRequest(not state)
	end)
	return paint
end

local function toggle(body, title, desc, cb)
	local f = item(body, title, desc)
	local api, paint = {}, nil
	function api.Set(v, silent)
		paint(v)
		if not silent then cb(v) end
	end
	paint = makeSwitch(f, UDim2.new(1, -60, 0.5, -12), function(v)
		api.Set(v)
		notify(title, v and "Aktif" or "Nonaktif")
	end)
	return api
end

local function numInput(body, title, desc, default, cb)
	local f = item(body, title, desc)
	local tb = mk("TextBox", {
		Size = UDim2.fromOffset(74, 28), Position = UDim2.new(1, -86, 0.5, -14), BackgroundColor3 = CARD,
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

local function slider(body, title, min, max, step, default, suffix, cb)
	local f = mk("Frame", {Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = ROW, BorderSizePixel = 0}, body)
	corner(f, 8)
	mk("UIStroke", {Color = LINE}, f)
	mk("TextLabel", {
		Size = UDim2.new(1, -100, 0, 18), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1, Text = title,
		TextColor3 = TXT, Font = FONTB, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, f)
	local val = mk("TextLabel", {
		Size = UDim2.fromOffset(76, 18), Position = UDim2.new(1, -88, 0, 6), BackgroundTransparency = 1,
		Text = default .. suffix, TextColor3 = ACC, Font = FONTB, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
	}, f)
	local hit = mk("TextButton", {Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 27), BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, f)
	local bar = mk("Frame", {Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3), BackgroundColor3 = LINE, BorderSizePixel = 0}, hit)
	corner(bar, 3)
	local fill = mk("Frame", {Size = UDim2.new((default - min) / (max - min), 0, 1, 0), BackgroundColor3 = ACC, BorderSizePixel = 0}, bar)
	corner(fill, 3)

	local dragging, scroller = false, nil
	local function setFrom(x)
		local r = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		local v = math.clamp(math.floor((min + r * (max - min)) / step + 0.5) * step, min, max)
		fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
		val.Text = v .. suffix
		cb(v)
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			scroller = f:FindFirstAncestorOfClass("ScrollingFrame")
			if scroller then scroller.ScrollingEnabled = false end
			setFrom(i.Position.X)
		end
	end)
	track(UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFrom(i.Position.X)
		end
	end))
	track(UIS.InputEnded:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if scroller then scroller.ScrollingEnabled = true end
		end
	end))
end

local function actionBtn(body, title, desc, text, cb, danger)
	local f = item(body, title, desc)
	local b = mk("TextButton", {
		Size = UDim2.fromOffset(86, 28), Position = UDim2.new(1, -98, 0.5, -14),
		BackgroundColor3 = danger and Color3.fromRGB(205, 52, 62) or ACC, Text = text, TextColor3 = Color3.new(1, 1, 1),
		Font = FONTB, TextSize = 12,
	}, f)
	corner(b, 7)
	b.Activated:Connect(cb)
	return b
end

local refreshers = {}
local function refreshAll() for _, r in ipairs(refreshers) do r() end end
track(Players.PlayerAdded:Connect(function() task.wait(0.5) refreshAll() end))
track(Players.PlayerRemoving:Connect(function(p)
	clearEsp(p)
	espTargets[p] = nil
	if specTarget == p then stopSpectate() end
	task.defer(refreshAll)
end))

----------------------------------------------------------------
-- Panel di tengah layar (di belakang menu, tampil saat menu di-minimize)
----------------------------------------------------------------
local panelToggles = {}
local P_GRAY, P_GREEN, P_RED = Color3.fromRGB(48, 48, 56), Color3.fromRGB(60, 160, 70), Color3.fromRGB(205, 52, 62)

local function panelShell(title)
	local pw = math.clamp(math.floor(vp.X * 0.30), 210, 270)
	local ph = math.clamp(math.floor(vp.Y * 0.72), 200, 300)
	local panel = mk("Frame", {
		Size = UDim2.fromOffset(pw, ph), Position = UDim2.new(0.5, -pw / 2, 0.5, -ph / 2), BackgroundColor3 = BG,
		BorderSizePixel = 0, Visible = false, ClipsDescendants = true, ZIndex = 0,
	}, gui)
	corner(panel, 10)
	mk("UIStroke", {Color = ACC, Thickness = 1.5}, panel)
	local bar = mk("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = TOP, BorderSizePixel = 0}, panel)
	mk("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = title, TextColor3 = TXT,
		Font = FONTB, TextSize = 14,
	}, bar)
	local closeB = mk("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -32, 0, 3), BackgroundTransparency = 1,
		Text = "X", TextColor3 = MUT, Font = FONTB, TextSize = 13,
	}, bar)
	makeDraggable(bar, panel)
	local status = mk("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1,
		Text = "", TextColor3 = Color3.fromRGB(255, 170, 60), Font = FONT, TextSize = 12,
	}, panel)
	local list = mk("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -64), Position = UDim2.fromOffset(6, 60), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = ACC, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, panel)
	mk("UIListLayout", {Padding = UDim.new(0, 5)}, list)
	mk("UIPadding", {PaddingRight = UDim.new(0, 4)}, list)

	local sh = {panel = panel, status = status, list = list, active = false}
	function sh.applyVis() panel.Visible = sh.active and not Main.Visible end
	track(Main:GetPropertyChangedSignal("Visible"):Connect(sh.applyVis))
	function sh.clear()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
	end
	function sh.row(text, order, color)
		local btn = mk("TextButton", {
			Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = color or P_GRAY, Text = text, TextColor3 = TXT, Font = FONT,
			TextSize = 12, AutoButtonColor = true, LayoutOrder = order, TextTruncate = Enum.TextTruncate.AtEnd,
		}, list)
		corner(btn, 6)
		return btn
	end
	function sh.every(fn)
		local acc = 0
		track(RS.Heartbeat:Connect(function(dt)
			if not panel.Visible then return end
			acc = acc + dt
			if acc >= 0.5 then
				acc = 0
				fn()
			end
		end))
	end
	function sh.bind(body, toggleTitle, toggleDesc, onOpen, onClose)
		local api
		api = toggle(body, toggleTitle, toggleDesc, function(v)
			if v then
				for _, o in ipairs(panelToggles) do
					if o.api ~= api and o.active() then o.api.Set(false) end
				end
				sh.active = true
				sh.applyVis()
				if onOpen then onOpen() end
			else
				sh.active = false
				sh.applyVis()
				if onClose then onClose() end
			end
		end)
		panelToggles[#panelToggles + 1] = {api = api, active = function() return sh.active end}
		closeB.Activated:Connect(function() api.Set(false) end)
		return api
	end
	return sh
end

local function playerPanel(body, cfg)
	local sh = panelShell(cfg.title)
	local topBtn
	local entries = {}
	local function dist(p)
		local r, tr = root(), root(p.Character)
		if r and tr then return math.floor((r.Position - tr.Position).Magnitude) end
	end
	local function restyle()
		if topBtn then
			topBtn.BackgroundColor3 = (cfg.topActive and cfg.topActive()) and P_GREEN or P_GRAY
		end
		for p, btn in pairs(entries) do
			local d = dist(p)
			local base = p.Name .. (d and (" (" .. d .. "m)") or "")
			if cfg.isActive and cfg.isActive(p) then
				btn.Text = (cfg.prefix or "") .. base
				btn.BackgroundColor3 = cfg.activeColor or P_RED
			else
				btn.Text = base
				btn.BackgroundColor3 = P_GRAY
			end
		end
		sh.status.Text = cfg.status and cfg.status() or ""
	end
	local function rebuild()
		sh.clear()
		entries = {}
		topBtn = nil
		if cfg.topText then
			topBtn = sh.row(cfg.topText, 0)
			topBtn.Activated:Connect(function()
				cfg.onTop()
				restyle()
			end)
		end
		local order = 1
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				local btn = sh.row(p.Name, order)
				order = order + 1
				entries[p] = btn
				btn.Activated:Connect(function()
					cfg.onPick(p)
					restyle()
				end)
			end
		end
		restyle()
	end
	refreshers[#refreshers + 1] = function()
		if sh.active then rebuild() end
	end
	sh.every(restyle)
	return sh.bind(body, cfg.toggleTitle, cfg.toggleDesc, rebuild, cfg.onClose)
end

-- Banyak posisi tersimpan
local function positionPanel(body)
	local sh = panelShell("SAVED POSITIONS")
	local saved, counter = {}, 0
	local function restyle()
		local r = root()
		for _, e in ipairs(saved) do
			if e.btn and e.btn.Parent then
				local d = r and math.floor((r.Position - e.cf.Position).Magnitude)
				e.btn.Text = e.name .. (d and (" (" .. d .. "m)") or "")
			end
		end
		sh.status.Text = "Saved: " .. #saved
	end
	local function rebuild()
		sh.clear()
		local top = sh.row("+ Save Current Position", 0, P_GREEN)
		top.Activated:Connect(function()
			local r = root()
			if not r then return end
			counter = counter + 1
			saved[#saved + 1] = {name = "Pos " .. counter, cf = r.CFrame}
			notify("Posisi", "Pos " .. counter .. " tersimpan")
			rebuild()
		end)
		for i, e in ipairs(saved) do
			local f = mk("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = i}, sh.list)
			local b = mk("TextButton", {
				Size = UDim2.new(1, -40, 1, 0), BackgroundColor3 = P_GRAY, Text = e.name, TextColor3 = TXT,
				Font = FONT, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd,
			}, f)
			corner(b, 6)
			local x = mk("TextButton", {
				Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -34, 0, 0), BackgroundColor3 = P_RED, Text = "X",
				TextColor3 = Color3.new(1, 1, 1), Font = FONTB, TextSize = 13,
			}, f)
			corner(x, 6)
			e.btn = b
			b.Activated:Connect(function()
				local r = root()
				if r then
					r.CFrame = e.cf
					notify("Teleport", e.name)
				end
			end)
			x.Activated:Connect(function()
				for j, v in ipairs(saved) do
					if v == e then
						table.remove(saved, j)
						break
					end
				end
				rebuild()
			end)
		end
		restyle()
	end
	sh.every(restyle)
	return sh.bind(body, "Toggle Saved Positions", "Save several spots, tap one to teleport there", rebuild)
end

-- Freecam
local function freecamPanel(body)
	local sh = panelShell("FREECAM")
	local api
	local function setStatus() sh.status.Text = "Speed: " .. fcSpeed end
	local function rebuild()
		sh.clear()
		sh.row("Speed +10", 1).Activated:Connect(function()
			fcSpeed = math.min(fcSpeed + 10, 500)
			setStatus()
		end)
		sh.row("Speed -10", 2).Activated:Connect(function()
			fcSpeed = math.max(fcSpeed - 10, 10)
			setStatus()
		end)
		sh.row("Exit Freecam", 3, P_RED).Activated:Connect(function()
			if api then api.Set(false) end
		end)
		setStatus()
	end
	api = sh.bind(body, "Toggle Freecam", "Free camera, move with the joystick (your character stays in place)", function()
		startFreecam()
		rebuild()
	end, function()
		stopFreecam()
	end)
	return api
end

-- Server: rejoin / server hop (tekan dua kali untuk konfirmasi)
local function confirmBtn(body, title, desc, text, action)
	local b
	local pending = false
	b = actionBtn(body, title, desc, text, function()
		if not pending then
			pending = true
			b.Text = "Sure?"
			task.delay(3, function()
				if pending and b.Parent then
					pending = false
					b.Text = text
				end
			end)
		else
			pending = false
			b.Text = text
			action()
		end
	end)
	return b
end

local function rejoin()
	notify("Rejoin", "Masuk ulang...")
	pcall(function()
		if #Players:GetPlayers() <= 1 then
			TeleportService:Teleport(game.PlaceId, LP)
		else
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
		end
	end)
end

local function serverHop()
	notify("Server Hop", "Mencari server...")
	task.spawn(function()
		local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
		local ok, data = pcall(function()
			local raw
			if request then raw = request({Url = url, Method = "GET"}).Body else raw = game:HttpGet(url) end
			return HttpService:JSONDecode(raw)
		end)
		if not (ok and data and data.data) then
			notify("Server Hop", "Gagal mengambil daftar server")
			return
		end
		local pick
		for _, sv in ipairs(data.data) do
			if sv.id ~= game.JobId and sv.playing and sv.maxPlayers and sv.playing < sv.maxPlayers - 1 then
				pick = sv
				break
			end
		end
		if not pick then
			notify("Server Hop", "Tidak ada server lain")
			return
		end
		pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LP) end)
	end)
end

-- Notifikasi pemain masuk / keluar
local jlOn = false
track(Players.PlayerAdded:Connect(function(p)
	if jlOn then notify("Pemain masuk", p.DisplayName .. " (@" .. p.Name .. ")") end
end))
track(Players.PlayerRemoving:Connect(function(p)
	if jlOn then notify("Pemain keluar", p.DisplayName .. " (@" .. p.Name .. ")") end
end))

----------------------------------------------------------------
-- Halaman
----------------------------------------------------------------
local pProfil  = newPage("Profil")
local pPlayer  = newPage("Player")
local pFeature = newPage("Feature")
local pTools   = newPage("Tools")
local pVisual  = newPage("Visual")
local pInvis   = newPage("Invisible")
local pServer  = newPage("Server")

-- Profil (meniru halaman Session User)
do
local function buildProfile()
	local page = pProfil
	local function esc(t) return (tostring(t):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	local function rt(a, b) return '<font color="#8c92a0">' .. a .. '</font> <font color="#ffffff"><b>' .. esc(b) .. '</b></font>' end
	local function card(h)
		local f = mk("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true}, page)
		corner(f, 10)
		mk("UIStroke", {Color = LINE}, f)
		return f
	end
	local function lbl(parent, text, x, y, w, h, size, color, font, align)
		return mk("TextLabel", {
			Size = UDim2.new(0, w, 0, h), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, Text = text,
			TextColor3 = color or TXT, Font = font or FONTB, TextSize = size or 12, RichText = true,
			TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		}, parent)
	end
	local thumb = "rbxthumb://type=%s&id=" .. LP.UserId .. "&w=150&h=150"

	local exec = "Unknown"
	pcall(function()
		if identifyexecutor then
			local n, v = identifyexecutor()
			exec = v and (tostring(n) .. " " .. tostring(v)) or tostring(n)
		end
	end)
	local device = (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "Mobile" or "PC"
	local startT = os.time()
	local function fmtDur(t)
		return string.format("%dd %dh %dmin %dsec", math.floor(t / 86400), math.floor(t % 86400 / 3600), math.floor(t % 3600 / 60), t % 60)
	end

	-- Kartu 1: sambutan
	local c1 = card(98)
	local avP = mk("ImageLabel", {
		Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(14, 17), BackgroundColor3 = BG,
		Image = string.format(thumb, "AvatarHeadShot"),
	}, c1)
	corner(avP, 32)
	mk("UIStroke", {Color = ACC, Thickness = 2}, avP)
	lbl(c1, "Welcome, " .. esc(LP.DisplayName), 92, 10, 260, 22, 16, TXT, FONTB)
	local vActive = lbl(c1, "", 92, 36, 195, 16, 11)
	lbl(c1, rt("Executor :", exec), 92, 54, 195, 16, 11)
	lbl(c1, rt("Device :", device), 92, 72, 195, 16, 11)
	mk("ImageLabel", {
		Size = UDim2.fromOffset(70, 84), Position = UDim2.new(1, -84, 0.5, -42), BackgroundTransparency = 1,
		Image = string.format(thumb, "Avatar"), ScaleType = Enum.ScaleType.Fit, ImageTransparency = 0.1,
	}, c1)

	-- Kartu 2: kondisi server
	local c2 = card(138)
	lbl(c2, "Condition Server", 14, 10, 240, 22, 15, TXT, FONTB)
	local vCpu = lbl(c2, "", 14, 42, 220, 16, 12)
	local vGpu = lbl(c2, "", 14, 64, 220, 16, 12)
	local vPing = lbl(c2, "", 14, 86, 220, 16, 12)
	local vMem = lbl(c2, "", 14, 108, 220, 16, 12)
	local vFps = lbl(c2, "0", 0, 48, 0, 44, 36, TXT, FONTB, Enum.TextXAlignment.Center)
	vFps.Size = UDim2.new(0, 110, 0, 44); vFps.Position = UDim2.new(1, -130, 0, 44)
	local fpsCap = lbl(c2, "FPS", 0, 0, 110, 18, 13, MUT, FONT, Enum.TextXAlignment.Center)
	fpsCap.Position = UDim2.new(1, -130, 0, 90)

	-- Kartu 3: game saat ini
	local c3 = card(84)
	mk("ImageLabel", {
		Size = UDim2.new(0.6, 0, 1, 0), Position = UDim2.new(0.4, 0, 0, 0), BackgroundTransparency = 1,
		Image = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=256&h=256", ScaleType = Enum.ScaleType.Crop,
		ImageTransparency = 0.45,
	}, c3)
	local fade = mk("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = CARD, BorderSizePixel = 0}, c3)
	mk("UIGradient", {Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0), NumberSequenceKeypoint.new(1, 1),
	})}, fade)
	lbl(c3, "Current Game :", 14, 10, 200, 16, 12, MUT, FONT)
	local vGame = lbl(c3, tostring(game.Name), 14, 27, 300, 22, 17, TXT, FONTB)
	local vUsers = lbl(c3, "", 14, 56, 300, 16, 12)
	task.spawn(function()
		local ok, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
		if ok and info and info.Name and vGame.Parent then vGame.Text = esc(info.Name) end
	end)

	-- Kartu 4: update logs
	local logs = {
		"[+] Player: WalkSpeed, Infinite Jump & Power Jump",
		"[+] Feature: Fly, Walk Fling, Noclip, Anti-Void & Anti-AFK",
		"[+] Tools: Spectator, Teleport, Posisi & Freecam",
		"[+] Visual: ESP target, tracer, health, box & lighting",
		"[+] Server: Rejoin, Server Hop & join/leave alerts",
		"[+] Invisible (dari Infinite Yield)",
	}
	local c4 = card(14 + 24 + 10 + 1 + 12 + 22 + 6 + #logs * 22 + 14)
	lbl(c4, "Update Logs", 14, 12, 240, 22, 15, TXT, FONTB)
	mk("Frame", {Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 46), BackgroundColor3 = LINE, BorderSizePixel = 0}, c4)
	local dot = mk("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(16, 64), BackgroundColor3 = ACC, BorderSizePixel = 0}, c4)
	corner(dot, 6)
	lbl(c4, '<font color="#1e90ff">v1.0.0</font> <font color="#8c92a0"> - 18 Dec 2026</font>', 38, 59, 300, 22, 13, TXT, FONTB)
	mk("Frame", {
		Size = UDim2.fromOffset(2, #logs * 22 + 4), Position = UDim2.fromOffset(21, 80), BackgroundColor3 = LINE, BorderSizePixel = 0,
	}, c4)
	for i, t in ipairs(logs) do
		lbl(c4, '<font color="#8c92a0">&gt;</font>  ' .. esc(t), 38, 82 + (i - 1) * 22, 325, 20, 12, TXT, FONTB)
	end

	-- Update berkala
	local function perf(name)
		local ok, v = pcall(function() return Stats.PerformanceStats[name]:GetValue() end)
		return ok and v or nil
	end
	local function getPing()
		local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		if ok and v then return v end
		local ok2, p = pcall(function() return LP:GetNetworkPing() * 1000 end)
		return ok2 and p or nil
	end
	local fpsAcc, fpsN, tmr = 0, 0, 1
	track(RS.Heartbeat:Connect(function(dt)
		fpsAcc = fpsAcc + dt; fpsN = fpsN + 1; tmr = tmr + dt
		if tmr < 1 then return end
		local avgMs = fpsAcc / fpsN * 1000
		local cpu, gpu, ping = perf("CPU"), perf("GPU"), getPing()
		local okM, mem = pcall(function() return Stats:GetTotalMemoryUsageMb() end)
		vActive.Text = rt("User Active :", "Duration " .. fmtDur(os.time() - startT))
		vCpu.Text = rt("CPU", string.format("%.2f ms", cpu or avgMs))
		vGpu.Text = rt("GPU", gpu and string.format("%.2f ms", gpu) or "-")
		vPing.Text = rt("Ping", ping and string.format("%.0f ms", ping) or "-")
		vMem.Text = rt("Memory", okM and string.format("%.1f MB", mem) or "-")
		vFps.Text = tostring(math.floor(fpsN / fpsAcc + 0.5))
		vUsers.Text = rt("Active Users :", #Players:GetPlayers() .. " / " .. Players.MaxPlayers .. " Players")
		fpsAcc, fpsN, tmr = 0, 0, 0
	end))
end
buildProfile()
end

-- Player
do
	local ws = section(pPlayer, "Walk Speed")
	toggle(ws, "WalkSpeed", "Enable custom walking speed", function(v)
		wsOn = v
		local h = hum()
		if v then wsOrig = (h and h.WalkSpeed) or 16 elseif h then h.WalkSpeed = wsOrig end
	end)
	numInput(ws, "Speed", "Walk speed value (0 - 500)", wsValue, function(n) wsValue = math.clamp(n, 0, 500) end)

	local jp = section(pPlayer, "Jump Settings")
	toggle(jp, "Infinite Jump", "Jump again while in the air", function(v) ijOn = v end)
	toggle(jp, "Power Jump", "Enable custom jump power", function(v)
		pjOn = v
		local h = hum()
		if v then
			if h then pjOrig, pjOrigUse = h.JumpPower, h.UseJumpPower end
		elseif h then
			h.UseJumpPower = pjOrigUse
			h.JumpPower = pjOrig
		end
	end)
	numInput(jp, "Jump Power", "Jump power value (0 - 1000)", pjValue, function(n) pjValue = math.clamp(n, 0, 1000) end)

	local cw = section(pPlayer, "Camera & World")
	toggle(cw, "Custom FOV", "Change the camera field of view", function(v)
		fovOn = v
		local cam = Workspace.CurrentCamera
		if v then
			if cam then fovOrig = cam.FieldOfView end
		elseif cam then
			cam.FieldOfView = fovOrig
		end
	end)
	numInput(cw, "FOV", "Field of view value (30 - 120)", fovValue, function(n) fovValue = math.clamp(n, 30, 120) end)
	toggle(cw, "Custom Gravity", "Change the world gravity", function(v)
		gravOn = v
		if v then gravOrig = Workspace.Gravity else Workspace.Gravity = gravOrig end
	end)
	numInput(cw, "Gravity", "Gravity value (0 - 500, normal is about 196)", gravValue, function(n) gravValue = math.clamp(n, 0, 500) end)
end

-- Feature
do
	local fl = section(pFeature, "Fly")
	toggle(fl, "Fly", "Fly freely, look up or down to change height", function(v)
		flyOn = v
		if v then startFly() else stopFly() end
	end)
	numInput(fl, "Fly Speed", "Flying speed (1 - 500)", flySpeed, function(n) flySpeed = math.clamp(n, 1, 500) end)

	local vf = section(pFeature, "Vehicle Fly")
	toggle(vf, "Vehicle Fly", "Fly the vehicle you are sitting in", function(v)
		vfOn = v
		if not v then stopVF() end
	end)
	numInput(vf, "Vehicle Speed", "Vehicle flying speed (1 - 500)", vfSpeed, function(n) vfSpeed = math.clamp(n, 1, 500) end)

	local mv = section(pFeature, "Movement Hacks")
	toggle(mv, "Noclip", "Pass through walls and other solid objects", function(v)
		if v then npOn = true else stopNoclip() end
	end)
	toggle(mv, "Walk Fling", "Fling players you touch while walking, no spinning", function(v)
		if v then startFling() else stopFling() end
	end)

	local sf = section(pFeature, "Safety")
	toggle(sf, "Anti-Void", "Return to your last safe spot if you fall into the void", function(v)
		avOn = v
		if not v then avSafe = nil end
	end)
	toggle(sf, "Anti-AFK", "Prevent being kicked for idling", function(v) setAntiAfk(v) end)
end

-- Tools
do
	local RED = Color3.fromRGB(205, 52, 62)

	local sp = section(pTools, "Spectator")
	playerPanel(sp, {
		title = "SPECTATOR", toggleTitle = "Toggle Spectator Mode", toggleDesc = "Show the spectator panel, tap a player to watch",
		topText = "Self (Unlock Target)", topActive = function() return specTarget == nil end,
		onTop = function() stopSpectate() end,
		onPick = function(p)
			if specTarget == p then stopSpectate() else spectate(p) end
		end,
		isActive = function(p) return specTarget == p end, prefix = "[LOCKED] ", activeColor = RED,
		status = function() return "Target: " .. (specTarget and specTarget.Name or "Self") end,
		onClose = function() stopSpectate() end,
	})

	local tpc = section(pTools, "Teleport")
	playerPanel(tpc, {
		title = "TELEPORT", toggleTitle = "Toggle Teleport Mode", toggleDesc = "Show the player list, tap a player to teleport",
		onPick = function(p)
			teleportTo(p)
			notify("Teleport", "Ke " .. p.Name)
		end,
		status = function() return "Tap a player to teleport" end,
	})

	local sv = section(pTools, "Saved Positions")
	positionPanel(sv)

	local fc = section(pTools, "Freecam")
	freecamPanel(fc)
end

-- Invisible (satu mode toggle: kotak kecil dengan slider)
do
	local inv = section(pInvis, "Invisible")
	local modeOn, busy = false, false

	-- Kotak kecil: tulisan "Invisible" di kiri, slider di kanan
	local box = mk("Frame", {
		Size = UDim2.fromOffset(190, 40), Position = UDim2.new(0.5, -95, 0, 18), BackgroundColor3 = BG,
		BorderSizePixel = 0, Visible = false,
	}, gui)
	corner(box, 10)
	mk("UIStroke", {Color = ACC, Thickness = 1.5}, box)
	local handle = mk("TextButton", {
		Size = UDim2.new(1, -90, 1, 0), BackgroundTransparency = 1, Text = "Invisible", TextColor3 = TXT,
		Font = FONTB, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
	}, box)
	mk("UIPadding", {PaddingLeft = UDim.new(0, 14)}, handle)
	makeDraggable(handle, box)
	local paint
	local function restyle()
		if paint then paint(invisOn or busy) end
	end
	local function applyVis() box.Visible = modeOn and not Main.Visible end
	track(Main:GetPropertyChangedSignal("Visible"):Connect(applyVis))

	local function setInvis(v)
		if busy then return end
		if v then
			busy = true
			task.spawn(function()
				local ok, res = pcall(startInvisible)
				if ok and res then
					if Workspace.StreamingEnabled then
						notify("Invisible", "Mode streaming: bersembunyi di dekat sini")
					end
				else
					notify("Invisible", "Gagal mengaktifkan, coba lagi")
				end
				busy = false
				restyle()
			end)
		else
			stopInvisible()
		end
		restyle()
	end
	paint = makeSwitch(box, UDim2.new(1, -60, 0.5, -12), setInvis)

	toggle(inv, "Toggle Invisible Mode", "Quick switch box, no need to open the menu", function(v)
		modeOn = v
		applyVis()
		if not v and invisOn then stopInvisible() end
		restyle()
	end)

	invisStopped = function()
		restyle()
		notify("Invisible", "Berhenti (karakter mati atau jatuh ke void)")
	end
end

-- Server
do
	local srv = section(pServer, "Server")
	confirmBtn(srv, "Rejoin", "Rejoin this server (tap twice)", "Rejoin", rejoin)
	confirmBtn(srv, "Server Hop", "Move to another public server (tap twice)", "Hop", serverHop)
	toggle(srv, "Join / Leave Alerts", "Notify when players join or leave", function(v) jlOn = v end)
end

-- Visual
do
	local function espSettings(sec, cfg)
		mk("TextLabel", {
			Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "Settings", TextColor3 = MUT,
			Font = FONTB, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		}, sec)
		slider(sec, "Color Strength", 0, 100, 5, cfg.strength, "%", function(n) cfg.strength = n end)
		toggle(sec, "Show Name", "Show the name", function(v) cfg.name = v end).Set(cfg.name, true)
		toggle(sec, "Show Distance", "Show the distance", function(v) cfg.dist = v end).Set(cfg.dist, true)
	end

	local es = section(pVisual, "ESP")
	toggle(es, "Player ESP", "Highlight all players with name and distance", function(v)
		espOn = v
	end)
	playerPanel(es, {
		title = "TARGET ESP", toggleTitle = "Select ESP Targets", toggleDesc = "ESP only on the players you pick (tap again to remove)",
		topText = "Clear All Targets", topActive = function() return next(espTargets) == nil end,
		onTop = function()
			for k in pairs(espTargets) do espTargets[k] = nil end
		end,
		onPick = function(p)
			if espTargets[p] then espTargets[p] = nil else espTargets[p] = true end
		end,
		isActive = function(p) return espTargets[p] == true end, prefix = "[ESP] ", activeColor = Color3.fromRGB(40, 120, 220),
		status = function()
			local n = 0
			for _ in pairs(espTargets) do n = n + 1 end
			return "Targets: " .. n
		end,
	})
	toggle(es, "ESP Tracer", "Line from the screen bottom to each ESP player", function(v) espTracer = v end)
	toggle(es, "ESP Health Bar", "Show a health bar under each name", function(v) espHealth = v end)
	toggle(es, "ESP Box", "Draw a box around each ESP player", function(v) espBox = v end)
	espSettings(es, espCfg.player)

	local ie = section(pVisual, "Item ESP")
	toggle(ie, "Item ESP", "Mark items you can interact with, click, or hold", function(v)
		itemEsp.setOn(v)
	end)
	slider(ie, "Max Distance", 10, 1000, 10, espCfg.item.range, "m", function(n) espCfg.item.range = n end)
	do
		local sh = panelShell("TARGET ITEM")
		local rows = {}
		sh.bind(ie, "Item List", "Open the item list panel", function() itemEsp.setList(true) end, function() itemEsp.setList(false) itemEsp.clearTarget() end)
		sh.row("Clear Target", 0, P_GREEN).Activated:Connect(function() itemEsp.clearTarget() end)
		itemEsp.render = function(list)
			local keep = {}
			for _, it in ipairs(list) do
				keep[it.obj] = true
				local b = rows[it.obj]
				if not b then
					local obj = it.obj
					b = sh.row("", 1)
					b.Activated:Connect(function() itemEsp.pick(obj) end)
					rows[obj] = b
				end
				local picked = itemEsp.target == it.obj
				b.Text = (picked and "▶ " or "") .. it.text
				b.BackgroundColor3 = picked and Color3.fromRGB(110, 70, 220) or P_GRAY
				b.LayoutOrder = it.order + 1
			end
			for obj, b in pairs(rows) do
				if not keep[obj] then b:Destroy() rows[obj] = nil end
			end
			sh.status.Text = itemEsp.target and (itemEsp.noPath and "Jalur tidak ketemu" or "Target: 1") or "Target: 0"
		end
	end
	espSettings(ie, espCfg.item)

	local lt = section(pVisual, "Lighting")
	toggle(lt, "Fullbright", "Remove darkness and shadows", function(v)
		if v then saveFB() else restoreFB() end
		fbOn = v
	end)
	toggle(lt, "No Fog", "Remove fog from the map", function(v)
		if v then saveNF() else restoreNF() end
		nfOn = v
	end)
	numInput(lt, "Time of Day", "Set the hour (0 - 24)", 14, function(n) Lighting.ClockTime = math.clamp(n, 0, 24) end)
	actionBtn(lt, "Day", "Set the time to day", "Day", function() Lighting.ClockTime = 14 end)
	actionBtn(lt, "Night", "Set the time to night", "Night", function() Lighting.ClockTime = 0 end)
end

----------------------------------------------------------------
-- Tutup & cleanup
----------------------------------------------------------------
local function cleanup()
	pcall(stopInvisible)
	local wasWs, wasPj = wsOn, pjOn
	wsOn, ijOn, pjOn, espOn, vfOn, flyOn = false, false, false, false, false, false
	local h0 = hum()
	if wasWs and h0 then pcall(function() h0.WalkSpeed = wsOrig end) end
	if wasPj and h0 then pcall(function() h0.UseJumpPower = pjOrigUse; h0.JumpPower = pjOrig end) end
	stopFly(); stopVF(); stopNoclip(); stopFling(); stopSpectate(); stopFreecam(); clearAllEsp(); itemEsp.stop()
	setAntiAfk(false)
	avOn = false
	espTracer, espHealth, espBox, jlOn = false, false, false, false
	for k in pairs(espTargets) do espTargets[k] = nil end
	if fovOn and Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = fovOrig end
	fovOn = false
	if gravOn then Workspace.Gravity = gravOrig end
	gravOn = false
	if fbOn then restoreFB() end
	if nfOn then restoreNF() end
	fbOn, nfOn = false, false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	if gui then gui:Destroy() end
	if lineGui then lineGui:Destroy() end
	genv.CULEX_UTIL_CLEANUP = nil
end
genv.CULEX_UTIL_CLEANUP = cleanup

-- Dialog konfirmasi tutup menu
local Confirm = mk("Frame", {
	Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
	BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 100,
}, gui)
local dlg = mk("Frame", {
	Size = UDim2.fromOffset(300, 142), Position = UDim2.new(0.5, -150, 0.5, -71), BackgroundColor3 = BG,
	BackgroundTransparency = 0.05, BorderSizePixel = 0,
}, Confirm)
corner(dlg, 12)
mk("UIStroke", {Color = ACC, Thickness = 1.5}, dlg)
mk("TextLabel", {
	Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 10), BackgroundTransparency = 1,
	Text = "Tutup Menu", TextColor3 = ACC, Font = FONTB, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
}, dlg)
mk("TextLabel", {
	Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 38), BackgroundTransparency = 1,
	Text = "Apakah kamu setuju untuk menutup menu script?", TextColor3 = TXT, Font = FONT, TextSize = 13,
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, dlg)
local yesB = mk("TextButton", {
	Size = UDim2.new(0.5, -18, 0, 34), Position = UDim2.new(0, 12, 1, -46), BackgroundColor3 = Color3.fromRGB(205, 52, 62),
	Text = "Yes", TextColor3 = Color3.new(1, 1, 1), Font = FONTB, TextSize = 14,
}, dlg)
corner(yesB, 8)
local noB = mk("TextButton", {
	Size = UDim2.new(0.5, -18, 0, 34), Position = UDim2.new(0.5, 6, 1, -46), BackgroundColor3 = Color3.fromRGB(48, 48, 56),
	Text = "No", TextColor3 = TXT, Font = FONTB, TextSize = 14,
}, dlg)
corner(noB, 8)
btnClose.Activated:Connect(function() Confirm.Visible = true end)
noB.Activated:Connect(function() Confirm.Visible = false end)
yesB.Activated:Connect(function()
	Confirm.Visible = false
	cleanup()
end)

showTab("Profil")
