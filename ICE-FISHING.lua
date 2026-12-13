-- CULEX AUTOFISH v3.0 (builder)
-- Ambil ICE-FISHING.lua v2.2 dari GitHub, ganti klik mouse dengan
-- panggilan langsung ke OnClick milik game, lalu jalankan.
-- Hasil lengkapnya tersimpan sebagai autofish_all.lua di workspace executor.

local env = getgenv()
if env.TAPFISH then env.TAPFISH:Disconnect() env.TAPFISH = nil end
local dbg = game:GetService("Players").LocalPlayer.PlayerGui:FindFirstChild("TapDebug")
if dbg then dbg:Destroy() end

local src = game:HttpGet("https://raw.githubusercontent.com/Culex-dev/LAZARUS/refs/heads/main/ICE-FISHING.lua"):gsub("\r", "")

-- ganti teks mulai `dari` sampai sebelum `sampai` (nil = teks `dari` saja)
local function ganti(dari, sampai, baru)
	local a = src:find(dari, 1, true)
	assert(a, "patch gagal, tidak ketemu: " .. dari)
	local b = a + #dari
	if sampai then
		b = src:find(sampai, a, true)
		assert(b, "patch gagal, tidak ketemu: " .. sampai)
	end
	src = src:sub(1, a - 1) .. baru .. src:sub(b)
end

-- setelan
ganti("TAP = true, TAP_RATIO", "RESCAN = 0.1,", "TAP = true, TAP_ZONE = 0.8, TAP_CD = 0.25,\n\t\t")
ganti("HIDE_CURSOR = true,", nil, "HIDE_CURSOR = false,")

-- buang semua simulasi klik / tahan
ganti("-- input: clicks only land", "env.AUTOFISH_KILL = function()", [[
local function forceRelease() end
		]])
ganti("-- give chat focus back", "-- gui buttons", "")
ganti('if typeof(mousemoveabs) == "function" then pcall(mousemoveabs, x, y) end', nil, "")

-- auto tap baru
ganti("-- main loop", nil, [[
local clicks, tapLine, scanAt = {}, nil, 0
		-- main loop]])

ganti("-- steering", "local function applyAll()", [[
-- tap lewat fungsi game
			local g = pg:FindFirstChild("FishGameTemplate")
			local line = g and g:FindFirstChild("TargetLine", true)
			local target = line and line.Parent:FindFirstChild("Target")
			if not (C.TAP and target and target.Visible and line.Visible) then
				tapLine = nil
				return
			end
			if line ~= tapLine or (#clicks == 0 and now - scanAt > 0.5) then
				tapLine, scanAt, clicks = line, now, {}
				for _, f in ipairs(getgc()) do
					if type(f) == "function" and islclosure(f) then
						local s, n = debug.info(f, "sn")
						if n == "OnClick" and s:match("FishGame$") then
							clicks[#clicks + 1] = f
						end
					end
				end
			end
			local p = target:FindFirstChild("Perfect")
			local half = target.Size.Y.Scale / 2 * (p and p.Size.Y.Scale or 0.4)
			if math.abs(line.Position.Y.Scale - target.Position.Y.Scale) > half * C.TAP_ZONE then return end
			if #clicks == 0 or now - lastTap < C.TAP_CD then return end
			lastTap, taps = now, taps + 1
			for _, f in ipairs(clicks) do
				task.spawn(function()
					pcall(setthreadidentity, 2)
					pcall(f)
				end)
			end
		end

		]])

-- anti-afk: hanya saat Roblox menandai idle, tanpa loop input palsu
ganti("local function afkPulse()", "cn(lp.Idled", [[
local function afkPulse()
			if not C.AFK then return end
			pcall(function()
				VU:CaptureController()
				VU:ClickButton2(V2())
			end)
		end
		]])
ganti("cn(lp.Idled, function() task.spawn(afkPulse) end)", "-- auto rejoin",
	"cn(lp.Idled, function() task.spawn(afkPulse) end)\n\n\t\t")

-- menu
ganti('stp(P2, "Tap lead (detik)"', 'stp(P2, "Ukuran menu"',
	'stp(P2, "Lebar zona tap", "TAP_ZONE", 0.1, 0.2, 1, "%.1f")\n\t\t')
ganti('sw(P2, "Klik tanpa kursor (VIM)", function() return C.VCLICK end, function(v) C.VCLICK = v end)', nil, "")
ganti("[v2.3]", nil, "[v3.0]")

local fn, err = loadstring(src)
assert(fn, err)
fn()
