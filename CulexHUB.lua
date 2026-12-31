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
local Players = game:GetService("Players")
local pemain = Players.LocalPlayer
local waktuMulai = os.time()
local http = (syn and syn.request) or (http_request) or (request)
local WARNA_BIRU_MUDA = 7506394 -- #7289FF-ish, biru muda solid

local function formatDurasi(detik)
	local jam = math.floor(detik / 3600)
	local menit = math.floor((detik % 3600) / 60)
	if jam > 0 then
		return jam .. " jam " .. menit .. " menit"
	end
	return menit .. " menit"
end

-- Nama map: kalau universal, pakai nama aslinya langsung tanpa embel-embel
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

local function kirimEmbed(judul, sertakanDurasi)
	pcall(function()
		if not http then return end
		local fields = {
			{ name = "Nama Player", value = pemain.DisplayName, inline = false },
			{ name = "Username (UserId)", value = string.format("%s (%s)", pemain.Name, pemain.UserId), inline = false },
			{ name = "Map", value = namaMap, inline = false },
			{ name = "Jumlah Player", value = jumlahPemain(), inline = false },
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
					color = WARNA_BIRU_MUDA,
					fields = fields,
				} },
			}),
		})
	end)
end

-- Catat mulai pakai
kirimEmbed("🟦 Script Dimulai", false)

-- Heartbeat tiap 5 menit; berhenti sendiri kalau pemain udah gak ada lagi di game
task.spawn(function()
	while task.wait(300) do
		if not pemain or not pemain.Parent then
			kirimEmbed("⬜ Selesai Pakai", true)
			break
		end
		kirimEmbed("🟦 Masih Aktif", true)
	end
end)

-- Jaga-jaga kalau Roblox ditutup resmi (BindToClose)
game:BindToClose(function()
	kirimEmbed("⬜ Selesai Pakai", true)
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
