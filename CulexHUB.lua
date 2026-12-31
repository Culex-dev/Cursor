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

local function kirim(pesan)
	pcall(function()
		local http = (syn and syn.request) or (http_request) or (request)
		if http then
			http({
				Url = WEBHOOK,
				Method = "POST",
				Headers = { ["Content-Type"] = "application/json" },
				Body = game:GetService("HttpService"):JSONEncode({ content = pesan }),
			})
		end
	end)
end

local function formatDurasi(detik)
	return math.floor(detik / 60) .. " menit"
end

-- Nama game buat ditampilin di log; kalau universal, sebut "map belum terdaftar" + Place ID
local namaGame
if isUniversal then
	local berhasilInfo, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
	end)
	namaGame = string.format(
		"map belum terdaftar (%s, Place ID: %s)",
		(berhasilInfo and info) or "nama tidak diketahui",
		game.PlaceId
	)
else
	namaGame = namaFile:gsub("%.lua$", "")
end

kirim(string.format(
	"🟢 **%s** (UserId: %s) mulai pakai **%s** di **%s**",
	pemain.Name, pemain.UserId, namaFile, namaGame
))

task.spawn(function()
	while task.wait(300) do
		kirim(string.format(
			"⏱️ **%s** masih aktif di **%s** — sudah %s",
			pemain.Name, namaGame, formatDurasi(os.time() - waktuMulai)
		))
	end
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
