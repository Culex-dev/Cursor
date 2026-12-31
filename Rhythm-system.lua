local LOGO_ID = ""

if not game:IsLoaded() then game.Loaded:Wait() end
do -- cek game lewat isi gamenya (bukan ID), jadi tetap jalan kalau ID game berubah
	local R = game:GetService("ReplicatedStorage")
	local m = R:WaitForChild("Modules", 20)
	if not (R:WaitForChild("RemoteEvents", 20) and m and m:WaitForChild("SongConfigAdapter", 20)) then
		warn("[CULEX] bukan game Rhythm System / isi game berubah. GameId " .. game.GameId .. " PlaceId " .. game.PlaceId)
		pcall(function() game:GetService("StarterGui"):SetCore("SendNotification", {Title = "CULEX", Text = "Game tidak dikenali. GameId " .. game.GameId .. " · PlaceId " .. game.PlaceId, Duration = 10}) end)
		return
	end
end
if not game:IsLoaded() then game.Loaded:Wait() end
local G = getgenv()
if G.CULEX_RS and G.CULEX_RS.Unload then pcall(G.CULEX_RS.Unload) end
if G.HRSY and G.HRSY.Unload then pcall(G.HRSY.Unload) end -- matikan hub versi asli kalau lagi jalan
local H = {conns = {}, insts = {}, alive = true}
G.CULEX_RS = H
function H.Unload() H.alive = false for _, c in ipairs(H.conns) do pcall(c.Disconnect, c) end for _, i in ipairs(H.insts) do pcall(i.Destroy, i) end end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Http = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local RunS = game:GetService("RunService")
while not Players.LocalPlayer do task.wait() end
local LP = Players.LocalPlayer
local okHui, HUI = pcall(function() return gethui and gethui() end)
if not (okHui and HUI) then HUI = game:GetService("CoreGui") end

local function conn(sig, f) local c = sig:Connect(function(...) pcall(f, ...) end) H.conns[#H.conns + 1] = c return c end
local function inst(cls, p, parent) local i = Instance.new(cls) for k, v in pairs(p or {}) do i[k] = v end if parent then i.Parent = parent end return i end
local function loop(dt, f) task.spawn(function() while H.alive do pcall(f) task.wait(type(dt) == "function" and dt() or dt) end end) end

----------------------------------------------------------------- settings (auto-saved)
local S = {
	Autoplay = false, Perfect = 100, MissChance = 0, Offset = 0,
	SongLoop = false, Instrument = "Bass", SongPick = "Unplayed first", Song = "",
	AcceptInvites = false,
	FreePlay = false, FPRate = 25,
	SpeedOn = false, WalkSpeed = 40, JumpOn = false, JumpPower = 80, InfJump = false, Noclip = false, Panel = true,
	AntiAFK = true, Notify = true, ReloadTP = true, No3D = false,
}
local CFG = "CulexRhythm.json"
pcall(function() local t = Http:JSONDecode(readfile(CFG)) for k, v in pairs(t) do if S[k] ~= nil and type(v) == type(S[k]) then S[k] = v end end end)
H.S = S
local function save() pcall(function() writefile(CFG, Http:JSONEncode(S)) end) end

----------------------------------------------------------------- CULEX UI (tema tetap, tanpa menu Theme)
local C = {
	bg = Color3.fromHex("0D131E"), side = Color3.fromHex("121A28"), card = Color3.fromHex("1A2435"), stroke = Color3.fromHex("2C3D5A"),
	text = Color3.fromHex("F3F6FB"), muted = Color3.fromHex("8B98AD"), clay = Color3.fromHex("1E8CFF"), accent2 = Color3.fromHex("4DB2FF"),
	on = Color3.fromHex("1F9D57"), off = Color3.fromHex("7E2C2C"),
}
local WHITE = Color3.new(1, 1, 1)
local function face(w) return Font.new("rbxasset://fonts/families/Montserrat.json", w or Enum.FontWeight.Regular) end
local MED, SEMI, BOLD = Enum.FontWeight.Medium, Enum.FontWeight.SemiBold, Enum.FontWeight.Bold
local function th(i, prop, role) i[prop] = C[role] return i end

-- logo CULEX (lingkaran hitam + nyamuk biru) ditanam di script sebagai base64
local LOGO_B64 = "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"
local function b64dec(str)
	local map, out, buf, bits = {}, {}, 0, 0
	local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do map[A:sub(i, i)] = i - 1 end
	for ch in str:gmatch("[%w%+/]") do
		buf, bits = buf * 64 + map[ch], bits + 6
		if bits >= 8 then bits -= 8 out[#out + 1] = string.char(math.floor(buf / 2 ^ bits)) buf = buf % 2 ^ bits end
	end
	return table.concat(out)
end
local LOGO_ERR = ""
local function logoImage()
	local id = tostring(LOGO_ID or "")
	if id ~= "" then return id:find("://") and id or ("rbxassetid://" .. id) end
	local gca = getcustomasset or getsynasset or (syn and syn.getcustomasset)
	if not writefile then LOGO_ERR = "executor tidak punya writefile" return "" end
	if not gca then LOGO_ERR = "executor tidak punya getcustomasset" return "" end
	local ok, e = pcall(writefile, "culex_logo_v2.png", b64dec(LOGO_B64))
	if not ok then LOGO_ERR = "writefile gagal: " .. tostring(e) return "" end
	local ok2, r = pcall(gca, "culex_logo_v2.png")
	if not (ok2 and type(r) == "string" and r ~= "") then LOGO_ERR = "getcustomasset gagal: " .. tostring(r) return "" end
	return r
end
local LOGO = logoImage()

local Gui = inst("ScreenGui", {Name = "CULEX" .. math.random(1e5, 1e6), ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 50}, HUI)
H.insts[#H.insts + 1] = Gui
local function corner(p, r) inst("UICorner", {CornerRadius = r == "pill" and UDim.new(1, 0) or UDim.new(0, r or 8)}, p) end
local function stroke(p, c, t) return inst("UIStroke", {Color = c or C.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = t or 0.25}, p) end
local function tween(i, t, props, style, dir) local tw = TS:Create(i, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props) tw:Play() return tw end
local function pressable(b)
	local sc = inst("UIScale", {}, b)
	b.MouseButton1Down:Connect(function() tween(sc, 0.08, {Scale = 0.95}) end)
	b.MouseButton1Up:Connect(function() tween(sc, 0.25, {Scale = 1}, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(sc, 0.2, {Scale = 1}) end)
end
local function dragify(handle, frame)
	local drag, start, pos
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag, start, pos = true, i.Position, frame.Position end
	end)
	conn(UIS.InputChanged, function(i)
		if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - start
			frame.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y)
		end
	end)
	conn(UIS.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end end)
end

----------------------------------------------------------------- window
local W, Hh = 560, 370
local Win = inst("Frame", {Size = UDim2.fromOffset(W, Hh), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BorderSizePixel = 0, Active = true,
	BackgroundColor3 = C.bg, BackgroundTransparency = 0.06, ZIndex = 10}, Gui)
corner(Win, 12) stroke(Win, C.stroke, 0.2)
local fit = inst("UIScale", {}, Win)
local function refit() local v = workspace.CurrentCamera.ViewportSize fit.Scale = math.clamp(math.min((v.Y - 60) / Hh, (v.X - 20) / W), 0.45, 1) end
refit() conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), refit)

