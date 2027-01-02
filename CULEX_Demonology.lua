-- CULEX Demonology (menu diambil dari Culex.lua)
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
if genv.CULEX_DEMO_CLEANUP then pcall(genv.CULEX_DEMO_CLEANUP) end

local conns = {}
local function track(c) conns[#conns + 1] = c return c end

----------------------------------------------------------------
-- Helper karakter
----------------------------------------------------------------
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
local ALPHA = {}
-- Bahasa ikut setelan Roblox: Indonesia, selain itu Inggris
local isID = false
pcall(function() isID = game:GetService("LocalizationService").RobloxLocaleId:lower():sub(1, 2) == "id" end)
local TEXT = {
	["Profil"] = {"Profil", "Profile"},
	["Ghost Detection"] = {"Deteksi Hantu", "Ghost Detection"},
	["Ghost Information"] = {"Info Hantu", "Ghost Information"},
	["Evidence"] = {"Bukti", "Evidence"},
	["Player"] = {"Pemain", "Player"},
	["Visuals"] = {"Visual", "Visuals"},
	["Teleport"] = {"Teleport", "Teleport"},
	["Misc"] = {"Lainnya", "Misc"},
	["Hantu yang cocok dengan bukti"] = {"Hantu yang cocok dengan bukti", "Ghosts matching the evidence"},
	["Informasi penyelidikan sekarang"] = {"Informasi penyelidikan sekarang", "Current investigation info"},
	["Tap baris untuk centang / batal manual"] = {"Tap baris untuk centang / batal manual", "Tap a row to mark / unmark"},
	["Fitur pemain"] = {"Fitur pemain", "Player features"},
	["Pengaturan penglihatan"] = {"Pengaturan penglihatan", "Visibility settings"},
	["Pindah tempat"] = {"Pindah tempat", "Move around"},
	["Fitur tambahan"] = {"Fitur tambahan", "Extra features"},
	["Ruang favorit"] = {"Ruang favorit", "Favorite room"},
	["Suhu ruang favorit"] = {"Suhu ruang favorit", "Fav room temp"},
	["Ruang sekarang"] = {"Ruang sekarang", "Current room"},
	["Kelamin"] = {"Kelamin", "Gender"},
	["Umur"] = {"Umur", "Age"},
	["Kecepatan"] = {"Kecepatan", "Walkspeed"},
	["Hunting"] = {"Berburu", "Hunting"},
	["Kaca pecah"] = {"Kaca pecah", "Glass broken"},
	["Lemparan"] = {"Lemparan", "Throws made"},
	["Ghost Writing"] = {"Tulisan Hantu", "Ghost Writing"},
	["Handprints"] = {"Jejak Tangan", "Handprints"},
	["Withered Flowers"] = {"Bunga Layu", "Withered Flowers"},
	["Freezing"] = {"Suhu Beku", "Freezing"},
	["Yes"] = {"Ya", "Yes"},
	["No"] = {"Tidak", "No"},
	["Male"] = {"Pria", "Male"},
	["Female"] = {"Wanita", "Female"},
	["Hapus semua centang"] = {"Hapus semua centang", "Clear all marks"},
	["Infinite Stamina"] = {"Stamina Tak Terbatas", "Infinite Stamina"},
	["Noclip"] = {"Tembus Tembok", "Noclip"},
	["Ghost ESP"] = {"ESP Hantu", "Ghost ESP"},
	["ESP Player"] = {"ESP Pemain", "Player ESP"},
	["ESP Barang"] = {"ESP Barang", "Item ESP"},
	["ESP Bukti (jejak, orb)"] = {"ESP Bukti (jejak, orb)", "Evidence ESP (prints, orb)"},
	["Favourite Room ESP"] = {"ESP Ruang Favorit", "Favorite Room ESP"},
	["Fullbright"] = {"Terang Penuh", "Fullbright"},
	["Ruang favorit hantu"] = {"Ruang favorit hantu", "Ghost favorite room"},
	["Barang (ganti-ganti)"] = {"Barang (ganti-ganti)", "Items (cycle)"},
	["PERGI"] = {"PERGI", "GO"},
	["LANJUT"] = {"LANJUT", "NEXT"},
	["Auto-Escape Hunt"] = {"Kabur Otomatis", "Auto-Escape Hunt"},
	["Nyalakan Fuse"] = {"Nyalakan Fuse", "Turn On Fuse"},
	["NYALAKAN"] = {"NYALAKAN", "TURN ON"},
	["Semua Lampu"] = {"Semua Lampu", "All Lights"},
	["UBAH"] = {"UBAH", "TOGGLE"},
	["Aktif"] = {"Aktif", "Enabled"},
	["Nonaktif"] = {"Nonaktif", "Disabled"},
	["Tujuan tidak ketemu"] = {"Tujuan tidak ketemu", "Destination not found"},
	["Tidak ketemu"] = {"Tidak ketemu", "Not found"},
	["Sudah nyala"] = {"Sudah nyala", "Already on"},
	["Lampu"] = {"Lampu", "Lights"},
	["Bukti"] = {"Bukti", "Evidence"},
	["AWAS"] = {"AWAS", "WARNING"},
	["Hantu sedang berburu!"] = {"Hantu sedang berburu!", "The ghost is hunting!"},
	["Data jenis hantu belum terbaca dari game"] = {"Data jenis hantu belum terbaca dari game", "Ghost type data not readable yet"},
	["Belum ada bukti"] = {"Belum ada bukti", "No evidence yet"},
	["Tidak ada yang cocok. Cek lagi buktinya."] = {"Tidak ada yang cocok. Cek lagi buktinya.", "No match. Check your evidence."},
	["Bukti: "] = {"Bukti: ", "Evidence: "},
	[" kemungkinan:\n"] = {" kemungkinan:\n", " possible:\n"},
	["FOUND"] = {"KETEMU", "FOUND"},
	["FOUND (auto)"] = {"KETEMU (auto)", "FOUND (auto)"},
	["Not found"] = {"Belum", "Not found"},
	["GHOST"] = {"HANTU", "GHOST"},
	["HUNT"] = {"BURU", "HUNT"},
	["IDLE"] = {"DIAM", "IDLE"},
	["Ruang favorit: "] = {"Ruang favorit: ", "Favorite room: "},
	["Orb"] = {"Orb", "Orb"},
	["Jejak"] = {"Jejak", "Print"},
	["Tutup Menu"] = {"Tutup Menu", "Close Menu"},
	["Apakah kamu setuju untuk menutup menu script?"] = {"Apakah kamu setuju untuk menutup menu script?", "Do you want to close the script menu?"},
	["Welcome, "] = {"Selamat datang, ", "Welcome, "},
	["Executor :"] = {"Executor :", "Executor :"},
	["Device :"] = {"Perangkat :", "Device :"},
	["User Active :"] = {"Aktif :", "User Active :"},
	["Duration "] = {"Selama ", "Duration "},
	["Condition Server"] = {"Kondisi Server", "Server Condition"},
	["Current Game :"] = {"Game Sekarang :", "Current Game :"},
	["Active Users :"] = {"Pemain Aktif :", "Active Users :"},
	["Update Logs"] = {"Catatan Update", "Update Logs"},
	["[+] Menu baru dengan tab samping"] = {"[+] Menu baru dengan tab samping", "[+] New menu with side tabs"},
	["[+] Deteksi 8 bukti otomatis"] = {"[+] Deteksi 8 bukti otomatis", "[+] Auto detection of 8 evidences"},
	["[+] ESP hantu, player, barang, bukti, ruang"] = {"[+] ESP hantu, player, barang, bukti, ruang", "[+] Ghost, player, item, evidence, room ESP"},
	["[+] Auto-Escape, Noclip, fuse dan lampu"] = {"[+] Auto-Escape, Noclip, fuse dan lampu", "[+] Auto-Escape, Noclip, fuse and lights"},
}
local function L(s)
	local t = TEXT[s]
	if t then return t[isID and 1 or 2] end
	return s
end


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
	Text = "CulexHUB", TextColor3 = ACC, Font = FONTB, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
mk("TextLabel", {
	Size = UDim2.fromOffset(46, 36), Position = UDim2.fromOffset(146, 2), BackgroundTransparency = 1,
	Text = "v2.0.0", TextColor3 = MUT, Font = FONTB, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
local pingPill = mk("TextLabel", {
	Size = UDim2.fromOffset(88, 20), Position = UDim2.new(1, -170, 0, 8), BackgroundColor3 = Color3.fromRGB(230, 150, 30),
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
		Text = "CulexHUB", TextColor3 = TXT, Font = FONTB, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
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
local SIDE_W = 0.3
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
		Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = ACTIVE, BackgroundTransparency = 1, Text = L(name),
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
	title, text = L(title), L(text)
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
-- Komponen (gaya foto: kartu berjudul, baris, tombol ON/OFF)
----------------------------------------------------------------
local OFFC = Color3.fromRGB(24, 24, 30)
local ONC  = Color3.fromRGB(16, 52, 104)

local function label(parent, text, size, color, font, props)
	local l = mk("TextLabel", {BackgroundTransparency = 1, Text = L(text), TextSize = size, TextColor3 = color,
		Font = font, TextXAlignment = Enum.TextXAlignment.Left}, parent)
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end

local function card(name, sub)
	local page = newPage(name)
	local c = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = CARD, BorderSizePixel = 0}, page)
	corner(c, 12)
	mk("UIListLayout", {Padding = UDim.new(0, 7)}, c)
	mk("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, c)
	label(c, name, 18, TXT, FONTB, {Size = UDim2.new(1, 0, 0, 22)})
	label(c, sub, 11, MUT, FONT, {Size = UDim2.new(1, 0, 0, 14), TextTruncate = Enum.TextTruncate.AtEnd})
	mk("Frame", {Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = LINE, BorderSizePixel = 0}, c)
	return c
end

local function box(parent, h)
	local f = mk("Frame", {Size = UDim2.new(1, 0, 0, h or 40), BackgroundColor3 = ROW, BorderSizePixel = 0}, parent)
	corner(f, 8)
	return f
end

local function button(parent, text, cb)
	local f = box(parent)
	label(f, text[1], 13, TXT, FONTB, {Size = UDim2.new(1, -104, 1, 0), Position = UDim2.fromOffset(12, 0),
		TextTruncate = Enum.TextTruncate.AtEnd})
	local b = mk("TextButton", {Size = UDim2.fromOffset(80, 30), Position = UDim2.new(1, -86, 0.5, -15),
		BackgroundColor3 = OFFC, Text = L(text[2]), TextColor3 = TXT, Font = FONTB, TextSize = 12}, f)
	corner(b, 7)
	b.Activated:Connect(cb)
	return b
end

local function toggle(parent, title, cb)
	local on, b = false, nil
	b = button(parent, {title, "OFF"}, function()
		on = not on
		b.Text, b.BackgroundColor3 = on and "ON" or "OFF", on and ONC or OFFC
		cb(on)
		notify(title, on and "Aktif" or "Nonaktif")
	end)
end

local function group(parent)
	local f = box(parent, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	mk("UIListLayout", {}, f)
	mk("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6)}, f)
	return f
end

-- baris "nama ........ nilai"; dipencet = teks biru
local function valueRow(parent, title, cb)
	local f = mk("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1}, parent)
	local n = label(f, title, 13, TXT, FONT, {Size = UDim2.new(0.55, -10, 1, 0), Position = UDim2.fromOffset(10, 0)})
	local v = label(f, "-", 13, TXT, FONTB, {Size = UDim2.new(0.45, -10, 1, 0), Position = UDim2.new(0.55, 0, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd})
	local blue = false
	local hit = mk("TextButton", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = ""}, f)
	hit.Activated:Connect(function()
		if cb then return cb() end
		blue = not blue
		n.TextColor3, v.TextColor3 = blue and ACC or TXT, blue and ACC or TXT
	end)
	return v, n
end

local pProfil = newPage("Profil")
do
local function buildProfile()
	local page = pProfil
	local function esc(t) return (tostring(t):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	local function rt(a, b) return '<font color="#8c92a0">' .. L(a) .. '</font> <font color="#ffffff"><b>' .. esc(b) .. '</b></font>' end
	local function card(h)
		local f = mk("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = CARD, BorderSizePixel = 0, ClipsDescendants = true}, page)
		corner(f, 10)
		mk("UIStroke", {Color = LINE}, f)
		return f
	end
	local function lbl(parent, text, x, y, w, h, size, color, font, align)
		return mk("TextLabel", {
			Size = UDim2.new(0, w, 0, h), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1, Text = L(text),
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
	lbl(c1, L("Welcome, ") .. esc(LP.DisplayName), 92, 10, 260, 22, 16, TXT, FONTB)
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
		"[+] Menu baru dengan tab samping",
		"[+] Deteksi 8 bukti otomatis",
		"[+] ESP hantu, player, barang, bukti, ruang",
		"[+] Auto-Escape, Noclip, fuse dan lampu",
	}
	local c4 = card(14 + 24 + 10 + 1 + 12 + 22 + 6 + #logs * 22 + 14)
	lbl(c4, "Update Logs", 14, 12, 240, 22, 15, TXT, FONTB)
	mk("Frame", {Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 46), BackgroundColor3 = LINE, BorderSizePixel = 0}, c4)
	local dot = mk("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(16, 64), BackgroundColor3 = ACC, BorderSizePixel = 0}, c4)
	corner(dot, 6)
	lbl(c4, '<font color="#1e90ff">v2.0.0</font> ', 38, 59, 300, 22, 13, TXT, FONTB)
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
		vActive.Text = rt("User Active :", L("Duration ") .. fmtDur(os.time() - startT))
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
----------------------------------------------------------------
-- Data bersama
----------------------------------------------------------------
local RSt = game:GetService("ReplicatedStorage")
local state, marks, saved = {}, {}, {}
local function ghost() return Workspace:FindFirstChild("Ghost") end
local function rooms()
	local m = Workspace:FindFirstChild("Map")
	return m and m:FindFirstChild("Rooms")
end
local function remote(name)
	local ev = RSt:FindFirstChild("Events")
	return (ev and ev:FindFirstChild(name)) or RSt:FindFirstChild(name, true)
end

local EVIDENCE = {"EMF Level 5", "Handprints", "Spirit Box", "Ghost Orb", "Freezing Temperatures",
	"Ghost Writing", "Laser Projector", "Wither"}
local function norm(s) return (tostring(s):lower():gsub("[^%w]", "")) end
local wanted = {}
for _, e in ipairs(EVIDENCE) do wanted[norm(e)] = e end
-- Game menyimpan bukti sebagai nomor; artinya dibaca dari EvidenceTypes
local idName = {}
local function readTypes(t, seen, depth)
	if seen[t] or depth > 5 then return end
	seen[t] = true
	for k, v in pairs(t) do
		if type(v) == "table" then
			local n = wanted[norm(v.Name or v.DisplayName or k)]
			local id = v.Id or v.ID or v.Index or (type(k) == "number" and k)
			if n and type(id) == "number" then idName[id] = n end
			readTypes(v, seen, depth + 1)
		elseif type(v) == "number" and wanted[norm(k)] then
			idName[v] = wanted[norm(k)]
		elseif type(k) == "number" and type(v) == "string" and wanted[norm(v)] then
			idName[k] = wanted[norm(v)]
		end
	end
end
pcall(function()
	local data = require(RSt:FindFirstChild("EvidenceTypes", true))
	if type(data) == "table" then readTypes(data, {}, 0) end
end)
local mapped = 0
for _ in pairs(idName) do mapped += 1 end
local ghosts, names = {}, {}
if mapped >= 8 then
	local folder = RSt:FindFirstChild("GhostTypes", true)
	for _, m in ipairs(folder and folder:GetChildren() or {}) do
		local out = {}
		pcall(function()
			for _, id in pairs(require(m).Evidence) do
				if idName[id] then out[idName[id]] = true end
			end
		end)
		if next(out) then ghosts[m.Name] = out; names[#names + 1] = m.Name end
	end
end
table.sort(names)


----------------------------------------------------------------
-- Ghost Detection, Information, Evidence
----------------------------------------------------------------
local cDet = card("Ghost Detection", "Hantu yang cocok dengan bukti")
local detBox = label(box(cDet, 0), "-", 13, TXT, FONTB, {Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, RichText = true})
detBox.Parent.AutomaticSize = Enum.AutomaticSize.Y
mk("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
	PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, detBox)

local cInfo = card("Ghost Information", "Informasi penyelidikan sekarang")
local info = {}
local infoBox = group(cInfo)
for _, k in ipairs({"Ruang favorit", "Suhu ruang favorit", "Ruang sekarang", "Kelamin", "Umur",
	"Kecepatan", "Hunting", "Kaca pecah", "Lemparan"}) do
	info[k] = valueRow(infoBox, k)
end

local SHOW = {{"EMF Level 5", "EMF 5"}, {"Ghost Writing", "Ghost Writing"}, {"Ghost Orb", "Ghost Orb"},
	{"Handprints", "Handprints"}, {"Wither", "Withered Flowers"}, {"Laser Projector", "Laser"},
	{"Freezing Temperatures", "Freezing"}, {"Spirit Box", "Spirit Box"}}
-- marked: nil = belum, true = diketuk, "auto" = otomatis, false = dibatalkan user
local marked, evVal, evName = {}, {}, {}

local function refresh()
	local found = {}
	for _, e in ipairs(SHOW) do
		local m, v = marked[e[1]], evVal[e[1]]
		v.Text = L(m and (m == "auto" and "FOUND (auto)" or "FOUND") or "Not found")
		v.TextColor3 = m and ACC or TXT
		evName[e[1]].TextColor3 = v.TextColor3
		if m then found[#found + 1] = L(e[2]) end
	end
	local fit = {}
	for _, n in ipairs(names) do
		local ok = true
		for e, m in pairs(marked) do
			if m and not ghosts[n][e] then ok = false end
		end
		if ok then fit[#fit + 1] = n end
	end
	local body
	if #names == 0 then body = L("Data jenis hantu belum terbaca dari game")
	elseif #found == 0 then body = L("Belum ada bukti")
	elseif #fit == 0 then body = L("Tidak ada yang cocok. Cek lagi buktinya.")
	else body = #fit .. L(" kemungkinan:\n") .. table.concat(fit, "\n") end
	detBox.Text = L("Bukti: ") .. (#found > 0 and table.concat(found, ", ") or "-") .. "\n\n" .. body
end

local cEvi = card("Evidence", "Tap baris untuk centang / batal manual")
local evBox = group(cEvi)
for _, e in ipairs(SHOW) do
	evVal[e[1]], evName[e[1]] = valueRow(evBox, e[2], function()
		marked[e[1]] = not marked[e[1]]
		refresh()
	end)
end
button(cEvi, {"Hapus semua centang", "RESET"}, function() table.clear(marked); refresh() end)
refresh()

local function auto(e)
	if marked[e] == nil then
		marked[e] = "auto"
		notify("Bukti", e)
		refresh()
	end
end

----------------------------------------------------------------
-- Teleport (fungsi) dan Player
----------------------------------------------------------------
local function tp(pos)
	local c = LP.Character
	if c and pos then c:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
	else notify("Teleport", "Tujuan tidak ketemu") end
end
local function roomCenter(name)
	local r = name and rooms() and rooms():FindFirstChild(name)
	if not r then return end
	local sum, n = Vector3.zero, 0
	for _, p in ipairs(r:GetDescendants()) do
		if p:IsA("BasePart") then sum += p.Position; n += 1 end
	end
	if n > 0 then return sum / n end
end
local function baseCamp()
	local r = rooms() and rooms():FindFirstChild("Base Camp")
	local peg = r and r:FindFirstChild("Pegboard")
	local u = peg and peg:FindFirstChild("Union")
	return u and u.Position or roomCenter("Base Camp")
end

local cPl = card("Player", "Fitur pemain")
toggle(cPl, "Infinite Stamina", function(v) state.stamina = v end)
local clipped = {}
local function restoreClip()
	for p in pairs(clipped) do if p.Parent then p.CanCollide = true end end
	table.clear(clipped)
end
toggle(cPl, "Noclip", function(v) state.noclip = v; if not v then restoreClip() end end)
track(RS.Stepped:Connect(function()
	local c = state.noclip and LP.Character
	if not c then return end
	for _, p in ipairs(c:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide then clipped[p] = true; p.CanCollide = false end
	end
end))
local maxStamina = 50
track(RS.Heartbeat:Connect(function()
	local c = LP:GetAttribute("Stamina")
	if type(c) == "number" then
		if c > maxStamina then maxStamina = c end
		if state.stamina and c < maxStamina then LP:SetAttribute("Stamina", maxStamina) end
	end
end))

----------------------------------------------------------------
-- Visuals
----------------------------------------------------------------
local function restoreGhost()
	for p, t in pairs(saved) do pcall(function() p.Transparency = t end) end
	table.clear(saved)
end
local oldLight
local function bright(on)
	if on and not oldLight then
		oldLight = {Lighting.Ambient, Lighting.Brightness, Lighting.GlobalShadows, Lighting.FogEnd}
	elseif not on and oldLight then
		Lighting.Ambient, Lighting.Brightness, Lighting.GlobalShadows, Lighting.FogEnd = table.unpack(oldLight)
		oldLight = nil
	end
end

local cVis = card("Visuals", "Pengaturan penglihatan")
toggle(cVis, "Ghost ESP", function(v) state.esp = v; if not v then restoreGhost() end end)
toggle(cVis, "ESP Player", function(v) state.players = v end)
toggle(cVis, "ESP Barang", function(v) state.item = v end)
toggle(cVis, "ESP Bukti (jejak, orb)", function(v) state.evEsp = v end)
toggle(cVis, "Favourite Room ESP", function(v) state.fav = v end)
toggle(cVis, "Fullbright", function(v) state.bright = v; bright(v) end)

track(RS.RenderStepped:Connect(function()
	local g = state.esp and ghost()
	local v = g and g:FindFirstChild("VisibleParts")
	if not v then return end
	for _, p in ipairs(v:GetDescendants()) do
		if p:IsA("BasePart") then
			if saved[p] == nil then saved[p] = p.Transparency end
			p.Transparency = 0.2
		end
	end
end))

local espHolder = mk("Folder", {}, gui)
local function mark(obj, text, color)
	local m = marks[obj]
	if not m then
		local part = obj:IsA("BasePart") and obj or obj:FindFirstChild("HumanoidRootPart")
			or obj:FindFirstChildWhichIsA("BasePart", true)
		if not part then return end
		local h = mk("Highlight", {Adornee = obj, FillTransparency = 0.6,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espHolder)
		local bb = mk("BillboardGui", {Adornee = part, AlwaysOnTop = true, Size = UDim2.fromOffset(220, 34)}, espHolder)
		local l = mk("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Font = FONTB, TextSize = 12, TextStrokeTransparency = 0}, bb)
		m = {h = h, bb = bb, l = l}
		marks[obj] = m
	end
	m.h.FillColor, m.h.OutlineColor, m.l.TextColor3 = color, color, color
	m.l.Text, m.used = text, true
end

local favPart = mk("Part", {Name = "CulexFav", Anchored = true, CanCollide = false, CanQuery = false,
	CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1)})
local favGui = mk("BillboardGui", {Adornee = favPart, AlwaysOnTop = true, Enabled = false,
	Size = UDim2.fromOffset(200, 24)}, espHolder)
local favText = label(favGui, "", 13, ACC, FONTB, {Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0})

----------------------------------------------------------------
-- Teleport dan Misc
----------------------------------------------------------------
local function itemName(o) return o:GetAttribute("ItemName") or o.Name end
local function itemList()
	local t = {}
	for _, fname in ipairs({"Items", "CursedPossessionHolder"}) do
		local f = Workspace:FindFirstChild(fname)
		if f then for _, o in ipairs(f:GetChildren()) do t[#t + 1] = o end end
	end
	local inter = Workspace:FindFirstChild("Interactables")
	local key = inter and inter:FindFirstChild("KeyModel")
	if key then t[#t + 1] = key end
	return t
end

local cTp = card("Teleport", "Pindah tempat")
button(cTp, {"Ruang favorit hantu", "PERGI"}, function()
	local g = ghost()
	tp(g and roomCenter(g:GetAttribute("FavoriteRoom")))
end)
button(cTp, {"Base Camp", "PERGI"}, function() tp(baseCamp()) end)
local nextItem = 0
button(cTp, {"Barang (ganti-ganti)", "LANJUT"}, function()
	local t = itemList()
	if #t == 0 then return tp(nil) end
	nextItem = nextItem % #t + 1
	tp(t[nextItem]:GetPivot().Position)
	notify("Teleport", itemName(t[nextItem]))
end)

local cMisc = card("Misc", "Fitur tambahan")
toggle(cMisc, "Auto-Escape Hunt", function(v) state.escape = v end)
button(cMisc, {"Nyalakan Fuse", "NYALAKAN"}, function()
	local fuse = Workspace:FindFirstChild("FuseBox", true)
	local r = remote("ToggleFuseBox")
	if not r then notify("Fuse", "Tidak ketemu")
	elseif fuse and fuse:GetAttribute("Enabled") == true then notify("Fuse", "Sudah nyala")
	else r:FireServer() end
end)
button(cMisc, {"Semua Lampu", "UBAH"}, function()
	local r, list = remote("UseLightSwitch"), rooms()
	if not r or not list then return notify("Lampu", "Tidak ketemu") end
	local want = false
	for _, room in ipairs(list:GetChildren()) do
		if room:GetAttribute("LightsOn") == false then want = true end
	end
	for _, room in ipairs(list:GetChildren()) do
		local on = room:GetAttribute("LightsOn")
		if on ~= nil and on ~= want then r:FireServer(room) end
	end
end)

local lastEscape = 0
local function escape()
	if not state.escape or os.clock() - lastEscape < 5 then return end
	lastEscape = os.clock()
	tp(baseCamp())
end

----------------------------------------------------------------
-- Deteksi bukti
----------------------------------------------------------------
local emf, petals, orbs, prints = {}, {}, {}, {}
local function watch(o)
	if o.Name == "Indicators" then emf[o] = true
	elseif o.Name == "Petals" and o:IsA("BasePart") then petals[o] = true
	elseif o.Name == "GhostOrb" and o:IsA("BasePart") then orbs[o] = true
	elseif (o.Name == "Handprint1" or o.Name == "Handprint2") and o:IsA("BasePart") then prints[o] = true
	elseif o.Name == "Hunt" and o:IsA("Sound") then escape() end
end
for _, o in ipairs(Workspace:GetDescendants()) do
	if not o:IsA("Sound") then watch(o) end
end
track(Workspace.DescendantAdded:Connect(watch))

local function alivePart(set)
	for o in pairs(set) do
		if o:IsDescendantOf(Workspace) then return o end
		set[o] = nil
	end
end

local glass, throws, heard = 0, 0, {}
local function caption(text)
	local l = text:gsub("<[^>]->", ""):lower()
	local isSound = l:find(", very close") or l:find(", close") or l:find(", nearby") or l:find(", far")
	if not isSound then return false end
	local what = l:match("^([^,]+)")
	if os.clock() - (heard[what] or -10) >= 4 then
		heard[what] = os.clock()
		if what:find("glass") then glass += 1 end
	end
	return true
end
local function hook(o)
	if not o:IsA("TextLabel") or o:IsDescendantOf(gui) then return end
	local spirit = o.Parent and o.Parent.Name == "Holder" and o.Parent.Parent and o.Parent.Parent.Name == "Subtitles"
	track(o:GetPropertyChangedSignal("Text"):Connect(function()
		if not caption(o.Text) and spirit and #(o.Text:gsub("%s+", "")) >= 3 then auto("Spirit Box") end
	end))
end
local pg = LP:WaitForChild("PlayerGui")
for _, o in ipairs(pg:GetDescendants()) do hook(o) end
track(pg.DescendantAdded:Connect(hook))

local function checkEvidence(g)
	for f in pairs(emf) do
		if not f:IsDescendantOf(Workspace) then emf[f] = nil
		else
			local p = f:FindFirstChild("5")
			if p and p:IsA("BasePart") and p.Material == Enum.Material.Neon then auto("EMF Level 5") end
		end
	end
	for p in pairs(petals) do
		if p:IsDescendantOf(Workspace) and p.Color == Color3.new(0, 0, 0) then auto("Wither") end
	end
	if alivePart(orbs) then auto("Ghost Orb") end
	local hp = Workspace:FindFirstChild("Handprints")
	if (hp and #hp:GetChildren() > 0) or alivePart(prints) then auto("Handprints") end
	local items = Workspace:FindFirstChild("Items")
	for _, model in ipairs(items and items:GetChildren() or {}) do
		if model:GetAttribute("ItemName") == "Spirit Book" then
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("Decal") and d.Texture ~= "" then auto("Ghost Writing") end
			end
		end
	end
	local laser = g:GetAttribute("LaserVisible")
	if laser == nil then laser = g:GetAttribute("InLaser") end
	if laser == true then auto("Laser Projector") end
end

----------------------------------------------------------------
-- Putaran utama
----------------------------------------------------------------
local alive, lastGhost, hunting = true, nil, false
local lastPos, lastT, born = nil, 0, os.clock()
local itemPos = {}

local function nearPlayer(p)
	for _, pl in ipairs(Players:GetPlayers()) do
		local c = pl.Character
		if c and (c:GetPivot().Position - p).Magnitude < 10 then return true end
	end
	return false
end
local function countThrows()
	local f = Workspace:FindFirstChild("Items")
	for _, o in ipairs(f and f:GetChildren() or {}) do
		local p = o:GetPivot().Position
		local old = itemPos[o]
		if not old then
			itemPos[o] = {p = p, moving = false}
		else
			local moving = (p - old.p).Magnitude > 2 and not nearPlayer(p)
			if moving and not old.moving and os.clock() - born > 15 then throws += 1 end
			old.p, old.moving = p, moving
		end
	end
end

local function step()
	local g = ghost()
	if g ~= lastGhost then -- misi baru
		lastGhost = g
		table.clear(marked); table.clear(saved); table.clear(itemPos); table.clear(heard)
		glass, throws, born, lastPos = 0, 0, os.clock(), nil
		refresh()
	end
	for _, m in pairs(marks) do m.used = false end
	local me = LP.Character
	local function dist(o) return me and math.floor((me:GetPivot().Position - o:GetPivot().Position).Magnitude) or 0 end
	favGui.Enabled = false
	if g then
		local now = g:GetAttribute("Hunting") == true
		if now and not hunting then notify("AWAS", "Hantu sedang berburu!"); escape() end
		hunting = now
		local pos, t = g:GetPivot().Position, os.clock()
		local speed = 0
		if lastPos and t > lastT then
			local moved = ((pos - lastPos) * Vector3.new(1, 0, 1)).Magnitude
			if moved < 40 then speed = moved / (t - lastT) end
		end
		lastPos, lastT = pos, t
		local hum = g:FindFirstChildOfClass("Humanoid")
		local fav = g:GetAttribute("FavoriteRoom")
		local room = fav and rooms() and rooms():FindFirstChild(fav)
		local temp = room and room:GetAttribute("Temperature")
		info["Ruang favorit"].Text = tostring(fav or "-")
		info["Suhu ruang favorit"].Text = temp and ("%.1f°C"):format(temp) or "-"
		info["Ruang sekarang"].Text = tostring(g:GetAttribute("CurrentRoom") or "-")
		info["Kelamin"].Text = L(tostring(g:GetAttribute("Gender") or "-"))
		info["Umur"].Text = tostring(g:GetAttribute("Age") or "-")
		info["Kecepatan"].Text = ("%.2f"):format(hum and hum.WalkSpeed or speed)
		info["Hunting"].Text = L(now and "Yes" or "No")
		countThrows()
		info["Kaca pecah"].Text = tostring(glass)
		info["Lemparan"].Text = "~" .. throws
		checkEvidence(g)
		if state.esp then
			mark(g, ("%s • %s\n%d studs"):format(L("GHOST"), L(now and "HUNT" or "IDLE"), dist(g)),
				now and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(80, 230, 120))
		end
		local center = state.fav and roomCenter(fav)
		if center then
			favPart.Position, favPart.Parent = center, Workspace.CurrentCamera
			favText.Text, favGui.Enabled = L("Ruang favorit: ") .. fav, true
		end
	else
		for _, v in pairs(info) do v.Text = "-" end
	end
	for _, r in ipairs(rooms() and rooms():GetChildren() or {}) do
		local c = r:GetAttribute("Temperature")
		if c and c < 0 and r.Name ~= "Base Camp" then auto("Freezing Temperatures") end
	end
	if state.players then
		for _, pl in ipairs(Players:GetPlayers()) do
			local c = pl ~= LP and pl.Character
			if c then mark(c, ("%s\n%d studs"):format(pl.DisplayName, dist(c)), ACC) end
		end
	end
	if state.item then
		for _, o in ipairs(itemList()) do mark(o, itemName(o), Color3.fromRGB(255, 200, 60)) end
	end
	if state.evEsp then
		for set, name in pairs({[orbs] = "Orb", [prints] = "Jejak"}) do
			for o in pairs(set) do
				if o:IsDescendantOf(Workspace) then mark(o, L(name), Color3.fromRGB(190, 120, 255)) end
			end
		end
		local hp = Workspace:FindFirstChild("Handprints")
		for _, o in ipairs(hp and hp:GetChildren() or {}) do
			if o:IsA("BasePart") or o:IsA("Model") then mark(o, L("Jejak"), Color3.fromRGB(190, 120, 255)) end
		end
	end
	for o, m in pairs(marks) do
		if not m.used then m.h:Destroy(); m.bb:Destroy(); marks[o] = nil end
	end
	if state.bright then
		Lighting.Ambient, Lighting.Brightness = Color3.new(1, 1, 1), 2
		Lighting.GlobalShadows, Lighting.FogEnd = false, 100000
	end
end
task.spawn(function()
	while alive do
		local ok, err = pcall(step)
		if not ok then warn("[CULEX] " .. tostring(err)) end
		task.wait(0.5)
	end
end)

local function cleanup()
	alive, state.esp, state.noclip, state.escape = false, false, false, false
	restoreGhost()
	restoreClip()
	bright(false)
	favPart:Destroy()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	if gui then gui:Destroy() end
	if lineGui then lineGui:Destroy() end
	genv.CULEX_DEMO_CLEANUP = nil
end
genv.CULEX_DEMO_CLEANUP = cleanup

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
	Text = L("Tutup Menu"), TextColor3 = ACC, Font = FONTB, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
}, dlg)
mk("TextLabel", {
	Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 38), BackgroundTransparency = 1,
	Text = L("Apakah kamu setuju untuk menutup menu script?"), TextColor3 = TXT, Font = FONT, TextSize = 13,
	TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, dlg)
local yesB = mk("TextButton", {
	Size = UDim2.new(0.5, -18, 0, 34), Position = UDim2.new(0, 12, 1, -46), BackgroundColor3 = Color3.fromRGB(205, 52, 62),
	Text = L("Yes"), TextColor3 = Color3.new(1, 1, 1), Font = FONTB, TextSize = 14,
}, dlg)
corner(yesB, 8)
local noB = mk("TextButton", {
	Size = UDim2.new(0.5, -18, 0, 34), Position = UDim2.new(0.5, 6, 1, -46), BackgroundColor3 = Color3.fromRGB(48, 48, 56),
	Text = L("No"), TextColor3 = TXT, Font = FONTB, TextSize = 14,
}, dlg)
corner(noB, 8)
btnClose.Activated:Connect(function() Confirm.Visible = true end)
noB.Activated:Connect(function() Confirm.Visible = false end)
yesB.Activated:Connect(function()
	Confirm.Visible = false
	cleanup()
end)

showTab("Profil")

-- Tata letak: tab di samping (seperti foto)
do
	local v = Workspace.CurrentCamera.ViewportSize
	Main.Size = UDim2.fromOffset(math.min(540, v.X - 40), math.min(320, v.Y - 50))
	Main.Position = UDim2.new(0.5, -Main.Size.X.Offset / 2, 0.5, -Main.Size.Y.Offset / 2)
	searchBox.Visible, Prof.Visible = false, false
	SideScroll.Size, SideScroll.Position = UDim2.new(1, -2, 1, -8), UDim2.fromOffset(0, 4)
	for _, t in pairs(tabBtns) do t.btn.Size = UDim2.new(1, 0, 0, 36); t.btn.TextSize = 12 end
end
