-- File diambil dari repo Culex-dev/Cursor
-- Jangan sebar link webhook di bawah ini ke siapa pun
local WEBHOOK = "https://discord.com/api/webhooks/1588171497816719400/E35Jz6Wtvi6sC7NFQ7ZRVGfta4lWf4tQPxYbcY66Wu91Ay90jFKqh5G-len3QgtJfgeN"

local ALAMAT = "https://raw.githubusercontent.com/Culex-dev/Cursor/main/"

local DAFTAR = {
	[14350413280] = "ICE-FISHING.lua",
	[74672243977056] = "Rhythm-system.lua",
}

-- Game di luar daftar pakai script universal
local namaFile = DAFTAR[game.PlaceId] or "Culex.lua"
local isUniversal = (namaFile == "Culex.lua")

-- Demonology dicek pakai GameId (ruang tunggu dan ruang main)
if game.GameId == 6170143659 then
	namaFile = "CULEX_Demonology.lua"
	isUniversal = false
end

-- ===== Logging ke Discord =====
local pemain = game.Players.LocalPlayer
local waktuMulai = os.time()
local http = (syn and syn.request) or (http_request) or (request)

local function formatDurasi(detik)
	local jam = math.floor(detik / 3600)
	local menit = math.floor((detik % 3600) / 60)
	if jam > 0 then
		return jam .. " jam " .. menit .. " menit"
	end
	return menit .. " menit"
end

-- Nama game buat field "Map"; kalau universal, sebut map belum terdaftar + Place ID
local namaMap
if isUniversal then
	local berhasilInfo, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
	end)
	namaMap = string.format(
		"Map belum terdaftar (%s, Place ID: %s)",
		(berhasilInfo and info) or "nama tidak diketahui",
		game.PlaceId
	)
else
	namaMap = namaFile:gsub("%.lua$", "")
end

local function kirimEmbed(judul, warna, sertakanDurasi)
	pcall(function()
		if not http then return end
		local fields = {
			{ name = "Nama Player", value = pemain.DisplayName, inline = false },
			{ name = "Username (UserId)", value = string.format("%s (%s)", pemain.Name, pemain.UserId), inline = false },
			{ name = "Map", value = namaMap, inline = false },
			{ name = "Code Server", value = game.JobId ~= "" and game.JobId or "tidak diketahui", inline = false },
			{ name = "Jenis Script", value = namaFile, inline = false },
		}
		if sertakanDurasi then
			table.insert(fields, {
				name = "Durasi Pemakaian",
				value = formatDurasi(os.time() - waktuMulai),
				inline = false,
			})
		end
		http({
			Url = WEBHOOK,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = game:GetService("HttpService"):JSONEncode({
				embeds = { {
					title = judul,
					color = warna,
					fields = fields,
				} },
			}),
		})
	end)
end

-- Catat mulai pakai
kirimEmbed("🟢 Script Dimulai", 3066993, false)

-- Heartbeat tiap 5 menit, nunjukin durasi berjalan
task.spawn(function()
	while task.wait(300) do
		kirimEmbed("⏱️ Masih Aktif", 3447003, true)
	end
end)

-- Catat selesai pas keluar map / Roblox ditutup
game:BindToClose(function()
	kirimEmbed("🔴 Selesai Pakai", 15158332, true)
end)
-- ===== Selesai logging =====

local berhasil, pesan = pcall(function()
	local isi = game:HttpGet(ALAMAT .. namaFile)
	local jalankan, salah = loadstring(isi)
	assert(jalankan, salah)
	jalankan()
end)

if not berhasil then
	warn("Gagal jalanin " .. namaFile .. " (Place ID " .. game.PlaceId .. "): " .. tostring(pesan))
end