-- logo CULEX transparan sebagai background (di belakang semua isi menu)
inst("ImageLabel", {Image = LOGO, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 75, 0.5, 32),
	Size = UDim2.fromOffset(290, 290), ImageTransparency = 0.85, ScaleType = Enum.ScaleType.Fit, ZIndex = 0}, Win)

-- header: logo bulat + judul biru + garis biru
local Top = inst("Frame", {Size = UDim2.new(1, 0, 0, 58), BackgroundTransparency = 1}, Win)
local Av = inst("Frame", {BackgroundColor3 = C.side, Position = UDim2.fromOffset(14, 9), Size = UDim2.fromOffset(40, 40)}, Top)
corner(Av, "pill") stroke(Av, C.clay, 0).Thickness = 2
if LOGO ~= "" then
	inst("ImageLabel", {Image = LOGO, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8)}, Av)
else
	th(inst("TextLabel", {Text = "C", FontFace = face(BOLD), TextSize = 20, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, Av), "TextColor3", "clay")
end
th(inst("TextLabel", {Text = "CULEX RHYTHM  [v1.2]", FontFace = face(BOLD), TextSize = 18, BackgroundTransparency = 1,
	Position = UDim2.fromOffset(64, 0), Size = UDim2.new(1, -110, 1, 0), TextXAlignment = Enum.TextXAlignment.Left}, Top), "TextColor3", "clay")
local Hide = th(inst("TextButton", {Text = "–", FontFace = face(BOLD), TextSize = 22, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(32, 32), AutoButtonColor = false}, Top), "TextColor3", "muted")
Hide.Activated:Connect(function() Win.Visible = false end)
inst("Frame", {BackgroundColor3 = C.clay, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 2)}, Win)
dragify(Top, Win)

-- tombol logo bulat buat buka/tutup menu (selalu ada di HP; di PC muncul kalau menu disembunyikan)
local Tog = inst("TextButton", {Text = LOGO == "" and "C" or "", FontFace = face(BOLD), TextSize = 22, TextColor3 = C.clay, AutoButtonColor = false,
	BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Position = UDim2.new(0, 14, 0.5, -26), Size = UDim2.fromOffset(52, 52), ZIndex = 11}, Gui)
corner(Tog, "pill") stroke(Tog, C.clay, 0).Thickness = 2
if LOGO ~= "" then inst("ImageLabel", {Image = LOGO, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78)}, Tog) end
pressable(Tog) dragify(Tog, Tog)
local function togVis() Tog.Visible = UIS.TouchEnabled or not Win.Visible end
togVis() conn(Win:GetPropertyChangedSignal("Visible"), togVis)
local togAt
Tog.InputBegan:Connect(function() togAt = Tog.AbsolutePosition end)
Tog.Activated:Connect(function() if togAt and (Tog.AbsolutePosition - togAt).Magnitude > 6 then return end Win.Visible = not Win.Visible end)
H.Tog = Tog

