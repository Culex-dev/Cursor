-- CULEX Demonology
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.CulexDemoStop then pcall(env.CulexDemoStop) end
local alive, conns = true, {}

local ACC, BG, ROW = Color3.fromRGB(30,144,255), Color3.fromRGB(10,10,12), Color3.fromRGB(30,30,37)
local TXT = Color3.fromRGB(235,238,245)

local function mk(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	i.Parent = parent
	return i
end
local function corner(p) mk("UICorner", {CornerRadius = UDim.new(0, 6)}, p) end

local gui = mk("ScreenGui", {Name = "CulexDemonology", ResetOnSpawn = false, DisplayOrder = 999}, nil)
if not pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end) then
	gui.Parent = LP:WaitForChild("PlayerGui")
end

local function drag(handle, target)
	local start, pos, moved
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			start, pos, moved = i.Position, target.Position, false
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then start = nil end
			end)
		end
	end)
	conns[#conns+1] = UIS.InputChanged:Connect(function(i)
		if start and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - start
			if d.Magnitude > 8 then moved = true end
			target.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y)
		end
	end)
	return function() return moved end
end

-- Menu
local main = mk("Frame", {Size = UDim2.fromOffset(250, 300), Position = UDim2.new(0.5,-125,0.5,-150),
	BackgroundColor3 = BG, BackgroundTransparency = 0.3}, gui)
corner(main)
local top = mk("TextLabel", {Size = UDim2.new(1,0,0,30), BackgroundTransparency = 1, Active = true,
	Text = "CULEX Demonology", TextColor3 = ACC, Font = Enum.Font.GothamBold, TextSize = 14}, main)
