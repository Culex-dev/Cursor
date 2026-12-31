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

-- ===== Logging ke Discord (sekali kirim, tanpa heartbeat) =====
local Players = game:GetService("Players")
local pemain = Players.LocalPlayer
local http = (syn and syn.request) or (http_request) or (request)
local WARNA_CYAN = 65535

-- Nama map: kalau universal, pakai nama aslinya langsung
local namaMap
if isUniversal then
	local berhasilInfo, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
	end)
	namaMap = (berhasilInfo and info) or ("Place ID: " .. game.PlaceId)
else
	namaMap = namaFile:gsub("%.lua$", "")
end

local function jumlahPemain()
	local berhasil, hasil = pcall(function()
		return #Players:GetPlayers() .. "/" .. Players.MaxPlayers
	end)
	return (berhasil and hasil) or "tidak diketahui"
end

-- Deteksi device: cuma bisa bedain Mobile vs PC, bukan merek/model spesifik
local UIS = game:GetService("UserInputService")
local device = (UIS.TouchEnabled and not UIS.MouseEnabled) and "📱 Mobile" or "💻 PC"

local tanggal = os.date("%d - %m - %Y")
local jam = os.date("%H:%M")

-- Tebak zona waktu dari offset UTC jam device (cuma akurat kalau jam HP diset bener)
local offsetJam = math.floor((os.time() - os.time(os.date("!*t"))) / 3600 + 0.5)
local zonaWaktu = ({ [7] = "WIB", [8] = "WITA", [9] = "WIT" })[offsetJam] or ("UTC+" .. offsetJam)

pcall(function()
	if not http then return end
	http({
		Url = WEBHOOK,
		Method = "POST",
		Headers = { ["Content-Type"] = "application/json" },
		Body = game:GetService("HttpService"):JSONEncode({
			embeds = { {
				title = "🔔 CULEX ACTIVITY LOG",
				color = WARNA_CYAN,
				fields = {
					{ name = "Nama Player", value = pemain.DisplayName, inline = false },
					{ name = "Username (UserId)", value = string.format("%s (%s)", pemain.Name, pemain.UserId), inline = false },
					{ name = "Map", value = namaMap, inline = false },
					{ name = "Jumlah Player", value = jumlahPemain(), inline = false },
					{ name = "Code Server", value = (game.JobId ~= "" and game.JobId or "tidak diketahui"), inline = false },
					{ name = "Jenis Script", value = namaFile, inline = false },
					{ name = "Device", value = device, inline = false },
					{ name = "DATE", value = tanggal .. "\n[" .. jam .. " " .. zonaWaktu .. "]", inline = false },
				},
			} },
		}),
	})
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