-- sidebar
local Side = inst("ScrollingFrame", {Position = UDim2.fromOffset(0, 68), Size = UDim2.new(0, 144, 1, -76), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, Win)
inst("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, Side)
inst("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4)}, Side)
inst("Frame", {BackgroundColor3 = C.stroke, BorderSizePixel = 0, Position = UDim2.fromOffset(148, 72), Size = UDim2.new(0, 1, 1, -84)}, Win)
local Pages = inst("Frame", {Position = UDim2.fromOffset(158, 70), Size = UDim2.new(1, -168, 1, -78), BackgroundTransparency = 1}, Win)

local UI = {el = {}}
local tabs = {}
local function paintTabs()
	for _, o in ipairs(tabs) do
		local on = o.page.Visible
		o.btn.TextColor3 = on and C.text or C.muted
		o.btn.FontFace = face(on and BOLD or SEMI)
		o.btn.BackgroundTransparency = on and 0.3 or 1
		o.bar.Visible = on
	end
end
function UI.tab(name, order)
	local btn = inst("TextButton", {Text = name, FontFace = face(SEMI), TextSize = 14, BackgroundColor3 = C.card, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36),
		AutoButtonColor = false, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order or #tabs + 1}, Side)
	corner(btn, 8)
	inst("UIPadding", {PaddingLeft = UDim.new(0, 16)}, btn)
	local bar = inst("Frame", {BackgroundColor3 = C.clay, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -12, 0.5, 0), Size = UDim2.fromOffset(3, 20), Visible = false}, btn)
	corner(bar, "pill")
	local page = inst("ScrollingFrame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = C.clay,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, Pages)
	inst("UIListLayout", {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder}, page)
	inst("UIPadding", {PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingTop = UDim.new(0, 2)}, page)
	local t = setmetatable({page = page, btn = btn, bar = bar, n = 0}, {__index = UI.el})
	local function select()
		if page.Visible then return end
		for _, o in ipairs(tabs) do o.page.Visible = false end
		page.Visible = true
		paintTabs()
		page.Position = UDim2.fromOffset(0, 10)
		tween(page, 0.3, {Position = UDim2.new()})
	end
	btn.MouseButton1Click:Connect(select)
	tabs[#tabs + 1] = t
	if #tabs == 1 then select() else paintTabs() end
	return t
end

----------------------------------------------------------------- elemen menu (kartu + tombol ON/OFF)
local function card(f)
	f.BackgroundColor3 = C.card
	f.BackgroundTransparency = 0.35 -- cukup tembus supaya logo di belakang kelihatan
	corner(f, 10)
	stroke(f, C.stroke, 0.5)
	return f
end
local function row(t, h)
	t.n += 1
	return card(inst("Frame", {Size = UDim2.new(1, 0, 0, h or 42), BorderSizePixel = 0, LayoutOrder = t.n}, t.page))
end
local function lbl(parent, text)
	return th(inst("TextLabel", {Text = text, FontFace = face(SEMI), TextSize = 13, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), TextXAlignment = Enum.TextXAlignment.Left}, parent), "TextColor3", "text")
end
function UI.el:section(text)
	self.n += 1
	local l = th(inst("TextLabel", {Text = text, FontFace = face(BOLD), TextSize = 12, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = self.n}, self.page), "TextColor3", "clay")
	inst("UIPadding", {PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 8)}, l)
end
local function desc(f, l, text, rightPad)
	if not text then return end
	l.Position, l.Size = UDim2.fromOffset(14, 7), UDim2.new(1, -rightPad, 0, 18)
	th(inst("TextLabel", {Text = text, FontFace = face(), TextSize = 11, BackgroundTransparency = 1, TextWrapped = true,
		Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -rightPad, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top}, f), "TextColor3", "muted")
	f.AutomaticSize = Enum.AutomaticSize.Y
	inst("UIPadding", {PaddingBottom = UDim.new(0, 10)}, f)
end
-- toggle: pil hijau ON / merah OFF (kayak menu Culex Autofish)
function UI.el:toggle(text, key, cb, d)
	local f = row(self, d and 58) desc(f, lbl(f, text), d, 92)
	local pill = inst("TextLabel", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(62, 26), FontFace = face(BOLD), TextSize = 13,
		TextColor3 = WHITE, BackgroundColor3 = S[key] and C.on or C.off, BorderSizePixel = 0}, f)
	if d then pill.AnchorPoint, pill.Position = Vector2.new(1, 0), UDim2.new(1, -12, 0, 8) end
	corner(pill, "pill")
	local function paint()
		local on = S[key]
		pill.Text = on and "ON" or "OFF"
		tween(pill, 0.18, {BackgroundColor3 = on and C.on or C.off})
	end
	inst("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3}, f).MouseButton1Click:Connect(function()
		S[key] = not S[key] paint() if cb then cb(S[key]) end
	end)
	paint()
end
function UI.el:slider(text, key, min, max, step, cb, d)
	local dy = d and 26 or 0
	local f = row(self, 56 + dy)
	local l = lbl(f, text) l.Size = UDim2.new(1, -28, 0, 32)
	desc(f, l, d, 100)
	local val = th(inst("TextLabel", {FontFace = face(BOLD), TextSize = 13, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(80, 32), TextXAlignment = Enum.TextXAlignment.Right}, f), "TextColor3", "clay")
	local bar = inst("Frame", {Position = UDim2.new(0, 14, 0, 38 + dy), Size = UDim2.new(1, -28, 0, 4), BackgroundColor3 = C.stroke, BorderSizePixel = 0}, f)
	corner(bar, "pill")
	local fill = inst("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.clay, BorderSizePixel = 0}, bar)
	corner(fill, "pill")
	local knob = inst("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0}, fill)
	corner(knob, "pill") stroke(knob, C.clay, 0.3).Thickness = 2
	local hit = inst("TextButton", {Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 6, 0, 28 + dy), Size = UDim2.new(1, -12, 0, 22)}, f)
	local function paint() fill.Size = UDim2.fromScale(math.clamp((S[key] - min) / (max - min), 0, 1), 1) val.Text = tostring(S[key]) end
	local dragging = false
	local function set(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local v = math.floor((min + (max - min) * a) / step + 0.5) * step
		if step < 1 then v = tonumber(string.format("%.2f", v)) end
		S[key] = v paint() if cb then cb(v) end
	end
	hit.MouseButton1Down:Connect(function(x) dragging = true set(x) end)
	conn(UIS.InputChanged, function(i) if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then set(i.Position.X) end end)
	conn(UIS.InputEnded, function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end end)
	paint()
end
function UI.el:choice(text, key, opts, cb, d)
	local f = row(self, d and 58) desc(f, lbl(f, text), d, 156)
	local b = th(inst("TextButton", {FontFace = face(SEMI), TextSize = 12, AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = C.side,
		Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(132, 26), AutoButtonColor = false, TextTruncate = Enum.TextTruncate.AtEnd}, f), "TextColor3", "text")
	if d then b.AnchorPoint, b.Position = Vector2.new(1, 0), UDim2.new(1, -12, 0, 8) end
	corner(b, "pill") stroke(b, C.clay, 0.2) pressable(b)
	local function paint() b.Text = tostring(S[key]) .. "  ›" end
	b.MouseButton1Click:Connect(function()
		local i = table.find(opts, S[key]) or 0
		S[key] = opts[i % #opts + 1] paint() if cb then cb(S[key]) end
	end)
	paint()
end
function UI.el:button(text, fn, d)
	self.n += 1
	local b = th(inst("TextButton", {Text = d and (text .. "\n<font size=\"11\" transparency=\"0.4\">" .. d .. "</font>") or text, RichText = true, FontFace = face(SEMI),
		TextSize = 13, Size = UDim2.new(1, 0, 0, d and 50 or 38), AutoButtonColor = false, LayoutOrder = self.n}, self.page), "TextColor3", "text")
	b.BackgroundColor3, b.BackgroundTransparency = C.card, 0.35
	corner(b, 10) stroke(b, C.clay, 0.45) pressable(b)
	b.MouseButton1Click:Connect(function() task.spawn(fn) end)
	return b
end
function UI.el:label(text)
	self.n += 1
	local f = card(inst("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BorderSizePixel = 0, LayoutOrder = self.n}, self.page))
	inst("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14)}, f)
	local l = th(inst("TextLabel", {Text = text, RichText = true, FontFace = face(), TextSize = 13, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LineHeight = 1.2}, f), "TextColor3", "text")
	return function(s) l.Text = s end
end

----------------------------------------------------------------- notifikasi
local Toasts = inst("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.fromOffset(360, 400), BackgroundTransparency = 1, ZIndex = 12}, Gui)
inst("UIListLayout", {Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, Toasts)
local toastN = 0
local function notify(title, text, col)
	if not S.Notify then return end
	toastN += 1
	col = col or C.clay
	local f = inst("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.bg, BackgroundTransparency = 0.08, BorderSizePixel = 0, LayoutOrder = -toastN}, Toasts)
	corner(f, 10) stroke(f, col, 0.2)
	inst("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14)}, f)
	inst("TextLabel", {Text = '<b><font color="#' .. col:ToHex() .. '">' .. title .. "</font></b>\n" .. text, RichText = true, FontFace = face(), TextSize = 14, TextColor3 = C.text,
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left}, f)
	task.delay(5, function() if f.Parent then f:Destroy() end end)
end
-- end of UI

local function HubBody()
----------------------------------------------------------------- game data
local GREEN, RED = Color3.fromRGB(90, 230, 130), Color3.fromRGB(255, 80, 70)
local RE = RS:WaitForChild("RemoteEvents")
local MODS = RS:WaitForChild("Modules")
local VIM = game:GetService("VirtualInputManager")
local function myRoot() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function myHum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function short(n)
	n = tonumber(n) or 0
	local SUF, i = {"", "K", "M", "B", "T"}, 1
	while math.abs(n) >= 1000 and i < #SUF do n /= 1000 i += 1 end
	return i == 1 and tostring(math.floor(n)) or string.format("%.2f%s", n, SUF[i])
end
local function json(attr) local ok, t = pcall(Http.JSONDecode, Http, LP:GetAttribute(attr) or "[]") return ok and type(t) == "table" and t or {} end
local function side(f, ...)
	local args, res, done = table.pack(...), nil, false
	task.spawn(function() pcall(setthreadidentity, 2) res = table.pack(pcall(f, table.unpack(args, 1, args.n))) done = true end)
	local t = os.clock() while not done and os.clock() - t < 2 do task.wait() end
	if res and res[1] then return table.unpack(res, 2, res.n) end
end
local SA = require(MODS:WaitForChild("SongConfigAdapter"))
local MM = require(MODS:WaitForChild("ModeManager"))
local TITLES = require(MODS:WaitForChild("PlayerTitleConfig"))
local SONGS = side(SA.GetAllSongs) or {}
local CA = {}
pcall(function() CA = Http:JSONDecode(RS:WaitForChild("ChartAvailability", 10).Value) end)
local function chartReady(id, instr)
	local c = CA[id]
	if c == true then return false end
	if type(c) == "table" then for _, m in ipairs(c.missing or {}) do if m == instr then return false end end end
	return true
end
local function canPlay(s, instr) local a = s.instrumentAvailability return (type(a) ~= "table" or a[instr] ~= false) and chartReady(s.songId, instr) end
local function realSong(s) local n = (s.songId or ""):lower() return (s.duration or 0) >= 30 and not n:find("test") and not n:find("tes ") end
local SONGNAMES = {}
for _, s in ipairs(SONGS) do if realSong(s) then SONGNAMES[#SONGNAMES + 1] = s.songId end end
table.sort(SONGNAMES)
if S.Song == "" then S.Song = SONGNAMES[1] or "" end
local INSTRUMENTS = {"Bass", "GuitarRhythm", "GuitarLead", "Drum", "Keyboard", "Piano"}

----------------------------------------------------------------- rhythm engine
local press, release
local function findEngine()
	if press or not getgc then return end
	for _, f in ipairs(getgc()) do
		if type(f) == "function" and islclosure(f) then
			local s = debug.info(f, "s")
			if s and s:find("RhythmEngineClient") then
				local n = debug.info(f, "n")
				if n == "pressLane" then press = f elseif n == "releaseLane" then release = f end
			end
		end
	end
end
findEngine()
local NOTES_UP, CLOCK_UP = 6, 9
local function engine()
	if not press then return end
	local notes, clock = debug.getupvalue(press, NOTES_UP), debug.getupvalue(press, CLOCK_UP)
	if type(notes) == "table" and #notes > 0 and type(notes[1]) == "table" and notes[1].Time and type(clock) == "function" then return notes, clock end
end
local function hit(lane, tap) task.spawn(function() pcall(setthreadidentity, 2) pcall(press, lane) if tap then pcall(release, lane) end end) end
local function letGo(lane) task.spawn(function() pcall(setthreadidentity, 2) pcall(release, lane) end) end

----------------------------------------------------------------- autoplay
local holding, played = {}, 0
local function planFor(n)
	if S.MissChance > 0 and math.random() * 100 < S.MissChance then return false end
	if S.Perfect >= 97 then return 0 end
	local maxOffset = (100 - S.Perfect) * 0.00035
	return (math.random() * 2 - 1) * maxOffset
end
conn(RunS.Heartbeat, function()
	if H.paused or not (S.Autoplay or S.SongLoop) then return end
	local notes, clock = engine()
	if not notes then table.clear(holding) return end
	local now = clock() - (S.Offset / 1000)
	for lane, n in pairs(holding) do
		if now >= n.Time + (n.Duration or 0) then holding[lane] = nil letGo(lane) end
	end
	for _, n in ipairs(notes) do
		if n.Time > now + 0.12 then break end
		if not (n._judged or n._holding or n._hidden) and not holding[n.Lane] then
			local off = planFor(n)
			if off ~= false then
				local hitTime = n.Time + off
				if now >= hitTime - 0.025 and now <= hitTime + 0.09 then
					local isHold = (n.Duration or 0) > 0.05
					hit(n.Lane, not isHold)
					if isHold then holding[n.Lane] = n end
					played += 1
					n._judged = true
				end
			else
				n._judged = true
			end
		end
	end
end)

----------------------------------------------------------------- stages
local inSong, lastEnd, busyStage = false, 0, {}
conn(RE:WaitForChild("SongSessionStatusUpdate").OnClientEvent, function(on) if inSong and not on then lastEnd = os.clock() end inSong = on == true end)
local function stages()
	local t = {}
	for _, f in ipairs(workspace.Map:GetChildren()) do local n = f.Name:match("^STAGE (%d+)$") if n then t[#t + 1] = {f = f, n = tonumber(n), id = "STAGE" .. n} end end
	table.sort(t, function(a, b) return a.n > b.n end)
	return t
end
local function promptFor(stage, instr)
	local i = stage.f:FindFirstChild("Instruments") and stage.f.Instruments:FindFirstChild(instr)
	return i and i:FindFirstChildWhichIsA("ProximityPrompt", true)
end
local function equipped() return LP:GetAttribute("EquippedInstrumentType"), LP:GetAttribute("VoteKickStageId") end
local function equipOn(stage, instr)
	local pp = promptFor(stage, instr)
	if not (pp and pp.Enabled and myRoot()) then return false end
	if equipped() then RE.PutBackInstrument:FireServer() task.wait(1) end
	LP.Character:PivotTo(pp.Parent:GetPivot() * CFrame.new(0, 0, -4))
	task.wait(0.6)
	if fireproximityprompt then fireproximityprompt(pp) else pp:InputHoldBegin() task.wait(pp.HoldDuration + 0.1) pp:InputHoldEnd() end
	local t = os.clock() while os.clock() - t < 3 and equipped() ~= instr do task.wait(0.1) end
	return equipped() == instr
end
local function equipAnywhere(instr)
	for _, st in ipairs(stages()) do
		if (busyStage[st.id] or 0) < os.clock() and equipOn(st, instr) then return st end
	end
end

----------------------------------------------------------------- executor lemah: autoplay dari chart + audio, pakai tombol asli
local VS = {}
H.VS = VS
if not getgc then
	local CL, SC, SS, RC
	side(function()
		CL, SC = require(MODS:WaitForChild("ChartLoader")), require(MODS:WaitForChild("SongConfig"))
		SS, RC = require(MODS:WaitForChild("SettingsState")), require(MODS:WaitForChild("RhythmEngineConfig"))
	end)
	local function findSong()
		local instr, stageId = equipped()
		if not (instr and stageId and CL) then VS.cur = nil return end
		local st = workspace.Map:FindFirstChild((tostring(stageId):gsub("^STAGE", "STAGE ")))
		local ins = st and st:FindFirstChild("Instruments") and st.Instruments:FindFirstChild(instr)
		local sa = ins and ins:FindFirstChild("SoundAnchor", true)
		sa = sa and sa.Value
		if not sa then VS.cur = nil return end
		for _, c in ipairs(sa:GetChildren()) do
			if c:IsA("Sound") and c.Playing and c.Name:sub(-#instr - 1) == "_" .. instr then
				if VS.cur and VS.cur.snd == c then return end
				local song = c.Name:sub(1, #c.Name - #instr - 1)
				local dp, flip = false, false
				local tg = LP.PlayerGui:FindFirstChild("DrumPreferenceToggleUI")
				for _, b in ipairs(tg and tg:GetDescendants() or {}) do
					if b:IsA("TextButton") then
						if b.Text:find("^Double Pedal") then dp = b.Text:find("ON") ~= nil elseif b.Text:find("^Flip") then flip = b.Text:find("ON") ~= nil end
					end
				end
				local notes, off, keys, aud = side(function()
					local cfg = SC.Songs[song]
					local chart, k = CL.GetChart(song, instr), nil
					if instr == "Drum" then
						local c2 = table.clone(RC)
						c2.DoublePedalKeyNormal, c2.DoublePedalKeyFlipped = SS.GetDoublePedalKeyNormal(), SS.GetDoublePedalKeyFlipped()
						local r = require(MODS:WaitForChild("DrumLayoutBuilder")).Build(chart, dp, flip, c2, SS.GetKeybindFiveKey())
						chart, k = r.Notes, r.KeyBindings
					else k = SS.GetKeybindFirstN(RC.LaneCount[instr]) end
					return chart, cfg and ((cfg.Offset or 0) + (cfg.InstrumentOffsets and cfg.InstrumentOffsets[instr] or 0)) or 0, k, SS.GetAudioOffsetMs()
				end)
				if type(notes) ~= "table" or #notes == 0 or type(keys) ~= "table" then return end
				for i, k in pairs(keys) do if type(k) == "string" then keys[i] = Enum.KeyCode[k] end end
				VS.cur = {snd = c, anchor = sa, notes = notes, i = 1, off = off + (tonumber(aud) or 0) / 1000, keys = keys, tp = -1, at = 0, done = {}}
				return
			end
		end
		VS.cur = nil
	end
	loop(0.5, findSong)
	local down, tok = {}, {}
	local function key(c, lane, on)
		local k = c.keys[lane]
		if not k then return end
		tok[lane] = (tok[lane] or 0) + 1
		if down[lane] and on then VIM:SendKeyEvent(false, k, false, game) end
		down[lane] = on or nil
		VIM:SendKeyEvent(on, k, false, game)
	end
	local holdTill = {}
	conn(RunS.Heartbeat, function()
		local c = VS.cur
		if H.paused or not (S.Autoplay or S.SongLoop) or not (c and c.snd.Parent and c.snd.Playing) or UIS:GetFocusedTextBox() then
			for lane in pairs(down) do if c then key(c, lane, false) end end
			return
		end
		local tp = c.snd.TimePosition
		if tp ~= c.tp then c.tp, c.at = tp, os.clock() end
		local now = (c.anchor:GetAttribute("SegmentOffset") or 0) + tp + math.min(os.clock() - c.at, 0.08) + c.off - S.Offset / 1000
		for lane, t in pairs(holdTill) do
			if now >= t then holdTill[lane] = nil key(c, lane, false) end
		end
		while c.i <= #c.notes and c.notes[c.i].Time < now - 0.18 do c.i += 1 end
		for j = c.i, #c.notes do
			local n = c.notes[j]
			if n.Time > now + 0.11 then break end
			if not c.done[j] then
				local off = planFor(n)
				if off == false then
					c.done[j] = true
				elseif now >= n.Time + off - 0.02 then
					c.done[j] = true
					key(c, n.Lane, true)
					played += 1
					if (n.Duration or 0) > 0.05 then
						holdTill[n.Lane] = n.Time + n.Duration
					else
						local t = tok[n.Lane]
						task.delay(0.028, function() if tok[n.Lane] == t and VS.cur == c then key(c, n.Lane, false) end end)
					end
				end
			end
		end
	end)
end
local function songLive() return engine() ~= nil or (VS.cur ~= nil and VS.cur.snd.Playing) end

----------------------------------------------------------------- solo song loop
local function pickSong(instr)
	local list = {}
	for _, s in ipairs(SONGS) do if realSong(s) and canPlay(s, instr) then list[#list + 1] = s end end
	table.sort(list, function(a, b) return (a.duration or 0) < (b.duration or 0) end)
	if #list == 0 then return end
	if S.SongPick == "Chosen song" then for _, s in ipairs(list) do if s.songId == S.Song then return s end end end
	if S.SongPick == "Random" then return list[math.random(#list)] end
	if S.SongPick == "Unplayed first" then
		local best = json("SongBestStars")
		for _, s in ipairs(list) do if not best[s.songId] then return s end end
	end
	return list[math.random(math.min(5, #list))]
end
local songsDone = 0
local stuckSince
loop(1, function()
	if not (S.SongLoop and inSong) then stuckSince = nil return end
	if songLive() then stuckSince = nil return end
	stuckSince = stuckSince or os.clock()
	if os.clock() - stuckSince > 12 then stuckSince = nil local r = RE:FindFirstChild("StopMySong") if r then r:FireServer() end end
end)
loop(2, function()
	if H.paused or not S.SongLoop or inSong or songLive() or os.clock() - lastEnd < 6 then return end
	side(MM.SetMode, MM.Rhythm)
	local instr, stageId = equipped()
	if not instr then
		local st = equipAnywhere(S.Instrument)
		if not st then notify("Song loop", "No free stage has a " .. S.Instrument .. " right now. Retrying…", RED) task.wait(8) return end
		instr, stageId = equipped()
	end
	local s = pickSong(instr)
	if not s then notify("Song loop", "No song has a " .. tostring(instr) .. " chart yet.", RED) task.wait(8) return end
	RE.SelectSong:FireServer(side(SA.GetRawKey, s.songId) or s.songId, false)
	local t = os.clock() while os.clock() - t < 25 and not inSong do task.wait(0.2) end
	if inSong then songsDone += 1 notify("Song loop", "Playing " .. s.songId .. " on " .. tostring(stageId) .. ".", GREEN)
	else busyStage[stageId or ""] = os.clock() + 90 RE.PutBackInstrument:FireServer() end
end)

----------------------------------------------------------------- band invites
local gigsJoined = 0
conn(RE:WaitForChild("InvitePartyUpdate").OnClientEvent, function(_, instr, status, target, host, song)
	if not S.AcceptInvites or H.paused or target ~= LP.Name then return end
	if status == "invited" then
		RE.RespondToInvite:FireServer(instr, true)
		notify("Band", "Joined " .. tostring(host) .. "'s band for " .. tostring(song) .. " (" .. tostring(instr) .. ").", GREEN)
	elseif status == "joined" then
		task.wait(0.5)
		RE.SetReadyForInstrument:FireServer(instr)
		gigsJoined += 1
	end
end)

----------------------------------------------------------------- free play hits
local FPKEYS = {Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Q, Enum.KeyCode.W, Enum.KeyCode.E, Enum.KeyCode.R}
local fpIdx, fpSent = 0, 0
task.spawn(function()
	while H.alive do
		if not H.paused and S.FreePlay and not S.SongLoop and not inSong and not songLive() and not UIS:GetFocusedTextBox() then
			if not equipped() then
				if not equipAnywhere(S.Instrument) then task.wait(5) end
			else
				if not MM.IsFreePlay() then side(MM.SetMode, MM.FreePlay) end
				fpIdx = fpIdx % #FPKEYS + 1
				local k = FPKEYS[fpIdx]
				VIM:SendKeyEvent(true, k, false, game)
				task.wait(0.5 / S.FPRate)
				VIM:SendKeyEvent(false, k, false, game)
				fpSent += 1
				task.wait(0.5 / S.FPRate)
			end
		else task.wait(0.3) end
	end
end)

----------------------------------------------------------------- player
conn(RunS.Heartbeat, function()
	local h = myHum()
	if not h then return end
	if S.SpeedOn then h.WalkSpeed = S.WalkSpeed end
	if S.JumpOn then h.UseJumpPower = true h.JumpPower = S.JumpPower end
end)
conn(RunS.Stepped, function()
	if not S.Noclip then return end
	local c = LP.Character
	if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end end end
end)
conn(UIS.JumpRequest, function() local h = myHum() if S.InfJump and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end)

----------------------------------------------------------------- extras
do
	conn(LP.Idled, function()
		if not S.AntiAFK then return end
		local VU = game:GetService("VirtualUser")
		VU:CaptureController() VU:ClickButton2(Vector2.new())
	end)
	if queue_on_teleport then
		pcall(queue_on_teleport, [[if not game:IsLoaded() then game.Loaded:Wait() end task.wait(3)
local ok, cfg = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile("CulexRhythm.json")) end)
if (not ok or cfg.ReloadTP ~= false) and isfile("CulexRhythm.lua") then local f, e = loadstring(readfile("CulexRhythm.lua")) if f then f() else warn(e) end end]])
	end
	local r3d
	loop(1, function() if S.No3D ~= r3d then r3d = S.No3D pcall(RunS.Set3dRenderingEnabled, RunS, not r3d) end end)
end
local function hop(mode)
	local TP = game:GetService("TeleportService")
	if mode == "rejoin" then notify("Server", "Rejoining…") pcall(TP.TeleportToPlaceInstance, TP, game.PlaceId, game.JobId, LP) return end
	local max = Players.MaxPlayers
	local lo = max <= 6 and 1 or 2
	local hi = math.min(5, math.max(lo, math.floor(max / 2)))
	local picks, cursor, reached = {}, nil, false
	for _ = 1, 3 do
		local ok, body = pcall(game.HttpGet, game, "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=" .. (mode == "small" and "Asc" or "Desc") .. "&excludeFullGames=true&limit=100" .. (cursor and ("&cursor=" .. cursor) or ""))
		local ok2, t = pcall(Http.JSONDecode, Http, ok and body or "")
		if not (ok2 and type(t) == "table") then break end
		reached = true
		for _, sv in ipairs(t.data or {}) do
			local free = (sv.maxPlayers or 0) - (sv.playing or 0)
			if sv.id ~= game.JobId and free > 0 and (mode ~= "full" or (free >= lo and free <= hi)) then picks[#picks + 1] = sv end
		end
		cursor = t.nextPageCursor
		if #picks > 0 or not cursor then break end
	end
	if not reached then notify("Server", "Couldn't look up servers on this executor.") if mode ~= "full" then pcall(TP.Teleport, TP, game.PlaceId, LP) end return end
	if #picks == 0 then notify("Server", mode == "full" and "No server with very limited spots right now. Try again in a bit." or "No other server found right now.") return end
	if mode == "small" then table.sort(picks, function(x, y) return (x.playing or 0) < (y.playing or 0) end) end
	local pick = mode == "small" and picks[1] or picks[math.random(#picks)]
	notify("Server", mode == "full" and "Joining a server with very limited spots…" or mode == "small" and "Joining a small server…" or "Joining another server…")
	if not pcall(TP.TeleportToPlaceInstance, TP, game.PlaceId, pick.id, LP) then notify("Server", "Couldn't join that server, try again.") end
end

----------------------------------------------------------------- menu (Main & Theme dihapus)
local T = UI.tab("Play")
T:section("Autoplay")
T:toggle("Autoplay", "Autoplay", save, "Plays every note, chord and hold for you on any instrument, through the game's normal input.")
T:slider("Perfect hits (%)", "Perfect", 50, 100, 1, save, "The rest land as Great. 100 = every note perfect (looks less human).")
T:slider("Miss chance (%)", "MissChance", 0, 10, 0.5, save, "Lets a few notes go, like a real player.")
T:slider("Timing offset (ms)", "Offset", -60, 60, 2, save, "Only if hits land early (lower) or late (raise).")
local playInfo = T:label("…")
T:section("Solo song loop")
T:toggle("Auto song loop", "SongLoop", save, "Takes your instrument on a free stage, picks a song, autoplays it, then the next.")
T:choice("Instrument", "Instrument", INSTRUMENTS, save, "Grabbed when you're not holding one.")
T:choice("Song pick", "SongPick", {"Unplayed first", "Shortest", "Random", "Chosen song"}, save, "Unplayed first = grabs stars on songs you haven't played.")
T:choice("Chosen song", "Song", SONGNAMES, save)

T = UI.tab("Band")
T:section("Gigs")
T:toggle("Auto accept band invites", "AcceptInvites", save, "Says yes to every band invite and readies up. Turn on Autoplay too.")
local bandInfo = T:label("…")

T = UI.tab("Free Play")
T:section("Hits farm")
T:toggle("Free play hits farm", "FreePlay", save, "Switches to free play and plays non-stop. Paused while the song loop runs.")
T:slider("Hits per second", "FPRate", 5, 40, 1, save)
local fpInfo = T:label("…")

T = UI.tab("Teleport")
T:section("Stages")
for _, st in ipairs(stages()) do
	T:button("Stage " .. st.n, function()
		local p = st.f:FindFirstChild("StageZone") or st.f:FindFirstChildWhichIsA("BasePart", true)
		if p and myRoot() then LP.Character:PivotTo(p.CFrame + Vector3.new(0, 4, 0)) end
	end)
end
T:section("Instruments")
for _, instr in ipairs(INSTRUMENTS) do
	T:button("Take " .. instr, function() task.spawn(function() if not equipAnywhere(instr) then notify("Instruments", "Every " .. instr .. " is taken right now.", RED) end end) end)
end
T:button("Put instrument back", function() RE.PutBackInstrument:FireServer() end)
T:section("Places")
T:button("Studio hub", function() local m = workspace:FindFirstChild("STUDIO HUB (PRESS E)") if m and myRoot() then LP.Character:PivotTo(m:GetPivot() * CFrame.new(0, 0, -5)) end end)

T = UI.tab("Player")
T:section("Movement")
T:toggle("Walk speed", "SpeedOn", save)
T:slider("Speed", "WalkSpeed", 16, 200, 2, save)
T:toggle("Jump power", "JumpOn", save)
T:slider("Power", "JumpPower", 50, 300, 5, save)
T:toggle("Infinite jump", "InfJump", save)
T:toggle("Noclip", "Noclip", save)
T:section("Panel")
T:toggle("Stat tracker", "Panel", save, "Small draggable panel: score and hits per hour, gigs, FPS and ping.")

T = UI.tab("Extras")
T:section("General")
T:toggle("Anti-AFK", "AntiAFK", save, "Stops Roblox from kicking you for being idle.")
T:toggle("Reload after teleports", "ReloadTP", save, queue_on_teleport and nil or "Doesn't work on this executor: put the script in your executor's autoexec folder.")
T:toggle("Notifications", "Notify", save)
T:section("Performance")
T:toggle("Turn off 3D rendering", "No3D", save, "Black screen and much less GPU, for AFK grinding.")
T:section("Server")
T:button("Rejoin", function() hop("rejoin") end)
T:button("Server hop", function() hop("any") end)
T:button("Join a small server", function() hop("small") end)
T:button("Join a full server", function() hop("full") end, "A server with very limited spots left")
T:section("Script")
T:button("Unload CULEX", function() H.Unload() end, "Stops everything and removes the menu")

----------------------------------------------------------------- stat tracker panel
local panel = inst("Frame", {Size = UDim2.fromOffset(250, 92), Position = UDim2.new(0, 16, 0.5, 40), BackgroundColor3 = C.bg, BackgroundTransparency = 0.12, BorderSizePixel = 0, Active = true}, Gui)
corner(panel, 10) stroke(panel, C.clay, 0.4)
local pl = inst("TextLabel", {Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 8), BackgroundTransparency = 1, TextColor3 = C.text, RichText = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, FontFace = face(), TextSize = 13, LineHeight = 1.15}, panel)
dragify(panel, panel)
conn(UIS.InputBegan, function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.RightShift then Win.Visible = not Win.Visible
	elseif i.KeyCode == Enum.KeyCode.F6 then H.paused = not H.paused notify("CULEX", H.paused and "Paused · F6 to resume" or "Resumed") end
end)
local frames = 0
conn(RunS.RenderStepped, function() frames += 1 end)
local base, t0 = nil, os.clock()
loop(1, function()
	local fps = frames frames = 0
	local now = {s = tonumber(LP:GetAttribute("TotalScore")) or 0, h = tonumber(LP:GetAttribute("FreePlayHitsTotal")) or 0}
	base = base or now
	local s, h = now.s - base.s, now.h - base.h
	local k = 3600 / math.max(60, os.clock() - t0)
	local ls = LP:FindFirstChild("leaderstats")
	local gigs = ls and ls:FindFirstChild("Gigs Played") and ls["Gigs Played"].Value or 0
	local nxt = TITLES.GetNext(gigs)
	panel.Visible = S.Panel
	pl.Text = string.format("<b><font color=\"#%s\">CULEX</font></b>%s\nScore %s/h · Hits %s/h\nGigs %d%s\n%d FPS · %d ms", C.clay:ToHex(), H.paused and "  (paused)" or "", short(s * k), short(h * k), gigs,
		nxt and (" · " .. nxt.Title .. " at " .. nxt.MinGigs) or "", fps, math.floor(LP:GetNetworkPing() * 1000))
	playInfo(string.format((press and "Engine found ✓" or "Chart + audio mode") .. " · %d notes played · %d songs this session", played, songsDone))
	bandInfo(string.format("Bands joined this session: %d%s", gigsJoined, nxt and string.format(" · next title <b>%s</b> at %d gigs", nxt.Title, nxt.MinGigs) or ""))
	fpInfo(string.format("Hits sent this session: %s", short(fpSent)))
end)

function H.Unload()
	H.alive = false
	pcall(RunS.Set3dRenderingEnabled, RunS, true)
	for lane in pairs(holding) do letGo(lane) end
	for _, c in ipairs(H.conns) do pcall(c.Disconnect, c) end
	for _, i in ipairs(H.insts) do pcall(i.Destroy, i) end
	if G.CULEX_RS == H then G.CULEX_RS = nil end
end
notify("CULEX", UIS.KeyboardEnabled and "Ready · RightShift menu · F6 pause" or "Ready · tap logo buat buka menu")
if LOGO == "" then
	local ex = "?" pcall(function() ex = identifyexecutor() end)
	notify("Logo gagal dimuat", LOGO_ERR .. " · executor: " .. tostring(ex) .. ". Isi LOGO_ID pakai Image ID Roblox.", RED)
end

end
local okBody, errBody = pcall(HubBody)
if not okBody then
	warn("[CULEX] error: " .. tostring(errBody))
	notify("CULEX error", tostring(errBody), Color3.fromRGB(255, 80, 70))
end
