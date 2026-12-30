-- File diambil dari repo Culex-dev/Cursor
local ALAMAT = "https://raw.githubusercontent.com/Culex-dev/Cursor/main/"

local DAFTAR = {
	[18199615050] = "CULEX_Demonology.lua",
	[14350413280] = "ICE-FISHING.lua",
	[74672243977056] = "Rhythm-system.lua",
}

-- Game di luar daftar pakai script universal
local namaFile = DAFTAR[game.PlaceId] or "Culex.lua"

local berhasil, pesan = pcall(function()
	local isi = game:HttpGet(ALAMAT .. namaFile)
	local jalankan, salah = loadstring(isi)
	assert(jalankan, salah)
	jalankan()
end)

if not berhasil then
	warn("Gagal jalanin " .. namaFile .. " (Place ID " .. game.PlaceId .. "): " .. tostring(pesan))
end