drag(top, main)
local list = mk("ScrollingFrame", {Position = UDim2.fromOffset(6,32), Size = UDim2.new(1,-12,1,-38),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, main)
mk("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, list)
local open = mk("TextButton", {Size = UDim2.fromOffset(44,44), Position = UDim2.new(0,10,0.35,0),
	BackgroundColor3 = BG, Text = "CX", TextColor3 = ACC, Font = Enum.Font.GothamBold, TextSize = 15}, gui)
corner(open)
local wasDrag = drag(open, open)
open.Activated:Connect(function() if not wasDrag() then main.Visible = not main.Visible end end)

local order = 0
local function row(class, text, height)
	order += 1
	local r = mk(class, {Size = UDim2.new(1,-4,0,height or 30), BackgroundColor3 = ROW, LayoutOrder = order,
		Text = text, TextColor3 = TXT, Font = Enum.Font.GothamMedium, TextSize = 12, TextWrapped = true}, list)
	corner(r)
	return r
end
local function button(text, fn)
	local b = row("TextButton", text)
	b.Activated:Connect(function() fn(b) end)
	return b
end
local state = {}
local function toggle(key, text, fn)
	button(text .. ": OFF", function(b)
		state[key] = not state[key]
		b.Text = text .. (state[key] and ": ON" or ": OFF")
		b.BackgroundColor3 = state[key] and ACC or ROW
		if fn then fn(state[key]) end
	end)
end

-- Data game
local function ghost() return workspace:FindFirstChild("Ghost") end
local function rooms()
	local m = workspace:FindFirstChild("Map")
	return m and m:FindFirstChild("Rooms")
end
local function tp(pos)
	local c = LP.Character
	if c and pos then c:PivotTo(CFrame.new(pos + Vector3.new(0,3,0))) end
end
local function roomCenter(name)
	local r = rooms() and rooms():FindFirstChild(name)
	if not r then return end
	local sum, n = Vector3.zero, 0
	for _, p in ipairs(r:GetDescendants()) do
		if p:IsA("BasePart") then sum += p.Position; n += 1 end
	end
	if n > 0 then return sum / n end
end

-- ESP
local marks = {}
local function mark(obj, text, color)
	local m = marks[obj]
	if not m then
		local h = mk("Highlight", {Adornee = obj, FillColor = color, OutlineColor = color, FillTransparency = 0.6,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, gui)
		local part = obj:IsA("BasePart") and obj or obj:FindFirstChild("HumanoidRootPart")
			or obj:FindFirstChildWhichIsA("BasePart", true)
		local bb = mk("BillboardGui", {Adornee = part, AlwaysOnTop = true, Size = UDim2.fromOffset(140,20)}, gui)
		local l = mk("TextLabel", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, TextColor3 = color,
			Font = Enum.Font.GothamBold, TextSize = 12, TextStrokeTransparency = 0}, bb)
		m = {h = h, bb = bb, l = l}
		marks[obj] = m
	end
	m.l.Text = text
	m.used = true
end

local function itemName(o)
	return o:GetAttribute("ItemName") or o.Name
end
local function itemList()
	local t = {}
	local function add(folder)
		if folder then for _, o in ipairs(folder:GetChildren()) do t[#t+1] = o end end
	end
	add(workspace:FindFirstChild("Items"))
	add(workspace:FindFirstChild("CursedPossessionHolder"))
	local inter = workspace:FindFirstChild("Interactables")
	local key = inter and inter:FindFirstChild("KeyModel")
	if key then t[#t+1] = key end
	return t
end

-- Hantu dibuat kelihatan (cuma di layar sendiri)
local saved = {}
local function restoreGhost()
	for p, t in pairs(saved) do pcall(function() p.Transparency = t end) end
	table.clear(saved)
end
conns[#conns+1] = game:GetService("RunService").RenderStepped:Connect(function()
	if not state.show then return end
	local g = ghost()
	local v = g and g:FindFirstChild("VisibleParts")
	if not v then return end
	for _, p in ipairs(v:GetDescendants()) do
		if p:IsA("BasePart") then
			if saved[p] == nil then saved[p] = p.Transparency end
			p.Transparency = 0.2
		end
	end
end)

-- Layar terang
local oldLight
local function bright(on)
	if on then
		oldLight = {Lighting.Ambient, Lighting.Brightness, Lighting.GlobalShadows, Lighting.FogEnd}
	elseif oldLight then
		Lighting.Ambient, Lighting.Brightness, Lighting.GlobalShadows, Lighting.FogEnd = table.unpack(oldLight)
	end
end

-- Menu fitur
local info = row("TextLabel", "Menunggu data...", 76)
toggle("esp", "ESP Hantu")
toggle("show", "Hantu Terlihat", function(on) if not on then restoreGhost() end end)
toggle("item", "ESP Barang")
toggle("bright", "Layar Terang", bright)
local temps = row("TextLabel", "Suhu ruangan", 130)
button("TP ke Ruang Favorit Hantu", function()
	local g = ghost()
	if g then tp(roomCenter(g:GetAttribute("FavoriteRoom"))) end
end)
local nextItem = 0
button("TP ke Barang (ganti-ganti)", function(b)
	local t = itemList()
	if #t == 0 then return end
	nextItem = nextItem % #t + 1
	tp(t[nextItem]:GetPivot().Position)
	b.Text = "TP: " .. itemName(t[nextItem])
end)

-- Tebak jenis hantu
local EVIDENCE = {"EMF Level 5", "Handprints", "Spirit Box", "Ghost Orb", "Freezing Temperatures",
	"Ghost Writing", "Laser Projector", "Wither"}
local function norm(s) return (tostring(s):lower():gsub("[^%w]", "")) end
local wanted = {}
for _, e in ipairs(EVIDENCE) do wanted[norm(e)] = e end

local function scan(t, out, seen)
	if seen[t] then return end
	seen[t] = true
	for k, v in pairs(t) do
		for _, x in ipairs({k, v}) do
			if type(x) == "string" and wanted[norm(x)] and v ~= false then out[wanted[norm(x)]] = true end
			if type(x) == "table" then scan(x, out, seen) end
		end
	end
end
local ghosts, unread = {}, 0
local folder = RS:FindFirstChild("GhostTypes", true)
for _, m in ipairs(folder and folder:GetChildren() or {}) do
	local out = {}
	pcall(function()
		local data = require(m)
		if type(data) == "table" then scan(data, out, {}) end
	end)
	if next(out) then ghosts[m.Name] = out else unread += 1 end
end

row("TextLabel", "Bukti (ketuk kalau sudah ketemu)")
local marked, evButtons = {}, {}
local result
local function refresh()
	for e, b in pairs(evButtons) do
		b.BackgroundColor3 = marked[e] and ACC or ROW
		b.Text = e .. (marked[e] == "auto" and " (auto)" or "")
	end
	local fit = {}
	for name, ev in pairs(ghosts) do
		local ok = true
		for e in pairs(marked) do
			if marked[e] and not ev[e] then ok = false end
		end
		if ok then fit[#fit+1] = name end
	end
	table.sort(fit)
	if next(ghosts) == nil then
		result.Text = "Daftar bukti hantu tidak kebaca dari game."
	else
		result.Text = "Kemungkinan: " .. (#fit > 0 and table.concat(fit, ", ") or "tidak ada yang cocok")
			.. (unread > 0 and ("\n(" .. unread .. " jenis tidak kebaca)") or "")
	end
end
for _, e in ipairs(EVIDENCE) do
	evButtons[e] = button(e, function()
		marked[e] = not marked[e]
		refresh()
	end)
end
result = row("TextLabel", "", 110)
button("Reset Bukti", function() table.clear(marked); refresh() end)

local function auto(e)
	if marked[e] == nil then marked[e] = "auto"; refresh() end -- pilihan manual tidak ditimpa
end

local function stop()
	alive = false
	state.show = false
	restoreGhost()
	if state.bright then bright(false) end
	for _, c in ipairs(conns) do c:Disconnect() end
	gui:Destroy()
end
env.CulexDemoStop = stop
button("Tutup Script", stop)
refresh()

local lastGhost
task.spawn(function()
	while alive do
		local ok, err = pcall(function()
			local g = ghost()
			if g ~= lastGhost then -- misi baru
				lastGhost = g
				table.clear(marked); table.clear(saved); refresh()
			end
			for _, m in pairs(marks) do m.used = false end
			if g then
				info.Text = ("Kelamin: %s | Umur: %s\nBentuk: %s\nRuang favorit: %s\nSekarang di: %s%s"):format(
					tostring(g:GetAttribute("Gender")), tostring(g:GetAttribute("Age")),
					tostring(g:GetAttribute("VisualModel")), tostring(g:GetAttribute("FavoriteRoom")),
					tostring(g:GetAttribute("CurrentRoom")), g:GetAttribute("Hunting") and " | BERBURU!" or "")
				if state.esp then mark(g, "HANTU", Color3.fromRGB(255,70,70)) end
				if g:GetAttribute("LaserVisible") == true then auto("Laser Projector") end
			else
				info.Text = "Hantu belum ada (masuk misi dulu)"
			end
			if state.item then
				for _, o in ipairs(itemList()) do mark(o, itemName(o), Color3.fromRGB(255,200,60)) end
			end
			for o, m in pairs(marks) do
				if not m.used then m.h:Destroy(); m.bb:Destroy(); marks[o] = nil end
			end
			local lines = {}
			for _, r in ipairs(rooms() and rooms():GetChildren() or {}) do
				local t = r:GetAttribute("Temperature")
				if t then
					lines[#lines+1] = {t, r.Name}
					if t < 0 and r.Name ~= "Base Camp" then auto("Freezing Temperatures") end
				end
			end
			table.sort(lines, function(a, b) return a[1] < b[1] end)
			local txt = "Suhu (paling dingin di atas)"
			for i = 1, math.min(#lines, 8) do
				txt ..= ("\n%s: %.1f°C"):format(lines[i][2], lines[i][1])
			end
			temps.Text = txt
			local hp = workspace:FindFirstChild("Handprints")
			if hp and #hp:GetChildren() > 0 then auto("Handprints") end
			if state.bright then
				Lighting.Ambient, Lighting.Brightness = Color3.new(1,1,1), 2
				Lighting.GlobalShadows, Lighting.FogEnd = false, 100000
			end
		end)
		if not ok then warn("[CULEX] " .. tostring(err)) end
		task.wait(0.5)
	end
end)
