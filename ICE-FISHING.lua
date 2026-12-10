--[[
	CULEX AUTOFISH  v2.2

	auto reel + auto tap for the orange/white bar minigame, with a small
	hub-style menu (profile / automatically / info).

	usage
	  - run this file once. it saves itself as autofish_all.lua so the
	    rejoin hook can bring it back after a disconnect
	  - K toggles on/off, the logo opens the menu
	  - tweak the values under "settings" below, then run it again
]]

local SRC = [==[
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
		TAP = true, TAP_RATIO = 0.07, TAP_MIN = 5,
		TAP_LEAD = 0.03, -- naikkan jika tap telat
		TAP_CD = 0.12,
		RESCAN = 0.1,
		INVERT = false, -- true jika arah terbalik
		TAP_AREAS = {{0.032, 0.951}, {0.972, 0.937}}, -- area klik (rasio layar): sudut kiri-bawah & kanan-bawah
		VCLICK = false, -- true = klik lewat VIM, kursor executor tidak dipakai
		AUTO_START = true, START_WAIT = 2.5, START_RETRY = 4,
		RECAST = 45, STUCK = 8,
		HIDE_CURSOR = true,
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

		local function pressDown()
			lastInj = os.clock()
			areaI = areaI % #C.TAP_AREAS + 1
			curX, curY = areaPt()
			if not C.VCLICK and typeof(mouse1press) == "function" and typeof(mouse1release) == "function" then
				pin()
				pcall(mouse1press)
				holdVia = "exec"
			else
				pcall(function() VIM:SendMouseButtonEvent(curX, curY, 0, true, game, 1) end)
				holdVia = "vim"
			end
		end

		local function pressUp()
			lastInj = os.clock()
			if holdVia == "exec" or (holdVia == nil and not C.VCLICK and typeof(mouse1release) == "function") then
				pin()
				pcall(mouse1release)
			else
				pcall(function() VIM:SendMouseButtonEvent(curX, curY, 0, false, game, 1) end)
			end
		end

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

			-- steering
			local ep = (wC + wVel * C.LEAD) - oC
			local band = math.max(C.MIN_BAND, oH * C.BAND)
			local up, down = ep > band, ep < -band
			if C.INVERT then up, down = down, up end
			if not tapBusy then
				if up then
					setHold(true)
				elseif down then
					setHold(false)
				end
			end

			-- auto-tap
			if C.TAP then
				local rel = (wC + wVel * C.TAP_LEAD) - oC
				local tb = math.max(C.TAP_MIN, oH * C.TAP_RATIO)
				local crossed = prevRel ~= nil and prevRel * rel <= 0
				prevRel = rel
				local inside = math.abs(wC - oC) <= oH / 2
				if inside and (math.abs(rel) <= tb or crossed) and not tapped and not tapBusy and now - lastTap >= C.TAP_CD then
					tapped, lastTap, tapBusy = true, now, true
					taps = taps + 1
					task.spawn(function()
						if holding then
							pressUp()
							task.wait(0.02)
							pressDown()
						else
							pressDown()
							task.wait(0.03)
							pressUp()
						end
						tapBusy = false
					end)
				elseif math.abs(wC - oC) > oH / 2 + 6 then
					tapped = false
				end
			end

			-- click got swallowed, press again
			if holding and not C.INVERT then
				if wVel < -20 then lastRise = now end
				if (wC - oC) > (oH / 2 + band) and now - holdStart > 0.5 and now - lastRise > 0.5 then
					log("Klik tak merespons, ulang")
					forceRelease()
					holding = true
					pressDown()
					holdStart, lastRise = now, now
				end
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
			pcall(function()
				VU:CaptureController()
				VU:ClickButton2(V2())
			end)
			pcall(function()
				local x, y = safePt()
				local j = math.random(-4, 4)
				VIM:SendMouseMoveEvent(x + j, y - j, game)
			end)
			pcall(function()
				VIM:SendKeyEvent(true, E.KeyCode.F13, false, game)
				task.wait(0.05)
				VIM:SendKeyEvent(false, E.KeyCode.F13, false, game)
			end)
			pcall(function()
				local cam = workspace.CurrentCamera
				local cf = cam and cam.CFrame or CFrame.new()
				VU:CaptureController()
				VU:Button2Down(V2(0, 0), cf)
				task.wait(0.1)
				VU:Button2Up(V2(0, 0), cf)
			end)
		end
		cn(lp.Idled, function() task.spawn(afkPulse) end)
		task.spawn(function()
			while not dead do
				task.wait(math.random(C.AFK_MIN, C.AFK_MAX))
				if dead then break end
				if C.AFK then afkPulse() end
			end
		end)

		-- auto rejoin
		local rejoining = false

		local function rejoin()
			if dead or rejoining or not C.REJOIN then return end
			rejoining = true
			log("Terputus, rejoin...")
			local q = queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
			if q and typeof(isfile) == "function" and isfile(C.REJOIN_FILE) then
				pcall(q, 'loadstring(readfile("' .. C.REJOIN_FILE .. '"))()')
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
			BackgroundTransparency = 1
		}, body)
		lbl(tb, {
			Position = O(6, 0),
			Size = U(1, -40, 1, 0),
			Text = "CULEX AUTOFISH  [v2.3]",
			Font = FB,
			TextSize = 14,
			TextColor3 = AC
		})
		mk("Frame", {
			Position = O(0, h),
			Size = U(1, 0, 0, 2),
			BackgroundColor3 = AC,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0
		}, body)
		local side = mk("Frame", {
			Position = O(0, h + 2),
			Size = U(0, 130, 1, -(h + 2)),
			BackgroundColor3 = SB,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0
		}, body)
		rnd(side, 8)
		local wf = mk("Frame", {
			AnchorPoint = V2(0, 1),
			Position = U(0, 6, 1, -6),
			Size = U(1, -12, 0, 28),
			BackgroundTransparency = 1
		}, side)
		local av2 = mk("ImageLabel", {
			Size = O(24, 24),
			Position = O(0, 2),
			BackgroundColor3 = BG,
			BorderSizePixel = 0
		}, wf)
		rnd(av2, 12)
		lbl(wf, {
			Position = O(30, 0),
			Size = U(1, -30, 1, 0),
			Text = "Welcome, " .. lp.DisplayName,
			TextSize = 10,
			TextColor3 = DIM,
			TextTruncate = E.TextTruncate.AtEnd
		})

		-- pages and tabs
		local pages, tabs, nt = {}, {}, 0

		local function show(n)
			for k, p in pairs(pages) do p.Visible = (k == n) end
			for k, t in pairs(tabs) do
				t.b.BackgroundTransparency = (k == n) and 0 or 1
				t.a.Visible = (k == n)
			end
		end

		local function newPage(name, title)
			nt = nt + 1
			local b = mk("TextButton", {
				Size = U(1, -10, 0, 34),
				Position = O(5, 8 + (nt - 1) * 40),
				BackgroundColor3 = CD,
				BorderSizePixel = 0,
				Text = "   " .. name,
				Font = FB,
				TextSize = 14,
				TextColor3 = WH,
				TextXAlignment = XL,
				AutoButtonColor = false
			}, side)
			rnd(b, 6)
			tabs[name] = {b = b, a = mk("Frame", {
				Size = O(3, 20),
				Position = O(4, 7),
				BackgroundColor3 = AC,
				BorderSizePixel = 0
			}, b)}
			local f = mk("ScrollingFrame", {
				Position = O(138, h + 8),
				Size = U(1, -146, 1, -(h + 14)),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 3,
				AutomaticCanvasSize = E.AutomaticSize.Y,
				CanvasSize = U(),
				Visible = false
			}, body)
			mk("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = E.SortOrder.LayoutOrder}, f)
			pages[name] = f
			b.Activated:Connect(function() show(name) end)
			local P = {n = 0}

			function P.add(c, p)
				P.n = P.n + 1
				p.LayoutOrder = P.n
				return mk(c, p, f)
			end
			P.add("TextLabel", {
				Size = U(1, 0, 0, title and 24 or 30),
				BackgroundTransparency = 1,
				Text = title or name,
				Font = FB,
				TextSize = title and 14 or 20,
				TextColor3 = title and AC or WH,
				TextXAlignment = XL
			})
			return P
		end

		local function head(P, t)
			P.add("TextLabel", {
				Size = U(1, 0, 0, 20),
				BackgroundTransparency = 1,
				Text = t,
				Font = FB,
				TextSize = 13,
				TextColor3 = AC,
				TextXAlignment = XL
			})
		end

		local function card(P, label, ht)
			local c = P.add("Frame", {
				Size = U(1, -6, 0, ht or 38),
				BackgroundColor3 = CD,
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0
			})
			rnd(c, 6)
			if label then
				lbl(c, {Position = O(10, 0), Size = U(1, -130, 1, 0), Text = label})
			end
			return c
		end
		local sync = {}

		local function sw(P, label, get, set)
			local b = tbtn(card(P, label), {Size = O(56, 24), R = 12})

			local function r()
				local v = get()
				b.Text = v and "ON" or "OFF"
				b.BackgroundColor3 = v and RGB(30, 150, 85) or RGB(95, 40, 48)
			end
			b.Activated:Connect(function()
				set(not get())
				r()
			end)
			r()
			sync[#sync + 1] = r
			pcall(function() set(get()) end)
		end

		local function stp(P, label, key, d, lo, hi, fmt, fn)
			local c = card(P, label)
			local v = lbl(c, {
				AnchorPoint = V2(1, 0.5),
				Position = U(1, -40, 0.5, 0),
				Size = O(56, 24),
				TextXAlignment = XC,
				Font = FC
			})

			local function r() v.Text = string.format(fmt, C[key]) end

			local function bt(t, x, dd)
				local b = tbtn(c, {
					X = x,
					Size = O(26, 24),
					BackgroundColor3 = SB,
					Text = t,
					TextSize = 16,
					TextColor3 = AC
				})
				b.Activated:Connect(function()
					local n = math.floor((C[key] + dd) / d + 0.5) * d
					C[key] = math.max(lo, math.min(hi, n))
					r()
					if fn then fn() end
				end)
			end
			bt("-", -100, -d)
			bt("+", -8, d)
			r()
		end

		local function act(P, label, txt, fn)
			tbtn(card(P, label), {
				Size = O(76, 24),
				BackgroundColor3 = AC,
				Text = txt
			}).Activated:Connect(function() pcall(fn) end)
		end

		-- profile
		local P1 = newPage("Profil")
		local pc = card(P1, nil, 96)
		local av = mk("ImageLabel", {
			Position = O(10, 10),
			Size = O(76, 76),
			BackgroundColor3 = BG,
			BorderSizePixel = 0
		}, pc)
		rnd(av, 38)
		task.spawn(function()
			pcall(function()
				av.Image = Players:GetUserThumbnailAsync(lp.UserId, E.ThumbnailType.HeadShot, E.ThumbnailSize.Size150x150)
			end)
			pcall(function() av2.Image = av.Image end)
		end)
		local ex = "?"
		pcall(function() ex = identifyexecutor() end)
		lbl(pc, {Position = O(96, 6), Size = U(1, -100, 1, -10), Font = FC, TextSize = 12, TextYAlignment = E.TextYAlignment.Top,
			Text = string.format("%s\n@%s\nID    : %d\nUmur  : %d hari\nExec  : %s\nDevice: %s", lp.DisplayName, lp.Name, lp.UserId, lp.AccountAge, tostring(ex), (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "Mobile" or "PC")})

		-- automatically
		local P2 = newPage("Automatically")
		head(P2, "Auto Fish")
		sw(P2, "Script ON/OFF (semua fitur)", function() return AF.get().on end, function(v) AF.set(v) end)
		head(P2, "Kalibrasi")
		stp(P2, "Tap lead (detik)", "TAP_LEAD", 0.005, 0, 0.15, "%.3f")
		stp(P2, "Kemudi lead (detik)", "LEAD", 0.01, 0, 0.2, "%.2f")
		stp(P2, "Lebar zona tap", "TAP_RATIO", 0.01, 0.02, 0.3, "%.2f")
		stp(P2, "Ukuran menu", "MENU", 0.05, 0.6, 1.4, "%.2f", function() applyScale() end)
		head(P2, "Sistem")
		sw(P2, "Sembunyikan kursor Roblox", function() return C.HIDE_CURSOR end, function(v)
			C.HIDE_CURSOR = v
			AF.apply()
		end)
		sw(P2, "Klik tanpa kursor (VIM)", function() return C.VCLICK end, function(v) C.VCLICK = v end)
		sw(P2, "Anti-AFK", function() return C.AFK end, function(v) C.AFK = v end)
		sw(P2, "Auto rejoin", function() return C.REJOIN end, function(v) C.REJOIN = v end)
		sw(P2, "Label status", function() return C.LABEL end, function(v)
			C.LABEL = v
			AF.apply()
		end)
		act(P2, "Pindah server", "Rejoin", function() AF.rejoin() end)
		act(P2, "Matikan script", "Tutup", function() AF.kill() end)

		-- session
		local P3 = newPage("Session", "Session Controller")
		local info, picks, picking, saved = {}, {}, nil, {}
		local EV, GAIN, PEND, RC, LAST, tot = {}, {}, {}, {}, {}, {fish = 0, coin = 0}
		local sess0 = AF.get().t0
		local RANK = {
			Common = 1,
			Uncommon = 2,
			Rare = 3,
			Epic = 4,
			Legendary = 5,
			Exotic = 6,
			Mythic = 7,
			Mythical = 7,
			Secret = 8,
			Divine = 9
		}
		local RCOL = {
			Common = {255, 255, 255},
			Uncommon = {80, 220, 120},
			Rare = {60, 150, 255},
			Epic = {170, 90, 255},
			Legendary = {255, 150, 30},
			Exotic = {255, 70, 70},
			Mythic = {255, 205, 60},
			Mythical = {255, 205, 60},
			Secret = {255, 95, 210},
			Divine = {120, 240, 255}
		}

		local function rcol(r)
			local c = RCOL[r] or {170, 175, 190}
			return RGB(c[1], c[2], c[3])
		end

		local function rhex(r)
			local c = RCOL[r] or {170, 175, 190}
			return string.format("#%02X%02X%02X", c[1], c[2], c[3])
		end

		local function esc(s)
			return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
		end

		local function resetStats()
			EV, GAIN, PEND, RC, LAST = {}, {}, {}, {}, {}
			tot.fish, tot.coin = 0, 0
			sess0 = os.clock()
		end

		local function path(d)
			local t = {}
			while d and d ~= pg do
				local k = 0
				for _, c in ipairs(d.Parent:GetChildren()) do
					if c.Name == d.Name then k = k + 1 end
					if c == d then break end
				end
				table.insert(t, 1, d.Name .. "#" .. k)
				d = d.Parent
			end
			return table.concat(t, "/")
		end

		local function resolve(p)
			local o = pg
			for n, k in p:gmatch("([^/#]+)#(%d+)") do
				local i, f = 0
				for _, c in ipairs(o:GetChildren()) do
					if c.Name == n then
						i = i + 1
						if i == tonumber(k) then
							f = c
							break
						end
					end
				end
				o = f
				if not o then return end
			end
			return o
		end
		pcall(function()
			if isfile("autofish_pick.txt") then
				for k, p in readfile("autofish_pick.txt"):gmatch("(%a)=([^\n]+)") do
					saved[k] = p
				end
			end
		end)

		local function savePicks()
			pcall(function()
				local t = {}
				for k, p in pairs(saved) do t[#t + 1] = k .. "=" .. p end
				writefile("autofish_pick.txt", table.concat(t, "\n"))
			end)
		end
		local TB = {}

		local function sect(title, rows, extra)
			local c = P3.add("Frame", {
				Size = U(1, -6, 0, 30 + rows * 20 + (extra or 0)),
				BackgroundColor3 = CD,
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0
			})
			rnd(c, 6)
			mk("UIStroke", {Color = RGB(46, 56, 80), Thickness = 1}, c)
			lbl(c, {Position = O(10, 5), Size = U(1, -20, 0, 18), Text = title, Font = FB, TextSize = 12})
			return c
		end

		local function kv(c, i, k, pk, lt)
			local y = 28 + i * 20
			lbl(c, {Position = O(10, y), Size = O(110, 20), Text = lt or k, TextColor3 = DIM, TextSize = 11})
			info[k] = lbl(c, {
				Position = U(0, 120, 0, y),
				Size = U(1, pk and -186 or -130, 0, 20),
				TextXAlignment = XR,
				Font = FB,
				TextSize = 11,
				RichText = true,
				TextTruncate = E.TextTruncate.AtEnd
			})
			if pk then
				local b = mk("TextButton", {
					AnchorPoint = V2(1, 0),
					Position = U(1, -8, 0, y + 2),
					Size = O(44, 16),
					BackgroundColor3 = SB,
					BorderSizePixel = 0,
					Text = "Atur",
					Font = FB,
					TextSize = 10,
					TextColor3 = AC,
					AutoButtonColor = false
				}, c)
				rnd(b, 4)
				b.Activated:Connect(function()
					picking = pk
					AF.log("tap angka " .. k .. " di layar...")
				end)
			end
		end
		local cA = sect("Session User", 6)
		kv(cA, 0, "Gold", "g")
		kv(cA, 1, "Permata", "m")
		kv(cA, 2, "Luck", "l")
		kv(cA, 3, "Cooler")
		kv(cA, 4, "Status")
		kv(cA, 5, "Uptime")
		local cB = sect("Live Session Stats", 5)
		kv(cB, 0, "Ikan/jam")
		kv(cB, 1, "Koin/jam")
		kv(cB, 2, "Koin 1 jam")
		kv(cB, 3, "Total sesi")
		kv(cB, 4, "FPS / Ping")
		local cC = sect("Per Rarity (sesi)", 0, 34)
		info["Per rarity"] = lbl(cC, {
			Position = O(10, 26),
			Size = U(1, -20, 0, 34),
			TextWrapped = true,
			TextYAlignment = E.TextYAlignment.Top,
			Font = FB,
			TextSize = 11,
			RichText = true
		})
		local cD = sect("Highlights (1 jam)", 2)
		kv(cD, 0, "Terberat")
		kv(cD, 1, "Termahal")
		local cE = sect("Last Fish Catched", 0, 18 + 5 * 18 + 8)
		local COL = {{0, 10, 0.38}, {0.4, 0, 0.16}, {0.58, 0, 0.22}, {0.8, -10, 0.2}}

		local function cell(y, ci, txt, col, al)
			local d = COL[ci]
			return lbl(cE, {
				Position = U(d[1], d[2], 0, y),
				Size = U(d[3], 0, 0, 18),
				Text = txt,
				TextColor3 = col,
				TextSize = 10,
				Font = FB,
				TextXAlignment = al or XL,
				TextTruncate = E.TextTruncate.AtEnd
			})
		end
		local HD = {"Name", "Size", "Rarity", "Price"}
		for ci = 1, 4 do cell(28, ci, HD[ci], DIM, ci == 4 and XR or XL) end
		mk("Frame", {
			Position = O(10, 46),
			Size = U(1, -20, 0, 1),
			BackgroundColor3 = RGB(46, 56, 80),
			BorderSizePixel = 0
		}, cE)
		for i = 1, 5 do
			local y = 48 + (i - 1) * 18
			TB[i] = {cell(y, 1, "", WH), cell(y, 2, "", WH), cell(y, 3, "", WH), cell(y, 4, "", WH, XR)}
		end
		local nr = P3.add("Frame", {Size = U(1, -6, 0, 30), BackgroundTransparency = 1})

		local function nav(x, txt, fn)
			local b = mk("TextButton", {
				Position = U(x, x > 0 and 3 or 0, 0, 0),
				Size = U(0.5, -3, 1, 0),
				BackgroundColor3 = CD,
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				Text = "  " .. txt,
				Font = FB,
				TextSize = 11,
				TextColor3 = WH,
				TextXAlignment = XL,
				AutoButtonColor = false
			}, nr)
			rnd(b, 6)
			mk("UIStroke", {Color = RGB(46, 56, 80), Thickness = 1}, b)
			lbl(b, {
				AnchorPoint = V2(1, 0.5),
				Position = U(1, -8, 0.5, 0),
				Size = O(14, 20),
				Text = ">",
				Font = FB,
				TextSize = 13,
				TextColor3 = DIM,
				TextXAlignment = XR
			})
			b.Activated:Connect(fn)
		end
		nav(0, "Automatically", function() show("Automatically") end)
		nav(0.5, "Reset Statistik", resetStats)

		-- manual pick: press "Atur", then tap the number on screen
		cn(UIS.InputBegan, function(i)
			if not picking or not isIn(i) then return end
			for _, dy in ipairs({0, 36, -36}) do
				local best
				for _, d in ipairs(pg:GetGuiObjectsAtPosition(i.Position.X, i.Position.Y + dy)) do
					if d:IsA("TextLabel") and d.Text ~= "" and not d:IsDescendantOf(gui) and (not best or d.AbsoluteSize.X < best.AbsoluteSize.X) then
						best = d
					end
				end
				if best then
					picks[picking] = best
					saved[picking] = path(best)
					savePicks()
					picking = nil
					AF.log("dipilih & disimpan: " .. best.Text)
					return
				end
			end
			AF.log("tidak ada teks di titik itu, tekan Atur lagi")
			picking = nil
		end)

		local function vis(o)
			local c = o
			while c and c ~= pg do
				if c:IsA("GuiObject") and not c.Visible then return false end
				c = c.Parent
			end
			return true
		end

		-- hud scan: gold and gems are told apart by the capsule colour
		local function hue(d)
			for _ = 1, 5 do
				d = d.Parent
				if not d or d == pg then return end
				local c
				if d:IsA("GuiObject") and d.BackgroundTransparency < 0.9 then
					c = d.BackgroundColor3
				end
				if d:IsA("ImageLabel") and d.ImageTransparency < 0.9 then c = d.ImageColor3 end
				local g = d:FindFirstChildWhichIsA("UIGradient")
				if g then c = g.Color.Keypoints[1].Value end
				if c then
					local hh, s, v = c:ToHSV()
					if s > 0.45 and v > 0.6 then return hh end
				end
			end
		end
		local hud = {}

		local function scanHud()
			local L, r, full = {}, {}
			for _, d in ipairs(pg:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text ~= "" and not d:IsDescendantOf(gui) and vis(d) then
					local t = d.Text
					if d.AbsolutePosition.Y < 130 and t:match("^[%d,%.]+[KMBTkmbt]?$") then
						L[#L + 1] = d
					elseif not r.l and t:lower():find("luck") then
						r.l = d
					elseif not r.c and t:match("^%d+/%d+$") then
						r.c = d
					elseif t:lower():find("cooler full") then
						full = true
					end
				end
			end
			table.sort(L, function(a, b) return a.AbsolutePosition.X < b.AbsolutePosition.X end)
			for _, d in ipairs(L) do
				local x = hue(d)
				if x and x > 0.08 and x < 0.19 then
					r.g = r.g or d
				elseif x and x > 0.7 and x < 0.96 then
					r.m = r.m or d
				end
			end
			r.f = full
			return r
		end

		local function fm(t)
			local n = tonumber((tostring(t):gsub(",", "")))
			if n and n >= 1000 and n == math.floor(n) then
				return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
			end
			return tostring(t)
		end
		local fps, acc, fr, lm = 60, 0, 0, -9
		local coinPrev, lastR, watch = nil, AF.get().rounds, nil

		local function vt(k, d)
			local p = picks[k] or d
			return (p and p.Parent) and p.Text or "?"
		end

		local function rescan()
			if os.clock() - lm > 2 then
				lm = os.clock()
				hud = scanHud()
				for k, p in pairs(saved) do
					if not (picks[k] and picks[k].Parent) then picks[k] = resolve(p) end
				end
			end
		end

		local function num(t)
			t = tostring(t):gsub(",", "")
			local n, s = t:match("^([%d%.]+)([KMBTkmbt]?)$")
			n = tonumber(n)
			if not n then return end
			return n * (({K = 1e3, M = 1e6, B = 1e9, T = 1e12})[s:upper()] or 1)
		end

		-- catch popup: name, rarity pill and "Length" are read from the screen
		local function scanPopup()
			local L, ln = {}
			for _, d in ipairs(pg:GetDescendants()) do
				if d:IsA("TextLabel") and d.Text ~= "" and not d:IsDescendantOf(gui) and not d:IsDescendantOf(AF.status.Parent) and vis(d) then
					L[#L + 1] = d
					if not ln and d.Text:match("^Length:") then ln = d end
				end
			end
			if not ln then return end
			local lx, ly = ln.AbsolutePosition.X, ln.AbsolutePosition.Y
			local e = {len = tonumber(ln.Text:match("([%d%.]+)")), rar = "?", name = "?"}
			local bw = 0
			for _, d in ipairs(L) do
				if d ~= ln then
					local t, p = d.Text, d.AbsolutePosition
					local dy = p.Y - ly
					if math.abs(dy) < 40 and p.X < lx and t:match("^%a+$") and (RANK[t] or e.rar == "?") then
						e.rar = t
					elseif dy < -10 and dy > -330 and math.abs(p.X - lx) < 500 and t:match("^%a[%a%s'%-]+$") and d.AbsoluteSize.X > bw then
						bw = d.AbsoluteSize.X
						e.name = t
					elseif math.abs(dy) < 60 then
						local w = t:match("([%d%.,]+)%s*[Kk][Gg]") or t:match("^Weight:%s*([%d%.,]+)")
						if w then e.wt = tonumber((w:gsub(",", ""))) end
					end
				end
			end
			return e
		end

		-- live session stats: coin gains, catches, rolling one hour window
		local function statTick()
			rescan()
			local now = os.clock()
			local gl = picks.g or hud.g
			if gl and gl.Parent then
				local c = num(gl.Text)
				if c then
					if coinPrev and c > coinPrev then
						GAIN[#GAIN + 1] = {t = now, v = c - coinPrev}
						tot.coin = tot.coin + c - coinPrev
					end
					coinPrev = c
				end
			end
			local r = AF.get().rounds
			if r > lastR then
				lastR = r
				watch = now
			end
			if watch then
				if now - watch > 6 then
					watch = nil
				else
					local e = scanPopup()
					if e then
						e.t = watch
						watch = nil
						EV[#EV + 1] = e
						PEND[#PEND + 1] = e
						table.insert(LAST, 1, e)
						if #LAST > 5 then table.remove(LAST) end
						tot.fish = tot.fish + 1
						RC[e.rar] = (RC[e.rar] or 0) + 1
					end
				end
			end
			for i = #PEND, 1, -1 do
				local e = PEND[i]
				if now - e.t >= 7 then
					local v = 0
					for _, g in ipairs(GAIN) do
						if g.t >= e.t - 2 and g.t <= e.t + 6 then v = v + g.v end
					end
					e.val = v
					table.remove(PEND, i)
				end
			end
			local cut = now - 3700
			while EV[1] and EV[1].t < cut do table.remove(EV, 1) end
			while GAIN[1] and GAIN[1].t < cut do table.remove(GAIN, 1) end
		end

		local function showStats()
			local now = os.clock()
			local win = math.min(now - sess0, 3600)
			local cnt, gain, best, rich = 0, 0, nil, nil
			for _, e in ipairs(EV) do
				if e.t >= now - 3600 then
					cnt = cnt + 1
					if not best or (e.wt or e.len or 0) > (best.wt or best.len or 0) then best = e end
					if e.val and (not rich or e.val > rich.val) then rich = e end
				end
			end
			for _, g in ipairs(GAIN) do
				if g.t >= now - 3600 then gain = gain + g.v end
			end
			local ready = win >= 60
			info["Ikan/jam"].Text = ready and string.format("%.1f", cnt * 3600 / win) or "mengumpulkan..."
			info["Koin/jam"].Text = ready and fm(math.floor(gain * 3600 / win)) or "mengumpulkan..."
			info["Koin 1 jam"].Text = fm(math.floor(gain))
			info["Total sesi"].Text = tot.fish .. " ikan | " .. fm(math.floor(tot.coin))

			local function d(e, v)
				if not e then return "-" end
				return esc(e.name) .. " <font color=\"" .. rhex(e.rar) .. "\">" .. esc(e.rar) .. "</font> " .. v
			end
			info["Terberat"].Text = d(best, best and (best.wt and (best.wt .. "kg") or (best.len and (best.len .. '"') or "?")) or "")
			info["Termahal"].Text = d(rich, rich and ("+" .. fm(math.floor(rich.val))) or "")
			local ks, t = {}, {}
			for k in pairs(RC) do ks[#ks + 1] = k end
			table.sort(ks, function(a, b) return (RANK[a] or 0) > (RANK[b] or 0) end)
			for _, k in ipairs(ks) do
				t[#t + 1] = "<font color=\"" .. rhex(k) .. "\">" .. esc(k) .. " " .. RC[k] .. "</font>"
			end
			info["Per rarity"].Text = #t > 0 and table.concat(t, "   ") or "-"
			for i = 1, 5 do
				local e, r = LAST[i], TB[i]
				if e then
					r[1].Text = e.name
					r[2].Text = e.wt and (e.wt .. "kg") or (e.len and (e.len .. '"') or "?")
					r[3].Text = e.rar
					r[3].TextColor3 = rcol(e.rar)
					r[4].Text = e.val and fm(math.floor(e.val)) or "..."
				else
					for j = 1, 4 do r[j].Text = "" end
				end
			end
		end

		local function refreshInfo()
			local s = AF.get()
			rescan()
			info.Gold.Text = esc(fm(vt("g", hud.g)))
			info.Permata.Text = esc(fm(vt("m", hud.m)))
			info.Luck.Text = esc(vt("l", hud.l))
			info.Cooler.Text = hud.f and "<font color=\"#FF6E6E\">PENUH</font>" or esc(vt("c", hud.c))
			info.Status.Text = s.on and (s.gauge and "Menangkap" or "Menunggu") or "OFF"
			local u = math.floor(os.clock() - s.t0)
			info.Uptime.Text = string.format("%d:%02d:%02d", math.floor(u / 3600), math.floor(u % 3600 / 60), u % 60)
			showStats()
			local ok, p = pcall(function() return math.floor(lp:GetNetworkPing() * 1000) end)
			info["FPS / Ping"].Text = fps .. " fps | " .. (ok and (p .. " ms") or "?")
		end

		local function refresh()
			local on = AF.get().on
			btn.ImageColor3 = body.Visible and WH or M.COLOR
			btn.ImageTransparency = on and 0 or 0.6
			lab.Text = on and "ON" or "OFF"
			lab.TextColor3 = on and RGB(120, 255, 160) or RGB(255, 120, 120)
		end
		local sacc = 0
		cn(RS.Heartbeat, function(dt)
			acc = acc + dt
			fr = fr + 1
			sacc = sacc + dt
			if sacc >= 0.3 then
				sacc = 0
				pcall(statTick)
			end
			if acc >= 0.5 then
				fps = math.floor(fr / acc + 0.5)
				acc, fr = 0, 0
				pcall(refresh)
				if body.Visible then
					for _, f in ipairs(sync) do f() end
					pcall(refreshInfo)
				end
			end
		end)

		local function toggle()
			local o = not body.Visible
			body.Visible = o
			lab.Visible = not o
			root.Size = o and O(W * K, H * K) or O(SZ(), SZ())
			refresh()
			if o then
				for _, f in ipairs(sync) do f() end
				pcall(refreshInfo)
			end
		end
		local mn = mk("TextButton", {
			Size = O(30, 24),
			Position = U(1, -34, 0, (h - 24) / 2),
			BackgroundTransparency = 1,
			Text = "-",
			Font = FB,
			TextSize = 22,
			TextColor3 = DIM
		}, tb)
		mn.Activated:Connect(toggle)
		applyScale = function()
			K = C.MENU
			sc.Scale = K
			btn.Size = O(SZ(), SZ())
			lab.Size = O(SZ() + 16, 12)
			lab.Position = U(0, -8, 0, SZ() + 2)
			root.Size = body.Visible and O(W * K, H * K) or O(SZ(), SZ())
		end
		show("Profil")
		dragify(tb, root)
		dragify(btn, root, toggle)
		refresh()
		AF.log("menu siap")
	end)
	if not okM then AF.log("MENU ERROR:", errM) end
end
]==]

pcall(function()
	writefile("autofish_all.lua", SRC)
end)

local fn, err = loadstring(SRC)
if fn then
	fn()
else
	warn("[Autofish] " .. tostring(err))
end
