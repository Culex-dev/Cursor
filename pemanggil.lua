-- Ganti USERNAME dan NAMAREPO sesuai GitHub lu
local ALAMAT = "https://raw.githubusercontent.com/USERNAME/NAMAREPO/main/"

local DAFTAR = {
	[18199615050] = "demonology.lua",
	[14350413280] = "icefishing.lua",
	[74672243977056] = "rhythm.lua",
}

-- Game di luar daftar pakai script universal
local namaFile = DAFTAR[game.PlaceId] or "universal.lua"

local berhasil, pesan = pcall(function()
	local isi = game:HttpGet(ALAMAT .. namaFile)
	local jalankan, salah = loadstring(isi)
	assert(jalankan, salah)
	jalankan()
end)

if not berhasil then
	warn("Gagal jalanin " .. namaFile .. " (Place ID " .. game.PlaceId .. "): " .. tostring(pesan))
end
