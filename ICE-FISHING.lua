-- services
local Players, RS, VIM, VU, GS, UIS, TP = game:GetService("Players"),
	game:GetService("RunService"),
	game:GetService("VirtualInputManager"),
	game:GetService("VirtualUser"),
	game:GetService("GuiService"),
	game:GetService("UserInputService"),
	game:GetService("TeleportService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local env = (typeof(getgenv) == "function" and getgenv()) or _G

-- shorthands
local E, U, O, V2, RGB = Enum, UDim2.new, UDim2.fromOffset, Vector2.new, Color3.fromRGB
local FB, FN, FC, XL, XC, XR = E.Font.GothamBold,
	E.Font.Gotham,
	E.Font.Code,
	E.TextXAlignment.Left,
	E.TextXAlignment.Center,
	E.TextXAlignment.Right

-- ------------------------------------------------------------
-- core: the autofish engine
-- ------------------------------------------------------------
do
	-- one instance at a time: stop the previous run first
	pcall(function() if env.AUTOFISH_KILL then env.AUTOFISH_KILL() end end)
	pcall(function()
		local o = pg:FindFirstChild("AutofishUI")
		if o then o:Destroy() end
	end)
	local dead, conns = false, {}

	local function cn(s, f)
		local c = s:Connect(f)
		conns[#conns + 1] = c
		return c
	end

	-- settings
	local C = {
		MAX_X = 0.45,
		MIN_BAND = 1.5, BAND = 0.05,
		LEAD = 0.07,
		SMOOTH = 0.6, JUMP = 30,
		TAP = true, TAP_ZONE = 0.8, TAP_CD = 0.25,
RESCAN = 0.1,
		INVERT = false, -- true jika arah terbalik
		TAP_AREAS = {{0.032, 0.951}, {0.972, 0.937}}, -- area klik (rasio layar): sudut kiri-bawah & kanan-bawah
		VCLICK = false, -- true = klik lewat VIM, kursor executor tidak dipakai
		AUTO_START = true, START_WAIT = 2.5, START_RETRY = 4,
		RECAST = 45, STUCK = 8,
		HIDE_CURSOR = false,
		KEY = E.KeyCode.K, -- tombol ON/OFF di keyboard (nil = tidak ada)
		AFK = true,
		LABEL = true,
		MENU = 0.9, -- ukuran menu (0.6-1.4), bisa diubah juga dari menu
		AFK_MIN = 40, AFK_MAX = 90,
		REJOIN = true, REJOIN_FILE = "autofish_all.lua",
	}

	-- on-screen status label (errors end up here too)
	local gui, status
	pcall(function()
		gui = Instance.new("ScreenGui")
		gui.Name = "AutofishUI"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 999
		gui.IgnoreGuiInset = true
		gui.Parent = pg
		status = Instance.new("TextButton")
		status.AutoButtonColor = false
		status.AnchorPoint = V2(0.5, 0)
		status.Position = U(0.5, 0, 0, 40)
		status.Size = O(230, 15)
		status.BackgroundColor3 = RGB(0, 0, 0)
		status.BackgroundTransparency = 0.6
		status.TextColor3 = RGB(255, 255, 255)
		status.Font = FN
		status.TextSize = 10
		status.Text = "Autofish: memuat..."
		status.Parent = gui
	end)

	local function setStatus(t)
		pcall(function() status.Text = "Autofish: " .. tostring(t) end)
	end

	local function log(...)
		local p = {}
		for _, v in ipairs({...}) do p[#p + 1] = tostring(v) end
		local t = table.concat(p, " ")
		warn("[Autofish] " .. t)
		setStatus(t)
	end
	local okMain, errMain = pcall(function()
		local enabled, holding, holdVia = true, false, nil
		local oz, wz, root, rootMiss, hadGauge
		local now0 = os.clock()
		local lastScan, lastSeen, lastStart, lastRecast, lastMoved = 0, now0, 0, 0, now0
		local lastOY, lastWY, oPrev, wPrev, wVel, lastRise = 0, 0, 0, 0, 0, 0
		local holdStart, lastMouse, lastTap, lastInj = 0, 0, 0, 0
		local tapped, tapBusy, prevRel = false, false, nil
		local origIcon = UIS.MouseIconEnabled
		local taps, rounds, hits, t0 = 0, 0, 0, os.clock()
		rootMiss = 0

		local function isOrange(c)
			return c.R >= 0.65 and c.G >= 0.2 and c.G <= 0.85 and c.B <= 0.35
		end

		local function isWhite(c) return c.R >= 0.9 and c.G >= 0.9 and c.B >= 0.9 end

		local function visible(o)
			local c = o
			while c and c ~= pg do
				if c:IsA("GuiObject") and not c.Visible then return false end
				if c:IsA("ScreenGui") and not c.Enabled then return false end
				c = c.Parent
			end
			return c == pg
		end

		-- cursor
		local function applyCursor()
			if C.HIDE_CURSOR and enabled then
				if UIS.MouseIconEnabled then UIS.MouseIconEnabled = false end
			elseif UIS.MouseIconEnabled ~= origIcon then
				UIS.MouseIconEnabled = origIcon
			end
		end
		cn(UIS:GetPropertyChangedSignal("MouseIconEnabled"), function()
			if C.HIDE_CURSOR and enabled and UIS.MouseIconEnabled then
				UIS.MouseIconEnabled = false
			end
		end)

		-- input: clicks only land on the marked areas, the cursor is pinned before every press and release
		local areaI, curX, curY = 1, 0, 0

		local function areaPt()
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or V2(1920, 1080)
			local a = C.TAP_AREAS[areaI]
			return vp.X * a[1], vp.Y * a[2]
		end

		local function safePt() return areaPt() end

		local function pin()
			if curX > 0 and typeof(mousemoveabs) == "function" then
				pcall(mousemoveabs, curX, curY)
			end
		end

		local function pressDown() end
local function pressUp() end
local function setHold(s)
			if s == holding then return end
			holding = s
			if s then
				holdStart = os.clock()
				pressDown()
			else
				pressUp()
			end
		end

		local function forceRelease()
			holding = false
			pressUp()
			holdVia = nil
		end
		env.AUTOFISH_KILL = function()
			dead = true
			pcall(function() if env.AFMENU_KILL then env.AFMENU_KILL() end end)
			env.AF = nil
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
			pcall(forceRelease)
			pcall(function() UIS.MouseIconEnabled = origIcon end)
			pcall(function() gui:Destroy() end)
		end

		-- give chat focus back if a synthetic click stole it
		cn(UIS.TextBoxFocused, function(t)
			local c
			c = t.FocusLost:Connect(function(en)
				c:Disconnect()
				if not en and not dead and os.clock() - lastInj < 0.25 then
					task.defer(function() pcall(function() t:CaptureFocus() end) end)
				end
			end)
		end)

		-- gui buttons (start / stop fishing)
		local function findBtn(exact)
			for _, d in ipairs(pg:GetDescendants()) do
				if (d:IsA("TextButton") or d:IsA("TextLabel")) and visible(d) then
					local t = string.lower((d.Text:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")))
					if t == exact then
						return (d:IsA("GuiButton") and d) or d:FindFirstAncestorWhichIsA("GuiButton") or d
					end
				end
			end
		end

		local function clickGui(o)
			forceRelease()
			if typeof(firesignal) == "function" and o:IsA("GuiButton") then
				if pcall(function()
					firesignal(o.MouseButton1Down)
					firesignal(o.MouseButton1Click)
					firesignal(o.Activated)
					end) then
					return
				end
			end
			local p, s = o.AbsolutePosition, o.AbsoluteSize
			if s.X < 4 or s.Y < 4 then return end
			local x, y = p.X + s.X / 2, p.Y + s.Y / 2 + GS:GetGuiInset().Y
			if typeof(mousemoveabs) == "function" then pcall(mousemoveabs, x, y) end
			pcall(function()
				VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
				task.wait(0.06)
				VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
			end)
		end

		local function startFishing()
			if findBtn("stop fishing") then return end
			local b = findBtn("start fishing")
			if b then
				log("Start Fishing")
				clickGui(b)
			end
		end

		local function recast()
			local b = findBtn("stop fishing")
			if b then
				log("Recast")
				clickGui(b)
				task.wait(1.2)
				startFishing()
			end
		end

		-- gauge detection
		local function scan(r, sw)
			local os_, ws = {}, {}
			for _, d in ipairs(r:GetDescendants()) do
				if d:IsA("Frame") and d.BackgroundTransparency < 0.5 then
					local s, p = d.AbsoluteSize, d.AbsolutePosition
					if s.X >= 6 and s.Y >= 2 and (p.X + s.X / 2) <= sw * C.MAX_X then
						local c = d.BackgroundColor3
						if s.Y >= 20 and isOrange(c) and visible(d) then
							os_[#os_ + 1] = d
						elseif s.Y <= 16 and isWhite(c) and visible(d) then
							ws[#ws + 1] = d
						end
					end
				end
			end
			for _, o in ipairs(os_) do
				local ox, ow = o.AbsolutePosition.X, o.AbsoluteSize.X
				for _, w in ipairs(ws) do
					local wx = w.AbsolutePosition.X + w.AbsoluteSize.X / 2
					if wx >= ox - 20 and wx <= ox + ow + 20 then return o, w end
				end
			end
		end

		local function valid(o) return o and o.Parent and o.AbsoluteSize.X > 0 and visible(o) end

		local function dropGauge(why)
			if hadGauge then log("Gauge lepas:", why) end
			if why == "hilang" then rounds = rounds + 1 end
			hadGauge = false
			oz, wz = nil, nil
			forceRelease()
		end

		local function setEnabled(v)
			enabled = v
			if not v then
				forceRelease()
				oz, wz, hadGauge = nil, nil, false
			else
				lastSeen = os.clock()
			end
			applyCursor()
			log(v and "ON" or "OFF")
		end
		pcall(function() status.Activated:Connect(function() setEnabled(not enabled) end) end)
		if C.KEY then
			cn(UIS.InputBegan, function(i, gp)
				if not gp and i.KeyCode == C.KEY then setEnabled(not enabled) end
			end)
		end

		local clicks, tapLine, scanAt = {}, nil, 0
local seen = setmetatable({}, {__mode = "k"})
-- main loop
		local function step(dt)
			if not enabled then return end
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or V2(1920, 1080)
			local now = os.clock()
			if not (valid(oz) and valid(wz)) then
				if oz or wz then dropGauge("hilang") end
				if holding then forceRelease() end
				if now - lastScan < C.RESCAN then return end
				lastScan = now
				local r = (root and root.Parent) and root or pg
				oz, wz = scan(r, vp.X)
				if not oz and r ~= pg then
					rootMiss = rootMiss + 1
					if rootMiss >= 8 then root, rootMiss = nil, 0 end
				end
				if oz then
					rootMiss = 0
					root = oz:FindFirstAncestorWhichIsA("ScreenGui") or root
					hadGauge = true
					lastSeen = now
					lastMoved = now
					lastOY, lastWY = oz.AbsolutePosition.Y, wz.AbsolutePosition.Y
					oPrev = lastOY + oz.AbsoluteSize.Y / 2
					wPrev = lastWY + wz.AbsoluteSize.Y / 2
					wVel, lastRise = 0, now
					tapped, tapBusy, prevRel = false, false, nil
					log("Gauge ditemukan")
					return
				end
				local idle = now - lastSeen
				if C.AUTO_START and idle >= C.START_WAIT and now - lastStart >= C.START_RETRY then
					lastStart = now
					task.spawn(startFishing)
				end
				if C.RECAST > 0 and idle >= C.RECAST and now - lastRecast >= C.RECAST then
					lastRecast = now
					lastSeen = now
					task.spawn(recast)
				end
				return
			end
			lastSeen = now
			local oY, wY = oz.AbsolutePosition.Y, wz.AbsolutePosition.Y
			if math.abs(oY - lastOY) > 0.5 or math.abs(wY - lastWY) > 0.5 then
				lastMoved = now
				lastOY, lastWY = oY, wY
			elseif now - lastMoved > C.STUCK then
				dropGauge("macet")
				lastMoved = now
				return
			end
			local oH = oz.AbsoluteSize.Y
			local oC = oY + oH / 2
			local wC = wY + wz.AbsoluteSize.Y / 2
			wVel = wVel + ((wC - wPrev) / math.max(dt, 1 / 240) - wVel) * C.SMOOTH
			if math.abs(oC - oPrev) > math.max(C.JUMP, oH * 0.5) then
				lastRise = now
				tapped, prevRel = false, nil
				hits = hits + 1
				log("Zona pindah")
			end
			oPrev, wPrev = oC, wC

			local g = pg:FindFirstChild("FishGameTemplate")
local line = g and g:FindFirstChild("TargetLine", true)
local target = line and line.Parent:FindFirstChild("Target")
if not (C.TAP and target and target.Visible and line.Visible) then
	tapLine = nil
	return
end
if line ~= tapLine or (#clicks == 0 and now - scanAt > 0.5) then
	tapLine, scanAt, clicks = line, now, {}
	for _, f in ipairs(getgc()) do
		if type(f) == "function" and islclosure(f) then
			local s, n = debug.info(f, "sn")
			if n == "OnClick" and s:match("FishGame$") then clicks[#clicks + 1] = f end
		end
	end
end
local p = target:FindFirstChild("Perfect")
local half = target.Size.Y.Scale / 2 * (p and p.Size.Y.Scale or 0.4)
if math.abs(line.Position.Y.Scale - target.Position.Y.Scale) > half * C.TAP_ZONE then return end
if #clicks == 0 or now - lastTap < C.TAP_CD then return end
lastTap, taps = now, taps + 1
for _, f in ipairs(clicks) do
	task.spawn(function()
		pcall(setthreadidentity, 2)
		pcall(f)
	end)
end
end
local function applyAll()
			applyCursor()
			pcall(function() status.Visible = C.LABEL end)
		end
		local lastErr, lastCur = nil, 0
		cn(RS.Heartbeat, function(dt)
			local ok, e = pcall(step, dt)
			if not ok and e ~= lastErr then
				lastErr = e
				log("ERROR:", e)
			end
			lastCur = lastCur + dt
			if lastCur > 1 then
				lastCur = 0
				pcall(applyAll)
			end
		end)

		-- anti-afk
		local function afkPulse()
	if not C.AFK then return end
	pcall(function() VU:CaptureController() VU:ClickButton2(V2()) end)
end
cn(lp.Idled, function() task.spawn(afkPulse) end)
		task.spawn(function()
			while not dead do
				task.wait(math.random(C.AFK_MIN, C.AFK_MAX))
				if dead then break end
				
			end
		end)

		-- auto rejoin
		local rejoining = false

		local function rejoin()
			if dead or rejoining or not C.REJOIN then return end
			rejoining = true
			log("Terputus, rejoin...")
			local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
			if q then
	pcall(q, 'loadstring(game:HttpGet("https://raw.githubusercontent.com/Culex-dev/LAZARUS/refs/heads/main/ICE-FISHING.lua"))()')
end
task.wait(3)
			pcall(function() TP:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
			task.wait(10)
			pcall(function() TP:Teleport(game.PlaceId, lp) end)
			task.wait(15)
			rejoining = false
		end
		task.spawn(function()
			pcall(function()
				cn(GS.ErrorMessageChanged, function()
					local m = GS:GetErrorMessage()
					if m and m ~= "" then task.spawn(rejoin) end
				end)
			end)
			pcall(function()
				local g = game:GetService("CoreGui"):WaitForChild("RobloxPromptGui", 15)
				local ov = g and g:WaitForChild("promptOverlay", 15)
				if ov then
					cn(ov.ChildAdded, function(c) if c.Name == "ErrorPrompt" then task.spawn(rejoin) end end)
				end
			end)
		end)

		-- api used by the menu
		env.AF = {C = C, set = setEnabled, apply = applyAll, rejoin = rejoin, kill = env.AUTOFISH_KILL, log = log, status = status,
			get = function()
				return {on = enabled, gauge = hadGauge, taps = taps, rounds = rounds, hits = hits, t0 = t0}
		end}
		applyAll()
		forceRelease()
		task.delay(2, function()
			if dead then return end
			log("siap | kursor " .. (UIS.MouseIconEnabled and "TERLIHAT" or "tersembunyi") .. " | AFK " .. (C.AFK and "on" or "off") .. " | rejoin " .. (C.REJOIN and "on" or "off"))
		end)
	end)
	if not okMain then log("ERROR FATAL:", errMain) end
end

-- ------------------------------------------------------------
-- menu: ui, tabs and session stats
-- ------------------------------------------------------------
do
	local AF = env.AF
	local C = AF.C
	C.MENU = C.MENU or 0.9
	local M = {COLOR = C.LOGO_COLOR or Color3.new(0, 0, 0), ASSET = ""}
	local dead, conns = false, {}

	local function cn(s, f)
		local c = s:Connect(f)
		conns[#conns + 1] = c
		return c
	end
	pcall(function()
		local o = pg:FindFirstChild("AutofishMenu")
		if o then o:Destroy() end
	end)

	-- logo (1-bit png, base64)
	local LOGO = [=[
iVBORw0KGgoAAAANSUhEUgAAAEgAAABIAQMAAABvIyEEAAAABlBMVEUAAAD///+l2Z/dAAAAAnRSTlMA/1uRIrUAAAHOSURBVHja
bdIxixQHFAfw37xZd04YvCUcxwirLsQ0pplySSC7BEv9AlaCwtU2YhHM2lhKbFLlW+QDZMIux4kQD4Q0WgyiuOAhq+zheszeWLhN
IK/6Fa/4/3mP/5+srTf6tT39iqQxqsB2JV1A8gh3JlAhJaV3wJk1okAxRpbbUtZCdoLyNx3njvXm9QrDRKHqC0MTSfURtf3ilkyo
rd3UiIT1g4qJdGL8IpVUUm7e6FJFB68wSNO18v2btQUM7nYR6F3vIrKFI7ntOu3fS6rd7558OmuYNdn9elTnSqPp22kjD2Y/vGxm
KLg0XVHE0qiWNQaytMmm9aiqo/+0s6X395+vlY1fpj+5lCtH7Ye3z9omDzO/+8aMkn47JA9ccHuT6sre9xvd9sdGbWGj/eSfCUGS
X50jtjZH6UWNyy2NQlq0RaUImEEsN3uDtHty5uy/75aHOxH4EeNY6S7mDi0ikbOam0Sj6FSW6jAp7Q5OEknyl2u9nef322jTcXNU
r3/GK4XCnlR7kC+b5sXncKDQcU54jZW+8FEpDJEZC7WOpjJOklo4HVROH1ZC+5h2awLffs2fcrzm9FDQvefiIR3yrHUelNvtIt80
LP77t18ARxGfDevvhFsAAAAASUVORK5CYII=
]=]
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

	local function dec(d)
		d = d:gsub("[^" .. B64 .. "=]", "")
		local o, b, n = {}, 0, 0
		for i = 1, #d do
			local c = d:sub(i, i)
			if c == "=" then break end
			b = b * 64 + (B64:find(c, 1, true) - 1)
			n = n + 6
			if n >= 8 then
				n = n - 8
				local v = 2 ^ n
				o[#o + 1] = string.char(math.floor(b / v) % 256)
				b = b % v
			end
		end
		return table.concat(o)
	end

	local function logoAsset()
		if M.ASSET ~= "" then return M.ASSET end
		if typeof(writefile) == "function" and typeof(getcustomasset) == "function" then
			local ok, r = pcall(function()
				writefile("autofish_logo2.png", dec(LOGO))
				return getcustomasset("autofish_logo2.png")
			end)
			if ok then return r end
		end
	end
	local okM, errM = pcall(function()
		local gui = Instance.new("ScreenGui")
		gui.Name = "AutofishMenu"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 998
		gui.IgnoreGuiInset = true
		gui.Parent = pg
		env.AFMENU_KILL = function()
			dead = true
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
			pcall(function() gui:Destroy() end)
		end

		-- ui helpers
		local function mk(c, p, par)
			local o = Instance.new(c)
			for k, v in pairs(p) do o[k] = v end
			o.Parent = par
			return o
		end

		local function rnd(o, r) mk("UICorner", {CornerRadius = UDim.new(0, r)}, o) end
		local WH, BG, SB, CD, AC, DIM = Color3.new(1, 1, 1),
			RGB(8, 12, 22),
			RGB(14, 19, 32),
			RGB(24, 30, 46),
			RGB(0, 170, 255),
			RGB(150, 160, 180)

		local function isIn(i)
			return i.UserInputType == E.UserInputType.MouseButton1 or i.UserInputType == E.UserInputType.Touch
		end

		local function dragify(h, t, tap)
			local d, ds, sp, mv = false, nil, nil, false
			h.InputBegan:Connect(function(i)
				if isIn(i) then
					d, mv = true, false
					ds, sp = i.Position, t.Position
				end
			end)
			cn(UIS.InputChanged, function(i)
				if d and (i.UserInputType == E.UserInputType.MouseMovement or i.UserInputType == E.UserInputType.Touch) then
					local v = i.Position - ds
					if v.Magnitude > 8 then mv = true end
					if mv then
						t.Position = U(sp.X.Scale, sp.X.Offset + v.X, sp.Y.Scale, sp.Y.Offset + v.Y)
					end
				end
			end)
			cn(UIS.InputEnded, function(i) if d and isIn(i) then d = false if not mv and tap then tap() end end end)
		end

		local function lbl(par, p)
			p.BackgroundTransparency = 1
			p.TextColor3 = p.TextColor3 or WH
			p.Font = p.Font or FN
			p.TextSize = p.TextSize or 13
			p.TextXAlignment = p.TextXAlignment or XL
			return mk("TextLabel", p, par)
		end

		local function tbtn(par, p)
			local x, r = p.X or -8, p.R or 6
			p.X = nil
			p.R = nil
			p.BorderSizePixel = 0
			p.AutoButtonColor = false
			p.Font = FB
			p.TextSize = p.TextSize or 12
			p.TextColor3 = p.TextColor3 or WH
			p.AnchorPoint = V2(1, 0.5)
			p.Position = U(1, x, 0.5, 0)
			local b = mk("TextButton", p, par)
			rnd(b, r)
			return b
		end

		-- layout
		local K, W, H, h = C.MENU, 480, 300, 44

		local function SZ() return math.floor(h * K + 0.5) end
		local applyScale
		local logo = logoAsset()
		local root = mk("Frame", {
			Size = O(SZ(), SZ()),
			AnchorPoint = V2(1, 0),
			Position = U(1, -8, 0.3, 0),
			BackgroundTransparency = 1
		}, gui)
		local body = mk("Frame", {
			Size = O(W, H),
			BackgroundColor3 = BG,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Visible = false
		}, root)
		rnd(body, 8)
		local sc = mk("UIScale", {Scale = K}, body)
		mk("ImageLabel", {
			Size = O(170, 170),
			AnchorPoint = V2(0.5, 0.5),
			Position = O(138 + (W - 146) / 2, h + 8 + (H - h - 14) / 2),
			BackgroundTransparency = 1,
			Image = logo or "",
			ImageTransparency = 0.9
		}, body)
		local btn = mk("ImageButton", {
			Size = O(SZ(), SZ()),
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			Image = logo or "",
			ZIndex = 3
		}, root)
		if not logo then
			lbl(btn, {
				Size = U(1, 0, 1, 0),
				Text = "AF",
				Font = FB,
				TextSize = 14,
				TextColor3 = M.COLOR,
				TextXAlignment = XC,
				ZIndex = 4
			})
		end
		local lab = lbl(root, {
			Size = O(SZ() + 16, 12),
			Position = U(0, -8, 0, SZ() + 2),
			Font = FB,
			TextSize = 9,
			TextStrokeTransparency = 0.5,
			TextXAlignment = XC
		})
		local tb = mk("Frame", {
			Position = O(h + 4, 0),
			Size = U(1, -(h + 4), 0, h),
			BackgroundTranspare
