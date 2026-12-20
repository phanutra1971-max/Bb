if game.PlaceId ~= 75616037906915 then
	game:GetService("Players").LocalPlayer:Kick("ไม่ใช่แมพนี้นะ งื้อๆ")
	return
end

-- =====================================================================
-- ตัวแปรที่แก้ง่าย (แก้ตรงนี้ที่เดียว)
-- =====================================================================
local USER_BG_URL = "https://i.postimg.cc/nhLzvzQJ/Screenshot-20261219-131743.jpg"   -- ลิงก์รูปพื้นหลังแบบตรงๆ (.png/.jpg) ถ้าใส่ จะใช้ก่อน
local USER_BG_B64 = ""   -- หรือวาง base64 ของรูปตรงนี้ (จะมี data:image/...;base64, นำหน้าหรือขึ้นบรรทัดใหม่ก็ได้)
-- ถ้าเว้นว่างทั้งสองอย่าง จะใช้รูปเริ่มต้นที่ฝังไว้
local UI_FALLBACK_TRANSPARENCY = 0.65 -- ตอนไม่มีรูป: พื้นหลังดำ/เทา โปร่งใส 0-1 (0.25 = เห็นพื้นหลังเกมนิดๆ)
local LOW_LAG_ON_RUN = true -- ลดแลคแบบเบาๆ ตอนรัน (ปิดเงา/เอฟเฟกต์หน้าจอ) ตั้ง false ถ้าไม่ต้องการ
-- =====================================================================

local genv = (getgenv and getgenv() or _G) :: any
if genv.__PR_AUTOFARM then
	pcall(function() genv.__PR_AUTOFARM.Destroy() end)
end

--------------------------------------------------------------------
-- Services
--------------------------------------------------------------------
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Enemies = workspace:WaitForChild("Enemies", 15)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 15)
local QuestRemote: any = Remotes and Remotes:FindFirstChild("QuestRequest")

--------------------------------------------------------------------
-- Config / ตั้งค่าชื่อ UI + รูปพื้นหลัง (แก้ตรงนี้ได้เลย ผู้เล่นแก้ไม่ได้)
--------------------------------------------------------------------
local Config = {
	HubName = "kaimook .exe",
	BackgroundSource = "",
	LicenseUrl = "https://kaimook-license.xanda7621.workers.dev/",
	TrialDays = 3,
	PingInterval = 30,
	AdminNames = { "Epic_6gKUm", "aoyuiop_yui" },
	KickMessage = "หมดเวลาทดลองใช้ 3 วันแล้ว — อ้อนแอดมินสิ ;-;",
	BusoDelayAfterSpawn = 2,
	ExpBuyInterval = 0.3,

	AttackHeight = 8,
	MinAttackHeight = -30,
	MaxAttackHeight = 50,
	BehindDist = 4,          -- ลอยอยู่ข้างหลังมอนกี่ studs (ติดลบ = ข้างหน้า)
	MinBehind = -30,
	MaxBehind = 30,
	FaceFlat = true,         -- หันหน้าเข้าหามอนแนวนอนเสมอ (ตัวไม่เอียง)
	SkillSpamInterval = 0,
	SkillRange = 200,            -- ออโต้สกิล: ระยะเป้าหมาย (studs)
	SkillRecast = 0,           -- ออโต้สกิล: เว้นกี่วินาทีก่อนยิงสกิลเดิมซ้ำ (ตอนไม่เปิด No Cooldown)
	NoCdRepeat = 1,              -- No Cooldown: ยิงสกิลซ้ำเพิ่มกี่รอบหลังเรากดสกิล
	DashInterval = 0,         -- ปุ่ม Dash บนจอ: กดค้างแล้วยิงถี่แค่ไหน
	DashUseClick = true,         -- Dash: คลิกปุ่ม Dodge ของเกมด้วย (นอกจากกดปุ่ม Q)
	SkillHold = 0,            -- ออโต้สกิล: กดปุ่มค้างกี่วินาที (ปุ่มจริงผ่าน VirtualInputManager)
	AutoSkillInterval = 0,    -- ออโต้สกิล: เว้นกี่วินาทีต่อสกิล
	SaberBackOff = 3,            -- รองหยดน้ำ: ถอยตัวห่างจุดหยดกี่ studs (ให้แก้วที่ถืออยู่ใต้หยดพอดี)
	TpHeight = 300,              -- วาปเกาะ: ลอยสูงจากเกาะกี่ studs แล้วตกลงมา
	ChestCycleWait = 25,         -- Auto Chest: รอกี่วินาทีก่อนวนเก็บรอบใหม่
	ChestRoute = {               -- พิกัดหีบจากดัมพ์ (ไว้บังคับโหลดแมพก่อนเก็บ)
		Vector3.new(6219.8, 37.3, 4469.5), Vector3.new(-5776.0, 7.3, 8576.6), Vector3.new(-5263.5, 7.3, 8773.8),
		Vector3.new(-1580.6, 109.1, -3333.7), Vector3.new(-7761.5, 5643.6, -1882.0), Vector3.new(-7506.5, 5605.6, -1814.0),
		Vector3.new(61563.6, 251.4, 1172.9),
	},
	SkillDuration = 0,           -- เวลาสกิลที่ส่งให้เซิร์ฟเวอร์ (0 = สั้นสุด) เกมส่งปกติ 0.25 / 1 / 2
	SkillKeepGameDuration = false, -- true = ใช้เวลาเดิมของเกม (ถ้า 0 ไม่ผ่าน ลองเปิดตัวนี้)
	QuestRefresh = 1,
	FruitScanDelay = 0.08,
	SwapTool = false,       -- เลิกใช้ (ตอนนี้ถือของที่เลือกไว้ค้างไว้)
	Burst = 4,              -- ระดับความเร็ว 1-5 (อ้างอิง SpeedTable)
	YieldBetweenSteps = false, -- true = เว้น 1 เฟรมระหว่าง ถือ>ยิง>วาง (ช้าลงแต่ชัวร์ขึ้นถ้าดาเมจไม่เข้า)
	SwapEvery = 1,          -- สลับ ถือ/เก็บ ทุกรอบยิง
	SpeedTable = {          -- ความเร็วตี x1..x5: wait = หน่วงต่อรอบ (วินาที), n = ยิง M1Remote(1) กี่ครั้งต่อรอบ
		{ wait = 0.1,  n = 1 },
		{ wait = 0.03, n = 1 },
		{ wait = 0.01, n = 1 },
		{ wait = 0,    n = 1 }, -- ทุกเฟรม (เหมือนสคริปต์ PureM1)
		{ wait = 0,    n = 3 }, -- สูงสุด: ทุกเฟรม x3
	},
	StatInterval = 0.01,
	-- Saber เควส (พิกัดจากดัมพ์ ใช้ตอนของยังไม่โหลด)
	SaberPlatePos = {
		Vector3.new(-1181.0, 21.0, 187.7), Vector3.new(-1421.2, 44.5, 21.6), Vector3.new(-1648.5, 19.5, 437.8),
		Vector3.new(-1324.1, 31.5, -461.4), Vector3.new(-1152.2, -1.2, -700.4),
	},
	SaberRiddle1Pos = Vector3.new(-1604.9, 11.2, 161.5),
	SaberDoorPos = Vector3.new(-1406.0, 31.9, 2.3),
	SaberNpcPos = { ["Wenlock"] = Vector3.new(1416.3, 86.9, -1286.7), ["Sick Man"] = Vector3.new(1461.7, 85.3, -1390.5), ["Sword Dealer of the East"] = Vector3.new(1432.5, 86.0, -1388.4) },
	SaberBurnPos = Vector3.new(1113.0, 5.5, 4351.3),
	SaberRiddle2Pos = Vector3.new(1101.7, 4.6, 4365.3),
	SaberIcePos = Vector3.new(1394.9, 43.5, -1321.9), -- ตำแหน่ง ParticleDrop (หยดน้ำ) จากดัมพ์ ศูนย์กลางเกาะน้ำแข็ง (915,-8,-1370) เป็นทะเล ห้ามใช้
	CandyMaxOver = 150,      -- Auto Candy: ข้ามมอนที่เลเวลสูงกว่าเราเกินนี้
	CandyAllowBosses = true, -- Auto Candy: ตีบอสด้วย
	PvPSwitch = 10,          -- PvP: ตีคนเดิมกี่วินาทีแล้วเปลี่ยนเป้า
	AimRange = 600,
	RunSpeed = 60,
	CandyFruitInterval = 0.3,
	BFRandomInterval = 10,
	AttackDelay = 0,
	SaberBossName = "Saber Expert",
	SaberBossSpawn = Vector3.new(-1484, 23, -86),
	AutoDiscover = false,
	MissingTimeout = 90,      -- รอมอนหลักเกิดนานสุดกี่วินาที ก่อนยอมลดไปตัวที่ต่ำกว่า (กันค้างถ้าพิกัดผิด)
	ProbeInterval = 5,
	SecondaryRadius = 350,
	BlacklistTime = 60,
	AllowSecondary = false,   -- ระหว่างรอมอนหลักเกิด: true = ตีมอนใกล้ๆ (เลเวลต่ำกว่า) ไปก่อน / false = ยืนรอมอนหลัก ไม่สลับไปมอนเลเวลอื่น
	SecondaryMaxLevelDrop = 50, -- ใช้เมื่อเปิด AllowSecondary: มอนที่ตีแทนต้องไม่ต่ำกว่ามอนหลักเกินกี่เลเวล
	DefaultSlot = 1,
	AntiFall = true,

	-- เงื่อนไขเร่งเลเวลตามที่คุณกำหนด
	WaitMobLevel = 175,
	FishmanLordQuestMinLevel = 425, -- รับเควสบอสตัวสุดท้ายของเกาะ Fishman เมื่อเลเวลถึงจุดนี้ขึ้นไป
	Sky2BossMinLevel = 575,
}

type Mob = {
	Name: string,
	Level: number,
	Boss: boolean,
	Number: number,
	Spawn: Vector3,
}
type Island = { Quest: string?, Mobs: { Mob } }

local function V(x: number, y: number, z: number)
	return Vector3.new(x, y, z)
end

local Islands: { Island } = {
	{ Quest = "BanditQuest1", Mobs = {
		{ Name = "Bandit", Level = 5, Boss = false, Number = 1, Spawn = V(1205, 17, 1579) },
	} },
	{ Quest = "JungleQuest", Mobs = {
		{ Name = "Monkey", Level = 14, Boss = false, Number = 1, Spawn = V(-1365, 14, 156) },
		{ Name = "Gorilla", Level = 20, Boss = false, Number = 2, Spawn = V(-1262, 9, -536) },
		{ Name = "The Gorilla King", Level = 25, Boss = true, Number = 3, Spawn = V(-1089, 6, -489) },
	} },
	{ Quest = "BuggyQuest1", Mobs = {
		{ Name = "Pirate", Level = 35, Boss = false, Number = 1, Spawn = V(-1137, 6, 3941) },
		{ Name = "Brute", Level = 45, Boss = false, Number = 2, Spawn = V(-1086, 14, 4235) },
		{ Name = "Bobby", Level = 55, Boss = true, Number = 3, Spawn = V(-1133, 31, 4105) },
	} },
	{ Quest = "DesertQuest", Mobs = {
		{ Name = "Desert Bandit", Level = 60, Boss = false, Number = 1, Spawn = V(932, 5, 4485) },
		{ Name = "Desert Officer", Level = 70, Boss = false, Number = 2, Spawn = V(1632, 6, 4369) },
	} },
	{ Quest = "SnowQuest", Mobs = {
		{ Name = "Snow Bandit", Level = 90, Boss = false, Number = 1, Spawn = V(1368, 86, -1394) },
		{ Name = "Snowman", Level = 100, Boss = false, Number = 2, Spawn = V(1160, 104, -1507) },
		{ Name = "Yeti", Level = 110, Boss = true, Number = 3, Spawn = V(1118, 105, -1390) },
	} },
	{ Quest = "MarineQuest2", Mobs = {
		{ Name = "Chief Petty Officer", Level = 120, Boss = false, Number = 1, Spawn = V(-4823, 20, 4282) },
	} },
	{ Quest = "SkyQuest", Mobs = {
		{ Name = "Sky Bandit", Level = 150, Boss = false, Number = 1, Spawn = V(-5002, 277, -2860) },
		{ Name = "Dark Master", Level = 175, Boss = false, Number = 2, Spawn = V(-5171, 387, -2243) },
	} },
	{ Quest = "ImpelQuest", Mobs = {
		{ Name = "Warden", Level = 220, Boss = true, Number = 1, Spawn = V(5261, 3, 968) },
		{ Name = "Chief Warden", Level = 230, Boss = true, Number = 2, Spawn = V(5208, 3, 814) },
		{ Name = "Swan", Level = 240, Boss = true, Number = 3, Spawn = V(5048, 3, 691) },
	} },
	{ Quest = "ColosseumQuest", Mobs = {
		{ Name = "Toga Warrior", Level = 250, Boss = false, Number = 1, Spawn = V(-1953, 6, -2750) },
		{ Name = "Gladiator", Level = 275, Boss = false, Number = 2, Spawn = V(-1302, 6, -3224) },
	} },
	{ Quest = "MagmaQuest", Mobs = {
		{ Name = "Military Soldier", Level = 300, Boss = false, Number = 1, Spawn = V(-5490, 7, 8441) },
		{ Name = "Military Spy", Level = 325, Boss = false, Number = 2, Spawn = V(-5837, 76, 8800) },
		{ Name = "Magma Admiral", Level = 350, Boss = true, Number = 3, Spawn = V(-5522, 17, 8754) },
	} },
	{ Quest = "SkyExp1Quest", Mobs = {
		{ Name = "God's Guard", Level = 450, Boss = false, Number = 1, Spawn = V(-4721, 842, -1985) },
		{ Name = "Shanda", Level = 475, Boss = false, Number = 2, Spawn = V(-7684, 5544, -499) },
		{ Name = "Wysper", Level = 500, Boss = true, Number = 3, Spawn = V(-7920, 5545, -713) },
	} },
	{ Quest = "SkyExp2Quest", Mobs = {
		{ Name = "Royal Squad", Level = 525, Boss = false, Number = 1, Spawn = V(-7686, 5606, -1471) },
		{ Name = "Royal Soldier", Level = 550, Boss = false, Number = 2, Spawn = V(-7825, 5606, -2028) },
		{ Name = "Thunder God", Level = 575, Boss = true, Number = 3, Spawn = V(-7779, 5607, -2422) },
	} },
	{ Quest = "FishmanQuest", Mobs = {
		{ Name = "Fishman Warrior", Level = 375, Boss = false, Number = 1, Spawn = V(60885, 17, 1457) },
		{ Name = "Fishman Commando", Level = 400, Boss = false, Number = 2, Spawn = V(61852, 17, 1558) },
		{ Name = "Fishman Lord", Level = 425, Boss = true, Number = 3, Spawn = V(61547, 30, 1059) },
	} },
	{ Quest = "FountainQuest", Mobs = {
		{ Name = "Galley Pirate", Level = 625, Boss = false, Number = 1, Spawn = V(5620, 37, 3943) },
		{ Name = "Galley Captain", Level = 650, Boss = false, Number = 2, Spawn = V(5722, 46, 4855) },
		{ Name = "Cyborg", Level = 675, Boss = true, Number = 3, Spawn = V(6217, 7, 3990) },
	} },
}

--------------------------------------------------------------------
-- บันทึกการตั้งค่าแยกต่อไอดี
--------------------------------------------------------------------
type SavedSettings = {
	Enabled: boolean,
	AutoFruit: boolean,
	AutoQuest: boolean,
	AutoFarm: boolean,
	WaterWalk: boolean,
	AutoSaber: boolean,
	AntiFall: boolean,
	Burst: number,
	AttackHeight: number,
	SelectedTool: string,
	AutoBuso: boolean,
	AutoExp: boolean,
}

local SAVE_DIR = "PR_AutoFarm_Configs"
local BG_DIR = SAVE_DIR .. "/backgrounds"
local SAVE_FILE = SAVE_DIR .. "/user_" .. tostring(LocalPlayer.UserId) .. ".json"
genv.__PR_SAVED_CONFIGS = genv.__PR_SAVED_CONFIGS or {}

local function defaultSettings(): SavedSettings
	return {
		Enabled = true,
		AutoFruit = false,
		AutoQuest = true,
		AutoFarm = true,
		WaterWalk = true,
		AutoSaber = false,
		AntiFall = true,
		Burst = Config.Burst,
		AttackHeight = Config.AttackHeight,
		SelectedTool = "",
		AutoBuso = true,
		AutoExp = false,
	}
end

local function loadSettings(): SavedSettings
	local base = defaultSettings()
	if true then return base end -- v20: ไม่โหลดอัตโนมัติ (ใช้ปุ่ม Save/Reset ในแท็บระบบ)
	local raw: string? = nil

	pcall(function()
		if isfile and readfile and isfile(SAVE_FILE) then
			raw = readfile(SAVE_FILE)
		end
	end)

	if not raw and genv.__PR_SAVED_CONFIGS[LocalPlayer.UserId] then
		local mem = genv.__PR_SAVED_CONFIGS[LocalPlayer.UserId]
		for k, v in pairs(mem) do
			(base :: any)[k] = v
		end
		return base
	end

	if raw then
		local ok, decoded = pcall(function() return HttpService:JSONDecode(raw :: string) end)
		if ok and typeof(decoded) == "table" then
			for k, v in pairs(decoded) do
				if (base :: any)[k] ~= nil and typeof((base :: any)[k]) == typeof(v) then
					(base :: any)[k] = v
				end
			end
		end
	end
	return base
end

local saved = loadSettings()
Config.Burst = math.clamp(math.floor(saved.Burst), 1, 5)
Config.AntiFall = saved.AntiFall
Config.AttackHeight = math.clamp(saved.AttackHeight, Config.MinAttackHeight, Config.MaxAttackHeight)

local State = {
	Enabled = saved.Enabled,
	AutoFruit = saved.AutoFruit,
	AutoQuest = saved.AutoQuest,
	AutoFarm = saved.AutoFarm,
	WaterWalk = saved.WaterWalk,
	AutoSaber = saved.AutoSaber,
	SelectedTool = saved.SelectedTool,
	AutoBuso = saved.AutoBuso,
	AutoExp = saved.AutoExp,
	AutoCandyFruit = false,
	AutoCandy = false,
	PvPHunt = false,
	ESP = false,
	AimLock = false,
	SpeedRun = false,
	BringFruit = false,
	NoCooldown = false,
	AutoAccessory = false,
	AccessoryChoice = "",
	AutoChest = false,
	SkillKeys = { Z = true, X = true, C = true, V = true, F = false } :: { [string]: boolean },
	TpIdx = 1,
	AutoSkill = false,
	SkillAimPlayer = false,
	SkillAllTools = true,
	AutoBoss = false,
	BossSelect = "",
	BossQuest = true,
	BossQuestNow = false,
	AutoTeam = true,
	TeamChoice = "Pirates",
	DashButton = true,
	AutoBFRandom = false,
	AutoStat = false,
	StatChoice = "Melee",
	Status = saved.Enabled and "กำลังทำงาน" or "ปิดอยู่",
	Target = nil :: Mob?,
	TargetIsland = nil :: Island?,
	FruitBusy = false,
	ActiveQuestKey = "",
	LastQuestTime = 0,
	QuestBusy = false,
	HoldPosition = nil :: Vector3?,
}

--------------------------------------------------------------------
-- v20: เซฟ/รีเซ็ตฟังชั่นทั้งหมด "ด้วยมือ" (ไม่เซฟออโต้แล้ว) + ตัวแปรกลางของระบบใหม่ (X)
--------------------------------------------------------------------
local X: any = {}
do
	local BOOLS = { "Enabled", "AutoFruit", "AutoQuest", "AutoFarm", "WaterWalk", "AutoSaber", "AutoBuso", "AutoExp",
		"AutoCandyFruit", "AutoCandy", "PvPHunt", "ESP", "AimLock", "SpeedRun", "BringFruit", "NoCooldown", "AutoAccessory",
		"AutoChest", "AutoSkill", "AutoBFRandom", "AutoStat", "SkillAimPlayer", "SkillAllTools", "AutoBoss", "BossQuest",
		"AutoTeam", "DashButton" }
	local STRS = { "SelectedTool", "AccessoryChoice", "StatChoice", "BossSelect", "TeamChoice" }
	local NUMS = { "Burst", "AttackHeight", "BehindDist", "AimRange", "RunSpeed", "TpHeight", "SkillRange" }
	local CBOOLS = { "AntiFall", "FaceFlat", "AllowSecondary", "SkillKeepGameDuration" }

	X.FUNC_FILE = SAVE_DIR .. "/functions_" .. tostring(LocalPlayer.UserId) .. ".json"
	X.primed = false
	X.skillBusy = false
	X.faceUntil = 0
	X.aimPartLive = nil
	X.logAll = false
	X.allLog = {}
	function X.aimWanted(): boolean return false end
	function X.castHeld(_k: string) end

	function X.snapshot(): any
		local t: any = { S = {}, T = {}, N = {}, C = {}, K = {} }
		local st: any = State
		local cf: any = Config
		for _, k in ipairs(BOOLS) do t.S[k] = st[k] == true end
		for _, k in ipairs(STRS) do t.T[k] = tostring(st[k] or "") end
		for _, k in ipairs(NUMS) do t.N[k] = cf[k] end
		for _, k in ipairs(CBOOLS) do t.C[k] = cf[k] == true end
		for k, v in pairs(State.SkillKeys) do t.K[k] = (v == true) end
		return t
	end

	function X.apply(t: any)
		if type(t) ~= "table" then return end
		local st: any = State
		local cf: any = Config
		if type(t.S) == "table" then
			for _, k in ipairs(BOOLS) do if type(t.S[k]) == "boolean" then st[k] = t.S[k] end end
		end
		if type(t.T) == "table" then
			for _, k in ipairs(STRS) do if type(t.T[k]) == "string" then st[k] = t.T[k] end end
		end
		if type(t.N) == "table" then
			for _, k in ipairs(NUMS) do if type(t.N[k]) == "number" then cf[k] = t.N[k] end end
		end
		if type(t.C) == "table" then
			for _, k in ipairs(CBOOLS) do if type(t.C[k]) == "boolean" then cf[k] = t.C[k] end end
		end
		if type(t.K) == "table" then
			for k, v in pairs(t.K) do if type(v) == "boolean" then State.SkillKeys[k] = v end end
		end
		Config.Burst = math.clamp(math.floor(Config.Burst), 1, 5)
		Config.AttackHeight = math.clamp(Config.AttackHeight, Config.MinAttackHeight, Config.MaxAttackHeight)
		Config.BehindDist = math.clamp(Config.BehindDist, Config.MinBehind, Config.MaxBehind)
		State.Status = State.Enabled and "กำลังทำงาน" or "ปิดอยู่"
	end

	X.defaults = X.snapshot()

	function X.saveAll(): boolean
		local snap = X.snapshot()
		genv.__PR_FUNCS = genv.__PR_FUNCS or {}
		genv.__PR_FUNCS[LocalPlayer.UserId] = snap
		local ok = false
		pcall(function()
			if writefile then
				if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
				writefile(X.FUNC_FILE, HttpService:JSONEncode(snap))
				ok = true
			end
		end)
		return ok
	end

	function X.loadAll()
		local raw: string? = nil
		pcall(function()
			if isfile and readfile and isfile(X.FUNC_FILE) then raw = readfile(X.FUNC_FILE) end
		end)
		if raw then
			local ok, dec = pcall(function() return HttpService:JSONDecode(raw :: string) end)
			if ok then X.apply(dec) return end
		end
		if genv.__PR_FUNCS and genv.__PR_FUNCS[LocalPlayer.UserId] then X.apply(genv.__PR_FUNCS[LocalPlayer.UserId]) end
	end

	function X.resetAll()
		X.apply(X.defaults)
		genv.__PR_FUNCS = nil
		pcall(function()
			if delfile and isfile and isfile(X.FUNC_FILE) then delfile(X.FUNC_FILE)
			elseif writefile then writefile(X.FUNC_FILE, "{}") end
		end)
	end

	X.loadAll() -- โหลดเฉพาะที่คุณเคยกด "Save ฟังชั่นทั้งหมด" ไว้เอง
end

local function saveSettings()
	local payload: SavedSettings = {
		Enabled = State.Enabled,
		AutoFruit = State.AutoFruit,
		AutoQuest = State.AutoQuest,
		AutoFarm = State.AutoFarm,
		WaterWalk = State.WaterWalk,
		AutoSaber = State.AutoSaber,
		AntiFall = Config.AntiFall,
		Burst = Config.Burst,
		AttackHeight = Config.AttackHeight,
		SelectedTool = State.SelectedTool,
		AutoBuso = State.AutoBuso,
		AutoExp = State.AutoExp,
	}
	genv.__PR_SAVED_CONFIGS[LocalPlayer.UserId] = table.clone(payload)
	pcall(function()
		if writefile then
			if makefolder then
				if not isfolder or not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
				if not isfolder or not isfolder(BG_DIR) then makefolder(BG_DIR) end
			end
			writefile(SAVE_FILE, HttpService:JSONEncode(payload))
		end
	end)
end

local connections: { RBXScriptConnection } = {}
local alive = true

--------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------
local function getChar(): (Model?, BasePart?, Humanoid?)
	local ch = LocalPlayer.Character
	if not ch then return nil, nil, nil end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	local hum = ch:FindFirstChildOfClass("Humanoid")
	if hrp and hrp:IsA("BasePart") and hum and hum.Health > 0 then
		return ch, hrp, hum
	end
	return nil, nil, nil
end

local function getLevel(): number
	local v = LocalPlayer:FindFirstChild("Level")
	if v and v:IsA("IntValue") then return v.Value end
	local d = LocalPlayer:FindFirstChild("Data")
	local l = d and d:FindFirstChild("Level")
	if l and l:IsA("IntValue") then return l.Value end
	return 1
end

local function setStatus(s: string)
	State.Status = s
end

--------------------------------------------------------------------
-- ระบบล็อกตัวไม่ให้ร่วงตกแมพ
--------------------------------------------------------------------
local anchorPart = Instance.new("Part")
anchorPart.Name = "PR_AntiFallAnchor"
anchorPart.Size = Vector3.new(12, 1, 12)
anchorPart.Anchored = true
anchorPart.CanCollide = true
anchorPart.Transparency = 1
anchorPart.CanQuery = false
anchorPart.CanTouch = false

local function updateAntiFall()
	local ch, hrp, hum = getChar()
	if not ch or not hrp or not hum or not State.Enabled or not Config.AntiFall then
		anchorPart.Parent = nil
		State.HoldPosition = nil
		return
	end

	local vel = hrp.AssemblyLinearVelocity
	if vel.Y < -2 then
		hrp.AssemblyLinearVelocity = Vector3.new(vel.X * 0.2, 0, vel.Z * 0.2)
	end

	local hasActiveEnemy = false
	if State.AutoFarm and not State.FruitBusy then
		local cur = rawget(_G, "__PR_CUR_ENEMY") :: Model?
		if cur and cur.Parent then
			local eh = cur:FindFirstChildOfClass("Humanoid")
			local er = cur:FindFirstChild("HumanoidRootPart")
			if eh and eh.Health > 0 and er and er:IsA("BasePart") then
				hasActiveEnemy = true
			end
		end
	end

	if not hasActiveEnemy and not State.FruitBusy then
		if not State.HoldPosition then
			State.HoldPosition = hrp.Position
		end
		local hold = State.HoldPosition
		if hold.Y < 2 then
			hold = Vector3.new(hold.X, 12, hold.Z)
			State.HoldPosition = hold
		end
		anchorPart.CFrame = CFrame.new(hold.X, hold.Y - 3.6, hold.Z)
		anchorPart.Parent = workspace
		if (hrp.Position - hold).Magnitude > 1.5 then
			hrp.CFrame = CFrame.new(hold)
		end
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	else
		State.HoldPosition = nil
		anchorPart.Parent = nil
	end
end

--------------------------------------------------------------------
-- ค้นหามอน / บอส + กลยุทธ์เร่งเลเวลไว
--------------------------------------------------------------------
local Discovered: Island = { Quest = nil, Mobs = {} }
table.insert(Islands, Discovered)

local function findMobByName(name: string): (Mob?, Island?)
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name == name then return m, isl end
		end
	end
	return nil, nil
end

local function allMobsSorted(): { { Mob: Mob, Island: Island } }
	local list = {}
	for _, isl in ipairs(Islands) do
		for _, m in ipairs(isl.Mobs) do
			if m.Name ~= Config.SaberBossName then
				table.insert(list, { Mob = m, Island = isl })
			end
		end
	end
	table.sort(list, function(a, b)
		if a.Mob.Level ~= b.Mob.Level then return a.Mob.Level < b.Mob.Level end
		return a.Mob.Number < b.Mob.Number
	end)
	return list
end

local SortedMobs = allMobsSorted()
local Blacklist: { [string]: number } = {}
local missingSince: { [string]: number } = {}
local waitPing: { [string]: number } = {}

local function scanWorld()
	local found: { [string]: { pos: Vector3, lv: number, boss: boolean } } = {}
	local function consider(label: string, pos: Vector3?)
		if not pos then return end
		local name, lv = string.match(label, "^(.-)%s*%[Lv%.%s*(%d+)%]")
		if name and lv then
			found[name] = { pos = pos, lv = tonumber(lv) :: number, boss = string.find(label, "%[Boss%]") ~= nil }
		end
	end
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local es = wo and wo:FindFirstChild("EnemySpawns")
	if es then
		for _, d in ipairs(es:GetDescendants()) do
			if d:IsA("BasePart") then consider(d.Name, d.Position) end
		end
	end
	if Enemies then
		for _, e in ipairs(Enemies:GetChildren()) do
			local lbl = e:GetAttribute("SpawnPartName")
			if typeof(lbl) == "string" and e:IsA("Model") then consider(lbl, e:GetPivot().Position) end
		end
	end
	local added = false
	for name, info in pairs(found) do
		local m = findMobByName(name)
		if m then
			if (m.Spawn - info.pos).Magnitude > 5 then m.Spawn = info.pos end
		elseif Config.AutoDiscover then
			table.insert(Discovered.Mobs, { Name = name, Level = info.lv, Boss = info.boss, Number = 0, Spawn = info.pos })
			added = true
		end
	end
	if added then SortedMobs = allMobsSorted() end
end

local function findAliveEnemy(name: string): Model?
	if not Enemies then return nil end
	local _, hrp = getChar()
	local best: Model? = nil
	local bestD = math.huge
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") and e:GetAttribute("SpawnName") == name then
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if eh and er and eh.Health > 0 and er:IsA("BasePart") then
				local d = hrp and (er.Position - hrp.Position).Magnitude or 0
				if d < bestD then bestD = d; best = e end
			end
		end
	end
	return best
end

local bossCache: { [string]: { alive: boolean, t: number } } = {}

-- เช็คบอสจากโฟลเดอร์ workspace.Enemies อย่างเดียว: ไม่วาป ไม่ขอ stream ไม่รอ (ตัดสินใจทันที)
local function bossAlive(mob: Mob): boolean
	local isAlive = findAliveEnemy(mob.Name) ~= nil
	bossCache[mob.Name] = { alive = isAlive, t = os.clock() }
	return isAlive
end

-- บอสที่วนกลับมาตีเมื่อเลเวลถึงและบอสเกิด (เริ่มตั้งแต่ ImpelQuest ขึ้นไปเมื่อ Lv >= 175)
local function isCycleBoss(mob: Mob): boolean
	return mob.Boss == true and mob.Level >= 220
end

local function findAvailableCycleBoss(lv: number): (Mob?, Island?)
	if lv < Config.WaitMobLevel then return nil, nil end
	-- เรียงจากบอสเวลสูงไปต่ำ เพื่อให้เก็บตัวใหญ่/เวลสูงก่อน (เช่น Cyborg, Thunder God, Swan, Chief Warden, Warden)
	for i = #SortedMobs, 1, -1 do
		local entry = SortedMobs[i]
		local m = entry.Mob
		if isCycleBoss(m) and m.Level <= lv then
			if m.Name == "Thunder God" and lv < Config.Sky2BossMinLevel then
				continue
			end
			local bl = Blacklist[m.Name]
			if not (bl and os.clock() < bl) and bossAlive(m) then
				return m, entry.Island
			end
		end
	end
	return nil, nil
end

-- ฟามหลัก = มอน "ไม่ใช่บอสล่า" ที่เลเวลสูงสุดซึ่ง <= เลเวลเรา (เกาะไหนก็ตามที่เลเวลถึงล่าสุด)
-- ไม่ย้อนไปมอนเกาะเก่า: ถ้ามอนตัวนั้นยังไม่เกิด จะเลือกตัวที่ต่ำกว่า "ในเกาะเดียวกัน" เท่านั้น
-- (บอสล่า = ตัวเกาะคุกขึ้นไป ไปตีเฉพาะตอนมันเกิด แยกอยู่ใน findAvailableCycleBoss)
local function getLevelPrimaryMob(lv: number): (Mob?, Island?)
	local home: { Mob: Mob, Island: Island }? = nil
	for _, e in ipairs(SortedMobs) do
		if not isCycleBoss(e.Mob) and e.Mob.Level <= lv then home = e end
	end
	if not home then home = SortedMobs[1] end
	if not home then return nil, nil end

	local isl = home.Island
	local cands: { Mob } = {}
	for _, m in ipairs(isl.Mobs) do
		if m.Name ~= Config.SaberBossName and not isCycleBoss(m) and m.Level <= math.max(lv, home.Mob.Level) then
			table.insert(cands, m)
		end
	end
	table.sort(cands, function(a, b) return a.Level > b.Level end)
	for _, m in ipairs(cands) do
		local bl = Blacklist[m.Name]
		if not (bl and os.clock() < bl) and (not m.Boss or bossAlive(m)) then
			return m, isl
		end
	end
	return home.Mob, isl -- ทุกตัวในเกาะถูกพักไว้: รอที่เกาะเดิม ไม่ข้ามไปเกาะอื่น
end

-- ตัดสินใจ: 1) บอสล่าที่เลเวลถึงและเกิดอยู่ -> ไปตี  2) ไม่งั้นฟามหลักในเกาะปัจจุบัน
local function pickTarget(): (Mob?, Island?, string?)
	local lv = getLevel()
	if lv >= Config.WaitMobLevel then
		local cBoss, cIsl = findAvailableCycleBoss(lv)
		if cBoss and cIsl then
			return cBoss, cIsl, "BOSS"
		end
	end
	local primary, pIsl = getLevelPrimaryMob(lv)
	if primary and pIsl then return primary, pIsl, "MAIN" end
	return nil, nil, nil
end

--------------------------------------------------------------------
-- เควส (รองรับเงื่อนไขรับเควสบอสเกาะ Fishman เฉพาะตอนเลเวลถึง)
--------------------------------------------------------------------
local function isQuestActive(): boolean?
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local main = pg and pg:FindFirstChild("Main")
	local q = main and main:FindFirstChild("Quest")
	if q and q:IsA("GuiObject") then return q.Visible end
	return nil
end

local function canTakeQuestForMob(mob: Mob, isl: Island, lv: number): boolean
	if not isl.Quest or mob.Number <= 0 then return false end
	-- บอสตัวสุดท้ายของเกาะ Fishman (Fishman Lord): รับเควสเฉพาะเมื่อเลเวลถึงตามที่กำหนด
	if mob.Name == "Fishman Lord" and lv < Config.FishmanLordQuestMinLevel then
		return false
	end
	return true
end

local function ensureQuestForTarget(mob: Mob, isl: Island)
	if not (State.AutoQuest or State.BossQuestNow) or not QuestRemote then return end
	local lv = getLevel()
	if not canTakeQuestForMob(mob, isl, lv) then return end
	if State.QuestBusy then return end

	local questKey = tostring(isl.Quest) .. ":" .. tostring(mob.Number)
	local active = isQuestActive()
	if active == true and State.ActiveQuestKey == questKey then return end
	if active == nil and os.clock() - State.LastQuestTime < Config.QuestRefresh * 2 and State.ActiveQuestKey == questKey then return end
	if os.clock() - State.LastQuestTime < 0.8 then return end

	State.QuestBusy = true
	task.spawn(function()
		setStatus(("รับเควส %s #%d (%s)"):format(tostring(isl.Quest), mob.Number, mob.Name))
		pcall(function()
			(QuestRemote :: any):InvokeServer("StartQuest", { Number = mob.Number, Table = isl.Quest :: string })
		end)
		State.ActiveQuestKey = questKey
		State.LastQuestTime = os.clock()
		State.QuestBusy = false
	end)
end

--------------------------------------------------------------------
-- ผลไม้ / ไอเทมตก
--------------------------------------------------------------------
local fruitTried: { [Instance]: boolean } = {}

local function isFreeFruit(o: Instance): boolean
	if not o:IsA("Tool") or fruitTried[o] then return false end
	if not (o:GetAttribute("WorldFruit") or o:GetAttribute("PhysicalFruit")) then return false end
	if not o:FindFirstChild("Handle") then return false end
	if o:FindFirstAncestorOfClass("Backpack") or o:FindFirstAncestorOfClass("Humanoid") then return false end
	local m = o:FindFirstAncestorOfClass("Model")
	if m and (m:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(m)) then return false end
	return true
end

local function findDroppedFruit(): Tool?
	for _, o in ipairs(workspace:GetChildren()) do
		if isFreeFruit(o) then return o :: Tool end
	end
	local wo = workspace:FindFirstChild("_WorldOrigin")
	local fs = wo and wo:FindFirstChild("FruitSpawns")
	if fs then
		for _, o in ipairs(fs:GetDescendants()) do
			if isFreeFruit(o) then return o :: Tool end
		end
	end
	return nil
end

local function collectFruit(fruit: Tool)
	State.FruitBusy = true
	State.HoldPosition = nil
	fruitTried[fruit] = true
	local _, hrp = getChar()
	local handle = fruit:FindFirstChild("Handle")
	if hrp and handle and handle:IsA("BasePart") then
		setStatus("เก็บผลไม้: " .. tostring(fruit:GetAttribute("FruitName") or fruit.Name))
		local back = hrp.CFrame
		local origPos = handle.Position -- ตำแหน่งจริงที่เซิร์ฟเวอร์เห็น (ก่อนเราดึง)
		local function picked(): boolean
			return fruit.Parent == nil or fruit:FindFirstAncestorOfClass("Backpack") ~= nil or fruit.Parent == LocalPlayer.Character
		end
		local function poke()
			pcall(function()
				local fti = (firetouchinterest :: any)
				if fti and handle.Parent then fti(hrp, handle, 0); fti(hrp, handle, 1) end
				local fpp = (fireproximityprompt :: any)
				local fcd = (fireclickdetector :: any)
				for _, d in ipairs(fruit:GetDescendants()) do
					if fpp and d:IsA("ProximityPrompt") then fpp(d) end
					if fcd and d:IsA("ClickDetector") then fcd(d) end
				end
			end)
		end
		if State.BringFruit then
			-- Bring: 1) ลองดึงผลมาหาตัวสั้นๆ  2) ถ้าเซิร์ฟเวอร์ไม่ยอมรับ -> วาปเข้าไปที่ผล เก็บ แล้ววาปกลับที่เดิมทันที
			pcall(function()
				if setsimulationradius then setsimulationradius(math.huge, math.huge) end
				if sethiddenproperty then sethiddenproperty(LocalPlayer, "SimulationRadius", math.huge) end
			end)
			local t0 = os.clock()
			while alive and State.Enabled and fruit.Parent and not picked() and os.clock() - t0 < 0.5 do
				pcall(function()
					handle.CanCollide = false
					handle.AssemblyLinearVelocity = Vector3.zero
					handle.CFrame = hrp.CFrame
				end)
				poke()
				task.wait()
			end
			local t1 = os.clock()
			while alive and State.Enabled and fruit.Parent and not picked() and os.clock() - t1 < 2.5 do
				pcall(function()
					hrp.CFrame = CFrame.new(origPos + Vector3.new(0, 1.5, 0))
					hrp.AssemblyLinearVelocity = Vector3.zero
				end)
				poke()
				task.wait(0.1)
			end
			pcall(function()
				if hrp.Parent then
					hrp.CFrame = back
					hrp.AssemblyLinearVelocity = Vector3.zero
				end
			end)
		else
			hrp.CFrame = handle.CFrame + Vector3.new(0, 2, 0)
			local startedAt = os.clock()
			while alive and State.Enabled and fruit.Parent and not picked() and os.clock() - startedAt < 4 do
				poke()
				task.wait(0.15)
			end
		end
	end
	State.FruitBusy = false
end

--------------------------------------------------------------------
-- กันน้ำ (เบาเครื่อง ไม่สแกน Region3 ทุกเฟรม)
--------------------------------------------------------------------
local waterPart = Instance.new("Part")
waterPart.Name = "WaterShield"
waterPart.Size = Vector3.new(30, 1, 30)
waterPart.Anchored = true
waterPart.CanCollide = true
waterPart.Transparency = 1
waterPart.CanQuery = false
waterPart.CanTouch = false

local rayParams = RaycastParams.new()
rayParams.IgnoreWater = false
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local lastWaterCheck = 0

-- กันน้ำ: ยิงเรย์ลงหาผิวน้ำ (น้ำ Terrain หรือพาร์ทชื่อมี water) แล้วสร้างแผ่นใต้เท้าที่ผิวน้ำ
local function isWaterHit(res: RaycastResult): boolean
	if res.Material == Enum.Material.Water then return true end
	local inst = res.Instance
	return inst ~= nil and inst:IsA("BasePart") and (inst.Name:lower():find("water", 1, true) ~= nil or inst.Material == Enum.Material.Water)
end

local function updateWater()
	local ch, hrp, hum = getChar()
	if not ch or not hrp or not hum or not State.WaterWalk then
		waterPart.Parent = nil
		return
	end
	if os.clock() - lastWaterCheck < 0.05 then return end
	lastWaterCheck = os.clock()

	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false) end)
	rayParams.FilterDescendantsInstances = { ch, waterPart, anchorPart, Enemies :: any }
	rayParams.IgnoreWater = false

	-- 1) จากเหนือหัวลงมา (กรณีตัวอยู่ใต้ผิวน้ำก็เจอผิวน้ำ)  2) จากตัวลงมา
	local surfaceY: number? = nil
	local res = workspace:Raycast(hrp.Position + Vector3.new(0, 60, 0), Vector3.new(0, -140, 0), rayParams)
	if res and isWaterHit(res) then surfaceY = res.Position.Y end
	if not surfaceY then
		local res2 = workspace:Raycast(hrp.Position + Vector3.new(0, 3, 0), Vector3.new(0, -30, 0), rayParams)
		if res2 and isWaterHit(res2) then surfaceY = res2.Position.Y end
	end

	if surfaceY then
		waterPart.Size = Vector3.new(40, 1, 40)
		waterPart.CFrame = CFrame.new(hrp.Position.X, surfaceY - 0.5, hrp.Position.Z)
		waterPart.Parent = workspace
		if hrp.Position.Y < surfaceY - 1 and not State.AutoFarm then
			hrp.CFrame = hrp.CFrame + Vector3.new(0, (surfaceY + 4) - hrp.Position.Y, 0)
		end
	else
		waterPart.Parent = nil
	end
end

--------------------------------------------------------------------
-- สแกนของในตัว/กระเป๋า + เลือกอาวุธที่จะใช้ฟาม
--------------------------------------------------------------------
local selfEquip = false
local lastTool: Tool? = nil

local function hookCharacter(ch: Model)
	table.insert(connections, ch.ChildAdded:Connect(function(c)
		if c:IsA("Tool") and not selfEquip then lastTool = c end
	end))
end
if LocalPlayer.Character then hookCharacter(LocalPlayer.Character) end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(hookCharacter))

local function allTools(): { Tool }
	local list: { Tool } = {}
	local seen: { [string]: boolean } = {}
	local ch = LocalPlayer.Character
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, holder in ipairs({ ch, bp }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and not seen[t.Name] then
					seen[t.Name] = true
					table.insert(list, t)
				end
			end
		end
	end
	table.sort(list, function(a, b)
		local oa = a:GetAttribute("ToolGiverOrder") or 99
		local ob = b:GetAttribute("ToolGiverOrder") or 99
		if oa ~= ob then return oa < ob end
		return a.Name:lower() < b.Name:lower()
	end)
	return list
end

local function getAttackTool(): Tool?
	local list = allTools()
	if State.SelectedTool ~= "" then
		for _, t in ipairs(list) do
			if t.Name == State.SelectedTool then
				return t
			end
		end
	end
	if lastTool and lastTool.Parent and (lastTool.Parent == LocalPlayer.Character or lastTool.Parent == LocalPlayer:FindFirstChildOfClass("Backpack")) then
		return lastTool
	end
	return list[Config.DefaultSlot] or list[1]
end

--------------------------------------------------------------------
-- Loops
--------------------------------------------------------------------
local currentEnemy: Model? = nil

local function setEnemyRef(m: Model?)
	currentEnemy = m
	rawset(_G, "__PR_CUR_ENEMY", m)
end

local function findSecondary(center: Vector3, lv: number, primaryName: string, primaryLv: number): Model?
	if not Enemies or not Config.AllowSecondary then return nil end
	local best: Model? = nil
	local bestD = Config.SecondaryRadius
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") and not e:GetAttribute("IsBoss") then
			local sn = e:GetAttribute("SpawnName")
			local lbl = e:GetAttribute("SpawnPartName")
			local elv = typeof(lbl) == "string" and tonumber(string.match(lbl, "%[Lv%.%s*(%d+)%]")) or nil
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if sn ~= Config.SaberBossName and sn ~= primaryName and elv and elv <= lv and elv >= primaryLv - Config.SecondaryMaxLevelDrop and eh and eh.Health > 0 and er and er:IsA("BasePart") then
				local d = (er.Position - center).Magnitude
				if d < bestD then bestD = d; best = e end
			end
		end
	end
	return best
end

--------------------------------------------------------------------
-- ตัวช่วย: โหลดแมพ / หาของ / จิ้มของ (ใช้กับเควส Saber)
--------------------------------------------------------------------
local function streamTo(pos: Vector3)
	pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 3) end)
end

local function inventoryHas(sub: string): Tool?
	sub = sub:lower()
	local holders = { LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }
	for _, h in ipairs(holders) do
		if h then
			for _, t in ipairs(h:GetChildren()) do
				if t:IsA("Tool") and t.Name:lower():find(sub, 1, true) then return t end
			end
		end
	end
	return nil
end

local function partsOf(inst: Instance): { BasePart }
	local list: { BasePart } = {}
	if inst:IsA("BasePart") then table.insert(list, inst) end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(list, d) end
	end
	return list
end

local function ownerPart(i: Instance): BasePart?
	local p: Instance? = i
	while p and not p:IsA("BasePart") do p = p.Parent end
	return p :: BasePart?
end

-- เลือก "ชิ้นที่ต้องจิ้มจริง": ชิ้นที่มี Prompt/ClickDetector/TouchInterest ก่อน
-- ไม่ใช้ศูนย์กลางโมเดล (ศูนย์กลางมักไม่ตรงกับตัวแก้ว) ถ้าไม่มี ใช้ชิ้นใหญ่สุด (MeshPart ได้แต้มเพิ่ม)
local function targetPart(inst: Instance): BasePart?
	if inst:IsA("BasePart") then return inst end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") or d:IsA("ClickDetector") or d:IsA("TouchTransmitter") then
			local p = ownerPart(d)
			if p then return p end
		end
	end
	local best: BasePart? = nil
	local bestV = -1
	for _, p in ipairs(partsOf(inst)) do
		local v = p.Size.X * p.Size.Y * p.Size.Z
		if p:IsA("MeshPart") then v *= 2 end
		if v > bestV then bestV = v best = p end
	end
	return best
end

local function mapFind(name: string, under: string?): Instance?
	local map = workspace:FindFirstChild("Map")
	if not map then return nil end
	local root: Instance? = map
	if under then root = map:FindFirstChild(under) end
	if not root then return nil end
	return root:FindFirstChild(name, true)
end

local function visit(pos: Vector3, stay: number?)
	local _, hrp = getChar()
	if not hrp then return end
	streamTo(pos)
	local at = pos + Vector3.new(0, 4, 0)
	hrp.CFrame = CFrame.new(at)
	hrp.AssemblyLinearVelocity = Vector3.zero
	State.HoldPosition = at
	task.wait(stay or 0.4)
end

-- วาปไปที่ชิ้นจริง แล้วจิ้มด้วยทุกวิธี: ProximityPrompt / ClickDetector / ชนด้วยตัว+ของที่ถือ
local function interact(inst: Instance, stay: number?): boolean
	local ch, hrp = getChar()
	if not ch or not hrp then return false end
	local tp = targetPart(inst)
	if not tp then return false end
	local at = tp.Position + Vector3.new(0, tp.Size.Y / 2 + 3, 0)
	hrp.CFrame = CFrame.new(at)
	hrp.AssemblyLinearVelocity = Vector3.zero
	State.HoldPosition = at
	task.wait(0.2)

	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			pcall(function() d.HoldDuration = 0 end)
			if fireproximityprompt then pcall(fireproximityprompt, d) end
		elseif d:IsA("ClickDetector") then
			if fireclickdetector then pcall(fireclickdetector, d) end
		end
	end
	if inst:IsA("ProximityPrompt") and fireproximityprompt then pcall(fireproximityprompt, inst) end

	if firetouchinterest then
		local handle: BasePart? = nil
		for _, t in ipairs(ch:GetChildren()) do
			if t:IsA("Tool") then
				local h = t:FindFirstChild("Handle")
				if h and h:IsA("BasePart") then handle = h end
			end
		end
		for i, p in ipairs(partsOf(inst)) do
			if i > 40 then break end
			pcall(function()
				firetouchinterest(hrp, p, 0)
				if handle then firetouchinterest(handle, p, 0) end
				firetouchinterest(hrp, p, 1)
				if handle then firetouchinterest(handle, p, 1) end
			end)
		end
	end
	task.wait(stay or 0.5)
	return true
end

local function equipByName(sub: string)
	local t = inventoryHas(sub)
	local ch, _, hum = getChar()
	if t and ch and hum and t.Parent ~= ch then
		selfEquip = true
		pcall(function() hum:EquipTool(t) end)
		selfEquip = false
	end
end

--------------------------------------------------------------------
-- เควสหา Saber (ทำก่อนตี Saber Expert)
-- ประตูทางเข้า = Map.Jungle.Final.Invis : Transparency == 1 แปลว่าเปิดแล้ว (ไม่ต้องทำเควส)
-- ขั้น: 1 เหยียบแผ่น 1-5 > 2 เอาคบเพลิง > 3 เผาไฟทะเลทราย > 4 เอาแก้ว > 5 รองหยดน้ำ > 6 คุยลุง/คนรวย > ตรวจประตู
--------------------------------------------------------------------
local SQ = { step = 1, tries = 0, rounds = 0 }

local function saberDoorOpen(): boolean?
	local final = mapFind("Final", "Jungle")
	local invis = final and final:FindFirstChild("Invis")
	if invis and invis:IsA("BasePart") then return invis.Transparency >= 0.95 end
	return nil
end

local function saberReady(): boolean
	-- พร้อมตีบอสก็ต่อเมื่อ "ประตูล่องหน" (Map.Jungle.Final.Invis โปร่งใส) เท่านั้น (ไม่เชื่อ attribute อย่างเดียวแล้ว)
	local d = saberDoorOpen()
	if d == nil then
		streamTo(Config.SaberDoorPos)
		task.wait(0.4)
		d = saberDoorOpen()
	end
	return d == true
end

local function saberStep(): boolean
	if saberReady() then
		State.HoldPosition = nil
		return true
	end
	local ch, hrp = getChar()
	if not ch or not hrp then return false end
	local step = SQ.step

	if step == 1 then
		setStatus("Saber เควส 1/6: เหยียบแผ่น 1-5")
		local plates = mapFind("QuestPlates", "Jungle")
		for i = 1, 5 do
			local pl = plates and plates:FindFirstChild("Plate" .. i)
			if not pl then
				visit(Config.SaberPlatePos[i], 0.5)
				plates = plates or mapFind("QuestPlates", "Jungle")
				pl = plates and plates:FindFirstChild("Plate" .. i)
			end
			if pl then interact(pl, 0.6) end
		end
		SQ.step = 2
		SQ.tries = 0

	elseif step == 2 then
		if inventoryHas("torch") then SQ.step = 3 SQ.tries = 0 return false end
		setStatus("Saber เควส 2/6: เอาคบเพลิง")
		visit(Config.SaberRiddle1Pos, 0.4)
		local torch = mapFind("Torch", "Jungle") or mapFind("Torch")
		if torch then interact(torch, 0.8) end
		SQ.tries += 1
		if inventoryHas("torch") or SQ.tries >= 4 then SQ.step = 3 SQ.tries = 0 end

	elseif step == 3 then
		setStatus("Saber เควส 3/6: เผาไฟทะเลทราย")
		equipByName("torch")
		visit(Config.SaberBurnPos, 0.4)
		local burn = mapFind("Burn", "Desert")
		local fire = burn and (burn:FindFirstChild("Fire") or burn)
		if fire then interact(fire, 1.2) end
		SQ.tries += 1
		if SQ.tries >= 2 then SQ.step = 4 SQ.tries = 0 end

	elseif step == 4 then
		if inventoryHas("cup") then SQ.step = 5 SQ.tries = 0 return false end
		setStatus("Saber เควส 4/6: เอาแก้ว")
		visit(Config.SaberRiddle2Pos, 0.4)
		local cup = mapFind("Cup", "Desert")
		if cup then interact(cup, 0.8) end
		SQ.tries += 1
		if inventoryHas("cup") or SQ.tries >= 4 then SQ.step = 5 SQ.tries = 0 end

	elseif step == 5 then
		setStatus("Saber เควส 5/6: รองหยดน้ำ")
		equipByName("cup")
		local map = workspace:FindFirstChild("Map")
		local desert = map and map:FindFirstChild("Desert")
		streamTo(Config.SaberIcePos)
		task.wait(0.6)

		-- จุดปล่อยหยดน้ำจริง: ตำแหน่งของ ParticleEmitter ใน ParticleDrop (ไม่ใช้ศูนย์กลางโมเดล)
		local drop = mapFind("ParticleDrop", "Ice") or mapFind("ParticleDrop")
		local src = Config.SaberIcePos
		if drop then
			local found = false
			for _, d in ipairs(drop:GetDescendants()) do
				if d:IsA("ParticleEmitter") then
					local op = ownerPart(d)
					if op then src = op.Position found = true break end
				end
			end
			if not found then
				local tp = targetPart(drop)
				src = tp and tp.Position or drop:GetPivot().Position
			end
		end

		-- หาพื้นใต้จุดหยด แล้วไปยืนตรงนั้น ถือแก้วค้างไว้
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { ch, waterPart, anchorPart }
		local ground = workspace:Raycast(src, Vector3.new(0, -300, 0), rp)
		local gy = (ground and ground.Position.Y or (src.Y - 12)) + 3
		-- ถอยตัวออกจากจุดหยด แล้วหันหน้าเข้าหาจุดหยด เพื่อให้แก้วที่ถืออยู่ด้านหน้ามือไปอยู่ใต้หยดพอดี
		local stand = Vector3.new(src.X, gy, src.Z + Config.SaberBackOff)
		hrp.CFrame = CFrame.lookAt(stand, Vector3.new(src.X, gy, src.Z))
		hrp.AssemblyLinearVelocity = Vector3.zero
		State.HoldPosition = stand
		task.wait(6) -- ยืนรอให้หยดน้ำตกใส่แก้ว

		-- แก้วที่วางอยู่ใกล้จุดหยด (ถ้ามี) ลองจิ้มด้วย
		if not inventoryHas("water") and map then
			local best: Instance? = nil
			local bestD = 120
			for _, d in ipairs(map:GetDescendants()) do
				if d.Name == "Cup" and not (desert and d:IsDescendantOf(desert)) then
					local p = targetPart(d)
					if p then
						local dist = (p.Position - src).Magnitude
						if dist < bestD then bestD = dist best = d end
					end
				end
			end
			if best then interact(best, 3) end
		end
		SQ.tries += 1
		if inventoryHas("water") or SQ.tries >= 3 then SQ.step = 6 SQ.tries = 0 end

	elseif step == 6 then
		setStatus("Saber เควส 6/6: คุยลุง/คนรวย")
		local function callRemotes()
			if Remotes then
				local a: any = Remotes:FindFirstChild("ShankPuzzleRequest")
				local b: any = Remotes:FindFirstChild("RichManRequest")
				if a then pcall(function() a:InvokeServer() end) end
				if b then pcall(function() b:InvokeServer("Talk") end) end
			end
		end
		-- NPC บนเกาะน้ำแข็ง (พิกัดจากดัมพ์) ไปยืนใกล้ๆ แล้วเรียกรีโมท เผื่อเซิร์ฟเวอร์เช็คระยะ
		local npcs = workspace:FindFirstChild("NPCs")
		for _, n in ipairs({ "Wenlock", "Sick Man", "Sword Dealer of the East" }) do
			if LocalPlayer:GetAttribute("ShanksPuzzleComplete") == true then break end
			local npc = npcs and npcs:FindFirstChild(n)
			local pos = Config.SaberNpcPos[n]
			if npc and npc:IsA("Model") then pos = npc:GetPivot().Position end
			if pos then
				visit(pos + Vector3.new(0, 0, 4), 0.5)
				callRemotes()
				task.wait(0.4)
			end
		end
		callRemotes()
		State.HoldPosition = nil
		task.wait(0.8)
		SQ.step = 7

	elseif step == 7 then
		-- หลังคุยลุง/คนรวย (และตีบอสแล้ว) : หากุญแจแล้วเก็บ
		setStatus("Saber เควส: หากุญแจ")
		local keyTool = inventoryHas("key")
		if not keyTool then
			local found: Instance? = nil
			for _, d in ipairs(workspace:GetDescendants()) do
				if (d:IsA("BasePart") or d:IsA("Tool") or d:IsA("Model")) and d.Name:lower():find("key", 1, true)
					and not d:IsDescendantOf(ch) and not (Enemies and d:IsDescendantOf(Enemies)) then
					found = d
					break
				end
			end
			if found then interact(found, 1.0) end
		end
		SQ.step = 8

	elseif step == 8 then
		-- วาปไปที่ประตู แล้วเปิดประตูบอสด้วยกุญแจ
		setStatus("Saber เควส: ไปที่ประตูบอส")
		equipByName("key")
		visit(Config.SaberDoorPos, 0.5)
		local door = mapFind("Door", "Jungle") or mapFind("Final", "Jungle")
		if door then interact(door, 1.2) end
		local final = mapFind("Final", "Jungle")
		if final and final ~= door then interact(final, 0.8) end
		SQ.step = 9

	else
		-- ตรวจผล: ถ้าประตูยังไม่เปิด ลองวนทำใหม่อีก 2 รอบ
		SQ.rounds += 1
		if SQ.rounds <= 2 then
			SQ.step = 1
			SQ.tries = 0
		else
			setStatus("Saber เควสไม่ผ่าน: กดปุ่ม 'Dump เควส Saber' แล้วส่งไฟล์ให้ผู้พัฒนา")
			task.wait(3)
		end
	end
	State.HoldPosition = nil
	return false
end

-- เขียนข้อมูลของที่เกี่ยวข้องกับเควสลงไฟล์ (ส่งกลับมาให้แก้ขั้นตอนได้ตรงจุด)
local function saberDump()
	local lines: { string } = {}
	local function add(s: string) table.insert(lines, s) end
	add("== Saber dump ==")
	add("ShanksPuzzleComplete=" .. tostring(LocalPlayer:GetAttribute("ShanksPuzzleComplete")) .. " KilledSaberExpert=" .. tostring(LocalPlayer:GetAttribute("KilledSaberExpert")))
	add("door(Jungle.Final.Invis open)=" .. tostring(saberDoorOpen()))
	for _, holder in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
		if holder then
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") then add("tool: " .. t.Name) end
			end
		end
	end
	for _, p in ipairs({ Config.SaberRiddle1Pos, Config.SaberRiddle2Pos, Config.SaberBurnPos, Config.SaberIcePos, Config.SaberDoorPos }) do
		streamTo(p)
		task.wait(0.4)
	end
	local keys = { "plate", "torch", "burn", "fire", "cup", "riddle", "light", "final", "invis", "door", "icicle", "drop", "water" }
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in ipairs(map:GetDescendants()) do
			local n = d.Name:lower()
			local hit = false
			for _, k in ipairs(keys) do if n:find(k, 1, true) then hit = true break end end
			if hit and (d:IsA("Model") or d:IsA("BasePart") or d:IsA("Tool")) then
				local pos = ""
				pcall(function()
					local pv = d:IsA("Model") and d:GetPivot().Position or (d :: BasePart).Position
					pos = ("(%.1f, %.1f, %.1f)"):format(pv.X, pv.Y, pv.Z)
				end)
				local extra = {}
				for _, c in ipairs(d:GetDescendants()) do
					if c:IsA("ProximityPrompt") or c:IsA("ClickDetector") or c:IsA("TouchTransmitter") then
						table.insert(extra, c.ClassName .. "@" .. c.Parent.Name)
					end
				end
				local tr = d:IsA("BasePart") and (" T=" .. tostring((d :: BasePart).Transparency) .. " CC=" .. tostring((d :: BasePart).CanCollide)) or ""
				add(("%s [%s] %s%s %s"):format(d:GetFullName(), d.ClassName, pos, tr, table.concat(extra, ",")))
			end
		end
	end
	local text = table.concat(lines, "\n")
	pcall(function()
		if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
		if writefile then writefile(SAVE_DIR .. "/saber_dump.txt", text) end
	end)
	print(text)
	return #lines
end

--------------------------------------------------------------------
-- Auto Candy: ฟามมอนทุกตัวที่เกิดอยู่ในเกม (ใกล้สุดก่อน) ไม่รับเควส
--------------------------------------------------------------------
local function enemyLevelOf(e: Model): number
	local sp = e:GetAttribute("SpawnPartName")
	if typeof(sp) == "string" then
		local n = tonumber(sp:match("%[Lv%.?%s*(%d+)%]"))
		if n then return n end
	end
	local l = e:GetAttribute("Level")
	return typeof(l) == "number" and l or 1
end

local candyTarget: Model? = nil
local function pickCandyEnemy(): Model?
	local _, hrp = getChar()
	if not hrp or not Enemies then return nil end
	if candyTarget and candyTarget.Parent then
		local h = candyTarget:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 then return candyTarget end
	end
	local lv = getLevel()
	local best: Model? = nil
	local bestD = math.huge
	for _, e in ipairs(Enemies:GetChildren()) do
		if e:IsA("Model") then
			local eh = e:FindFirstChildOfClass("Humanoid")
			local er = e:FindFirstChild("HumanoidRootPart")
			if eh and er and eh.Health > 0 and er:IsA("BasePart") then
				local isBoss = e:GetAttribute("IsBoss") == true
				if (Config.CandyAllowBosses or not isBoss) and enemyLevelOf(e) <= lv + Config.CandyMaxOver then
					local d = (er.Position - hrp.Position).Magnitude
					if d < bestD then bestD = d best = e end
				end
			end
		end
	end
	candyTarget = best
	return best
end

--------------------------------------------------------------------
-- PvP: ตรวจว่าใครเปิด PvP / เลือกเป้า / ESP / ล็อคเป้า / วิ่งไว
--------------------------------------------------------------------
local safeCache: { BasePart } = {}
local safeAt = 0
local function inSafeZone(pos: Vector3): boolean
	if os.clock() - safeAt > 5 then
		safeAt = os.clock()
		safeCache = {}
		local sz = workspace:FindFirstChild("SafeZones")
		if sz then
			for _, d in ipairs(sz:GetDescendants()) do
				if d:IsA("BasePart") then table.insert(safeCache, d) end
			end
		end
	end
	for _, p in ipairs(safeCache) do
		if p:IsA("Part") and p.Shape == Enum.PartType.Ball then
			if (pos - p.Position).Magnitude <= p.Size.X / 2 then return true end
		else
			local rel = p.CFrame:PointToObjectSpace(pos)
			local h = p.Size / 2
			if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y + 30 and math.abs(rel.Z) <= h.Z then return true end
		end
	end
	return false
end

-- คืน (เปิด PvP อยู่ไหม, มั่นใจแค่ไหน) มั่นใจ = เจอ attribute ที่บอก PvP จริง
local function pvpState(plr: Player): (boolean, boolean)
	local ch = plr.Character
	if not ch then return false, false end
	for _, holder in ipairs({ plr :: Instance, ch :: Instance }) do
		for name, val in pairs(holder:GetAttributes()) do
			local ln = name:lower()
			if ln:find("pvp", 1, true) and typeof(val) == "boolean" then
				if ln:find("disable", 1, true) or ln:find("off", 1, true) then return not val, true end
				return val, true
			end
		end
	end
	if plr:GetAttribute("RespawnProtected") == true then return false, true end
	if ch:FindFirstChildOfClass("ForceField") then return false, true end
	local hrp = ch:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") and inSafeZone(hrp.Position) then return false, false end
	return true, false -- ตรวจจริงไม่ได้: ถือว่าเปิดถ้าไม่ได้อยู่ใน safezone
end

local function validPlayerTarget(plr: Player): boolean
	if plr == LocalPlayer then return false end
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hum.Health > 0) then return false end
	return (pvpState(plr))
end

local pvpCurrent: Player? = nil
local pvpSince = 0
local function pvpPickTarget(): Player?
	if pvpCurrent and validPlayerTarget(pvpCurrent) and os.clock() - pvpSince < Config.PvPSwitch then
		return pvpCurrent
	end
	local _, myHrp = getChar()
	if not myHrp then return nil end
	local sure: { { P: Player, D: number } } = {}
	local guess: { { P: Player, D: number } } = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if validPlayerTarget(p) then
			local _, certain = pvpState(p)
			local hrp = (p.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
			local entry = { P = p, D = (hrp.Position - myHrp.Position).Magnitude }
			table.insert(certain and sure or guess, entry)
		end
	end
	local pool = #sure > 0 and sure or guess -- ตรวจเจอว่าเปิด PvP ก่อน ถ้าไม่เจอใช้ "ไม่ได้อยู่ใน safezone"
	table.sort(pool, function(a, b) return a.D < b.D end)
	local pick: Player? = nil
	for _, e in ipairs(pool) do
		if e.P ~= pvpCurrent then pick = e.P break end
	end
	pick = pick or (pool[1] and pool[1].P)
	pvpCurrent = pick
	pvpSince = os.clock()
	return pick
end

-- ESP
local espGui = Instance.new("Folder")
espGui.Name = "KM_ESP"
pcall(function() espGui.Parent = (gethui and gethui()) or CoreGui end)
if not espGui.Parent then espGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
local espObjs: { [Player]: { HL: Highlight, BB: BillboardGui, Lbl: TextLabel } } = {}

local function espRemove(p: Player)
	local o = espObjs[p]
	if o then
		pcall(function() o.HL:Destroy() end)
		pcall(function() o.BB:Destroy() end)
		espObjs[p] = nil
	end
end

local function plrLevel(p: Player): number?
	local a = p:GetAttribute("Level")
	if typeof(a) == "number" then return a end
	local o = p:FindFirstChild("Level")
	if o and o:IsA("ValueBase") then return (o :: any).Value end
	local d = p:FindFirstChild("Data")
	o = d and d:FindFirstChild("Level")
	if o and o:IsA("ValueBase") then return (o :: any).Value end
	local ls = p:FindFirstChild("leaderstats")
	o = ls and ls:FindFirstChild("Level")
	if o and o:IsA("ValueBase") then return (o :: any).Value end
	local ca = p.Character and p.Character:GetAttribute("Level")
	if typeof(ca) == "number" then return ca end
	return nil
end

local function espUpdate()
	local _, myHrp = getChar()
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local ch = p.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if State.ESP and ch and hrp and hum then
				local o = espObjs[p]
				if not o or o.HL.Adornee ~= ch then
					espRemove(p)
					local hl = Instance.new("Highlight")
					hl.Adornee = ch
					hl.FillTransparency = 0.75
					hl.OutlineTransparency = 0
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Parent = espGui
					local bb = Instance.new("BillboardGui")
					bb.Adornee = hrp
					bb.AlwaysOnTop = true
					bb.Size = UDim2.fromOffset(210, 34)
					bb.StudsOffset = Vector3.new(0, 3.5, 0)
					bb.Parent = espGui
					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 1
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 13
					lbl.TextStrokeTransparency = 0.4
					lbl.TextColor3 = Color3.new(1, 1, 1)
					lbl.Parent = bb
					o = { HL = hl, BB = bb, Lbl = lbl }
					espObjs[p] = o
				end
				local on = (pvpState(p))
				local col = on and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(80, 255, 140)
				o.HL.FillColor = col
				o.HL.OutlineColor = col
				local dist = myHrp and math.floor((hrp.Position - myHrp.Position).Magnitude) or 0
				local lv = plrLevel(p)
				o.Lbl.Text = ("%s%s [%dm]\nHP %d%s"):format(lv and ("[Lv." .. tostring(lv) .. "] ") or "", p.DisplayName, dist, math.floor(hum.Health), on and " PVP" or "")
				o.Lbl.TextColor3 = col
			else
				espRemove(p)
			end
		else
			espRemove(p)
		end
	end
end

task.spawn(function()
	while alive do
		pcall(espUpdate)
		task.wait(0.2)
	end
end)
table.insert(connections, Players.PlayerRemoving:Connect(function(p) espRemove(p) end))

-- ล็อคเป้า (กล้อง + เมาส์สำหรับสกิล)
local aimPartCache: BasePart? = nil
local autoAimPart: BasePart? = nil -- ตอนออโต้สกิล: ให้เมาส์ชี้ไปที่มอน
local function aimPick(): BasePart?
	local _, myHrp = getChar()
	if not myHrp then return nil end
	local best: BasePart? = nil
	local bestD = math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local ch = p.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local part = ch and (ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("Head")) :: BasePart?
			if hum and hum.Health > 0 and part then
				local d = (part.Position - myHrp.Position).Magnitude
				if d <= Config.AimRange and d < bestD then bestD = d best = part end -- ล็อกคนที่ใกล้ที่สุดในระยะ
			end
		end
	end
	return best
end

table.insert(connections, RunService.RenderStepped:Connect(function()
	if not State.AimLock then
		aimPartCache = nil
		return
	end
	local cam = workspace.CurrentCamera
	local part = aimPick()
	aimPartCache = part
	if cam and part then
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position)
	end
end))

pcall(function()
	if hookmetamethod and newcclosure and checkcaller then
		local mouse = LocalPlayer:GetMouse()
		local old: any
		old = hookmetamethod(game, "__index", newcclosure(function(self: any, key: any)
			local tgt: BasePart? = (State.AimLock and aimPartCache) or autoAimPart or (X.aimWanted() and X.aimPartLive or nil)
			if alive and tgt and self == mouse and not checkcaller() then
				if key == "Hit" then return CFrame.new((tgt :: BasePart).Position) end
				if key == "Target" then return tgt end
			end
			return old(self, key)
		end))
	end
end)

-- วิ่งไว: ตั้ง WalkSpeed ทุกเฟรม + ถ้าเกมรีเซ็ตกลับ (WalkSpeed ไม่ค้าง) จะดันตำแหน่งเสริมให้ตามทิศที่เดิน
local speedWasOn = false
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	local _, hrp, hum = getChar()
	if not hum or not hrp then return end
	if State.SpeedRun then
		speedWasOn = true
		local cur = hum.WalkSpeed
		local reverted = cur < Config.RunSpeed - 0.5
		if reverted then
			hum.WalkSpeed = Config.RunSpeed
			local md = hum.MoveDirection
			if md.Magnitude > 0.1 then
				local extra = math.max(0, Config.RunSpeed - cur)
				hrp.CFrame = hrp.CFrame + md.Unit * extra * dt
			end
		end
	elseif speedWasOn then
		speedWasOn = false
		hum.WalkSpeed = 16
	end
end))

--------------------------------------------------------------------
-- Skill No Cooldown (ทดลอง / เดาจาก remote ที่เห็นใน Cobalt)
-- หลักการ: ดักจับ FireServer ของ SkillState / Remote ตอนที่คุณกดสกิลเองตามปกติ (HoldStart -> ActionStart -> update ...)
-- แล้วยิงชุดเดิมซ้ำถี่ๆ ขณะกดปุ่มค้าง + ล้าง SkillBusy/UsingSkill ฝั่งเรา
-- ถ้าเซิร์ฟเวอร์เช็คคูลดาวน์เอง อาจไม่ได้ผล: ปุ่ม "เซฟบันทึกสกิล" จะเขียนไฟล์ให้ส่งมาดู
--------------------------------------------------------------------
-- จากล็อกจริงของเกม: SkillState(HoldStart,key,0) -> [Remote(key,true,dir,pos)] -> SkillState(ActionStart,key,เวลาสกิล)
--   -> [Remote(key,false,dir,pos)] -> SkillState(HoldEnd,key,0) -> SkillState(ActionEnd,key,0)
-- Remote(key, ...) มีเฉพาะสกิลที่ "เล็ง" (key อยู่ arg แรก) / SkillState key อยู่ arg ที่สอง
local skillState: Instance? = nil
local skillRemote: Instance? = nil
local skillAim: { [string]: boolean } = {}   -- สกิลไหนมี Remote เล็ง
local skillDur: { [string]: number } = {}    -- เวลาสกิลที่เกมส่งมา (ActionStart arg3)
local skillLog: { string } = {}
local skillHeld: { [string]: boolean } = {}
local SKILL_NAMES = { Z = true, X = true, C = true, V = true, F = true }

local function fmtArg(v: any): string
	local t = typeof(v)
	if t == "Vector3" then return ("V3(%.2f,%.2f,%.2f)"):format(v.X, v.Y, v.Z) end
	if t == "CFrame" then return "CFrame" end
	return tostring(v)
end

pcall(function()
	if hookmetamethod and newcclosure and getnamecallmethod and checkcaller then
		local old: any
		old = hookmetamethod(game, "__namecall", newcclosure(function(self: any, ...)
			local m = getnamecallmethod()
			if alive and (m == "FireServer" or m == "InvokeServer") and not checkcaller() and typeof(self) == "Instance" then
				local nm = (self :: Instance).Name
				if X.logAll and #X.allLog < 800 then
					local packed0 = table.pack(...)
					pcall(function()
						local parts0 = {}
						for i = 1, packed0.n do table.insert(parts0, fmtArg(packed0[i])) end
						table.insert(X.allLog, (self :: Instance):GetFullName() .. ":" .. m .. "(" .. table.concat(parts0, ", ") .. ")")
					end)
				end
				if m == "FireServer" and (nm == "SkillState" or nm == "Remote") then
					local packed = table.pack(...)
					pcall(function()
						if nm == "SkillState" then
							skillState = self
							local a1 = packed[1]
							local k = tostring(packed[2])
							if a1 == "ActionStart" and typeof(packed[3]) == "number" then skillDur[k] = packed[3] end
							if a1 == "HoldStart" then
								skillHeld[k] = true
								X.faceUntil = os.clock() + 0.7
							elseif a1 == "HoldEnd" or a1 == "ActionEnd" then
								skillHeld[k] = false
							end
							-- No Cooldown: หลังเรากดสกิล ให้ยิงสกิลเดิมซ้ำอีกรอบ (ตามที่เรากดจริง)
							if a1 == "ActionStart" and State.NoCooldown then
								task.spawn(function()
									for _ = 1, Config.NoCdRepeat do
										task.wait(0.1)
										X.castHeld(k)
									end
								end)
							end
						else
							skillRemote = self
							local k = tostring(packed[1])
							if SKILL_NAMES[k] then skillAim[k] = true end
						end
						if #skillLog < 300 then
							local parts = {}
							for i = 1, packed.n do table.insert(parts, fmtArg(packed[i])) end
							table.insert(skillLog, nm .. "(" .. table.concat(parts, ", ") .. ")")
						end
					end)
					if nm == "Remote" and X.aimWanted() then
						local ok2, newArgs = pcall(X.retarget, packed)
						if ok2 and newArgs then
							return old(self, table.unpack(newArgs, 1, newArgs.n))
						end
					end
				end
			end
			return old(self, ...)
		end))
	end
end)

local SKILL_KEYS = { [Enum.KeyCode.Z] = "Z", [Enum.KeyCode.X] = "X", [Enum.KeyCode.C] = "C", [Enum.KeyCode.V] = "V", [Enum.KeyCode.F] = "F" }
table.insert(connections, UserInputService.InputBegan:Connect(function(input, gp)
	local k = SKILL_KEYS[input.KeyCode]
	if k and not gp then skillHeld[k] = true end
end))
table.insert(connections, UserInputService.InputEnded:Connect(function(input)
	local k = SKILL_KEYS[input.KeyCode]
	if k then skillHeld[k] = false end
end))

-- ยิงชุดสกิลทาง remote (No Cooldown) : ทิศ/ตำแหน่งชี้ไปที่ aimAt (ถ้าไม่ระบุใช้เมาส์)
local function castSkill(key: string, aimAt: Vector3?)
	local st: any = skillState or (Remotes and Remotes:FindFirstChild("SkillState"))
	if not st then return end
	local _, hrp = getChar()
	local rm: any = skillRemote
	pcall(function()
		local origin = hrp and hrp.Position or Vector3.zero
		local target = aimAt or LocalPlayer:GetMouse().Hit.Position
		local dir = (target - origin)
		dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(0, 0, -1)
		local dur = Config.SkillKeepGameDuration and (skillDur[key] or 0.25) or Config.SkillDuration
		st:FireServer("HoldStart", key, 0)
		if rm and skillAim[key] then rm:FireServer(key, true, dir, origin) end
		st:FireServer("ActionStart", key, dur)
		if rm and skillAim[key] then rm:FireServer(key, false, dir, origin) end
		st:FireServer("HoldEnd", key, 0)
		st:FireServer("ActionEnd", key, 0)
	end)
end

-- กดปุ่มสกิลจริง (เกมจะส่ง remote เองให้ครบถูกต้อง) ผ่าน VirtualInputManager
local VIM: any = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)
local function pressKey(key: string)
	local kc = (Enum.KeyCode :: any)[key]
	if not (VIM and kc) then return end
	pcall(function() VIM:SendKeyEvent(true, kc, false, game) end)
	task.wait(Config.SkillHold)
	pcall(function() VIM:SendKeyEvent(false, kc, false, game) end)
end

local SKILL_ORDER = { "Z", "X", "C", "V", "F" }
task.spawn(function()
	local idx = 0
	while alive do
		local waitT = Config.SkillSpamInterval
		if State.NoCooldown then
			local ch = LocalPlayer.Character
			if ch then
				for _, t in ipairs(ch:GetChildren()) do
					if t:IsA("Tool") then
						if t:GetAttribute("SkillBusy") == true then t:SetAttribute("SkillBusy", false) end
						if t:GetAttribute("UsingSkill") == true then t:SetAttribute("UsingSkill", false) end
					end
				end
			end
			for k, held in pairs(skillHeld) do
				if held then X.castHeld(k) end
			end
		end
		if State.Enabled then
			if State.AutoSkill then
				pcall(X.autoSkillStep, false)
				waitT = math.max(waitT, Config.AutoSkillInterval)
			elseif State.NoCooldown and not X.primed and (State.AutoFarm or State.AutoSaber or State.AutoCandy or State.PvPHunt) then
				pcall(X.autoSkillStep, true) -- ใช้สกิลเองก่อน 1 รอบ (เริ่มฟาร์ม/เกิดใหม่) ก่อนระบบ No Cooldown ทำงาน
				waitT = math.max(waitT, 0.5)
			end
		end
		task.wait(waitT)
	end
end)

local function saveSkillLog(): string
	local txt = table.concat(skillLog, "\n")
	pcall(function()
		if writefile then
			if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
			writefile(SAVE_DIR .. "/skill_log.txt", txt)
		end
	end)
	return ("บันทึก %d บรรทัด -> %s/skill_log.txt"):format(#skillLog, SAVE_DIR)
end

--------------------------------------------------------------------
-- ลดแลค: ตอนรัน (เบา) / Boot Ultra FPS (ภาพกาก ขาวดำ) / ปิดเรนเดอร์
--------------------------------------------------------------------
local function isEnemyDesc(i: Instance): boolean
	return Enemies ~= nil and i:IsDescendantOf(Enemies)
end

local function applyLowLag()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level05 end)
	pcall(function()
		local L = game:GetService("Lighting")
		L.GlobalShadows = false
		for _, e in ipairs(L:GetChildren()) do
			if e:IsA("BlurEffect") or e:IsA("BloomEffect") or e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") then
				e:Destroy()
			end
		end
	end)
end

local popupConns: { RBXScriptConnection } = {}
local function hidePopupLabel(d: Instance)
	if d:IsA("TextLabel") or d:IsA("TextButton") then
		local t = d.Text:lower()
		local n = d.Name:lower()
		local isLevelUp = t:find("level up", 1, true) or t:find("levelup", 1, true) or n:find("levelup", 1, true)
		local isGain = t:match("^%s*%+%s*[%d,%.]+%s*e?xp") or t:match("^%s*%+%s*[%d,%.]+%s*xp") or n:find("expgain", 1, true) or n:find("xpgain", 1, true)
		if isLevelUp or isGain then
			d.Visible = false
		end
	end
end

local ultraOn = false
local function applyUltraFps()
	if ultraOn then return end
	ultraOn = true
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	pcall(function()
		local L = game:GetService("Lighting")
		L.GlobalShadows = false
		L.FogEnd = 9e9
		L.Brightness = 2
		for _, e in ipairs(L:GetChildren()) do
			if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") then e:Destroy() end
		end
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Saturation = -1 -- ขาวดำ
		cc.Parent = L
	end)
	pcall(function()
		local T = workspace.Terrain
		T.WaterWaveSize = 0
		T.WaterWaveSpeed = 0
		T.WaterReflectance = 0
		T.Decoration = false
	end)

	local function simplify(d: Instance)
		if d == anchorPart or d == waterPart then return end
		if isEnemyDesc(d) then return end
		if LocalPlayer.Character and d:IsDescendantOf(LocalPlayer.Character) then return end
		if d:IsA("BasePart") then
			if d.Name ~= "WaterShield" then
				d.Material = Enum.Material.SmoothPlastic
				d.Color = Color3.fromRGB(128, 128, 128)
				d.CastShadow = false
				if d:IsA("MeshPart") then pcall(function() d.TextureID = "" end) end
			end
		elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Explosion") then
			d:Destroy()
		elseif d:IsA("PointLight") or d:IsA("SpotLight") or d:IsA("SurfaceLight") then
			d.Enabled = false
		elseif d:IsA("SpecialMesh") then
			pcall(function() d.TextureId = "" end)
		elseif d:IsA("BillboardGui") and d.Name:lower():find("damage", 1, true) then
			d:Destroy()
		end
	end

	-- ผู้เล่นอื่น: ซ่อนโมเดล (เก็บ Humanoid/HRP ไว้ให้ ESP/ล็อคเป้ายังใช้ได้)
	local function hidePlayerChar(ch: Model)
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") then d.Transparency = 1
			elseif d:IsA("Accessory") or d:IsA("Decal") or d:IsA("ShirtGraphic") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ParticleEmitter") then d:Destroy() end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			if p.Character then pcall(hidePlayerChar, p.Character) end
			table.insert(connections, p.CharacterAdded:Connect(function(c) task.wait(1) pcall(hidePlayerChar, c) end))
		end
	end
	table.insert(connections, Players.PlayerAdded:Connect(function(p)
		table.insert(connections, p.CharacterAdded:Connect(function(c) task.wait(1) pcall(hidePlayerChar, c) end))
	end))

	task.spawn(function()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			pcall(simplify, d)
			n += 1
			if n % 400 == 0 then task.wait() end
		end
	end)
	table.insert(connections, workspace.DescendantAdded:Connect(function(d) pcall(simplify, d) end))

	-- ซ่อนข้อความเลเวลอัพ / +EXP บนจอ (ไม่แตะหลอด EXP)
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if pg then
		for _, d in ipairs(pg:GetDescendants()) do pcall(hidePopupLabel, d) end
		table.insert(connections, pg.DescendantAdded:Connect(function(d)
			task.defer(function() pcall(hidePopupLabel, d) end)
			if d:IsA("TextLabel") then
				d:GetPropertyChangedSignal("Text"):Connect(function() pcall(hidePopupLabel, d) end)
			end
		end))
	end
end

local function setNoRender(on: boolean)
	pcall(function() RunService:Set3dRenderingEnabled(not on) end)
end

local function kenBuy(): boolean
	local ev: any = Remotes and Remotes:FindFirstChild("COMMMMMM")
	if not ev then return false end
	local ok = pcall(function() ev:InvokeServer("KenTalk", "Start") end)
	return ok
end

local function farmActive(): boolean
	return State.AutoFarm or State.AutoSaber or State.AutoCandy or State.PvPHunt
end

local function priorityLoop()
	while alive do
		if State.Enabled then
			local ok, err = pcall(function()
				local _, hrp = getChar()
				if not hrp then
					setEnemyRef(nil)
					setStatus("รอตัวละคร...")
					return
				end

				if State.AutoFruit then
					local fruit = findDroppedFruit()
					if fruit then
						setEnemyRef(nil)
						collectFruit(fruit)
						return
					end
				end

				if State.AutoSaber and LocalPlayer:GetAttribute("KilledSaberExpert") == true then
					State.AutoSaber = false
					setStatus("Auto Saber: ได้ Saber แล้ว (ปิดโหมดนี้ให้)")
				end

				if State.AutoSaber then
					if not saberStep() then
						setEnemyRef(nil)
						return
					end
					if saberDoorOpen() ~= true then
						setEnemyRef(nil)
						setStatus("Auto Saber: ประตูยังไม่ล่องหน -> ไม่ไปตีบอส")
						return
					end
					local boss = findAliveEnemy(Config.SaberBossName)
					if not boss then
						setStatus("Auto Saber: ไปหา " .. Config.SaberBossName)
						pcall(function() LocalPlayer:RequestStreamAroundAsync(Config.SaberBossSpawn, 3) end)
						local targetPos = Config.SaberBossSpawn + Vector3.new(0, 25, 0)
						hrp.CFrame = CFrame.new(targetPos)
						State.HoldPosition = targetPos
						task.wait(0.35)
						boss = findAliveEnemy(Config.SaberBossName)
					end
					if boss then
						setEnemyRef(boss)
						setStatus("Auto Saber: ตี " .. Config.SaberBossName)
						return
					end
					setStatus("Auto Saber: บอสยังไม่เกิด")
				end

				if State.AutoBoss and State.BossSelect ~= "" then
					local ent = X.bossEntry(State.BossSelect)
					if ent then
						local bm: Mob = ent.Mob
						local doorBlocked = (bm.Name == Config.SaberBossName and saberDoorOpen() ~= true)
						local boss = (not doorBlocked) and findAliveEnemy(bm.Name) or nil
						if boss then
							if ent.Island and State.BossQuest then
								State.BossQuestNow = true
								ensureQuestForTarget(bm, ent.Island :: Island)
								State.BossQuestNow = false
							end
							setEnemyRef(boss)
							setStatus(("ตีบอสที่เลือก: %s"):format(bm.Name))
							return
						end
						setStatus(doorBlocked and "บอสที่เลือก: ประตู Saber ยังไม่เปิด" or ("รอบอส " .. bm.Name .. " เกิด (ฟามอย่างอื่นไปก่อน)"))
					end
				end

				if State.PvPHunt then
					local plr = pvpPickTarget()
					if plr and plr.Character then
						setEnemyRef(plr.Character)
						setStatus("PvP: ล่า " .. plr.DisplayName)
						return
					end
					setStatus("PvP: ไม่มีเป้าหมาย (ทุกคนอยู่ safezone) -> ฟามต่อ")
				end

				if State.AutoCandy then
					local e = pickCandyEnemy()
					if e then
						setEnemyRef(e)
						setStatus(("Candy: ตี %s"):format(tostring(e:GetAttribute("SpawnName") or e.Name)))
					else
						setEnemyRef(nil)
						setStatus("Candy: รอมอนเกิด...")
					end
					return
				end

				if not State.AutoFarm then
					setEnemyRef(nil)
					setStatus("เปิดระบบหลัก (ปิดฟามเลเวล)")
					return
				end

				local mob, isl, mode = pickTarget()
				if not mob or not isl then
					setEnemyRef(nil)
					setStatus("ไม่พบเป้าหมาย")
					return
				end
				State.Target = mob
				State.TargetIsland = isl

				ensureQuestForTarget(mob, isl)

				local primary = findAliveEnemy(mob.Name)
				if primary then
					setEnemyRef(primary)
					missingSince[mob.Name] = nil
					local tag = mode == "BOSS" and "ล่าบอส" or "ฟามหลัก"
					setStatus(("%s %s Lv.%d [%s #%d]"):format(tag, mob.Name, mob.Level, tostring(isl.Quest or "ไม่มีเควส"), mob.Number))
				else
					local since = missingSince[mob.Name]
					if not since then
						missingSince[mob.Name] = os.clock()
						since = os.clock()
						pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
						local spawnWaitPos = mob.Spawn + Vector3.new(0, 20, 0)
						hrp.CFrame = CFrame.new(spawnWaitPos)
						State.HoldPosition = spawnWaitPos
					end

					local sec = findSecondary(mob.Spawn, getLevel(), mob.Name, mob.Level)
					if sec then
						setEnemyRef(sec)
						setStatus(("รอมอนหลัก %s | ตีมอนใกล้ %s"):format(mob.Name, tostring(sec:GetAttribute("SpawnName"))))
					else
						setEnemyRef(nil)
						setStatus(("รอ %s เกิด... (ไม่สลับไปมอนอื่น)"):format(mob.Name))
						-- ทุก 15 วินาที ขอให้เกมโหลดจุดเกิดใหม่ + กลับไปยืนที่จุดเกิด (เผื่อโดนลากไป/มอนยังไม่โหลด)
						if os.clock() - (waitPing[mob.Name] or since) > 15 then
							waitPing[mob.Name] = os.clock()
							pcall(function() LocalPlayer:RequestStreamAroundAsync(mob.Spawn, 3) end)
							local spawnWaitPos = mob.Spawn + Vector3.new(0, 20, 0)
							hrp.CFrame = CFrame.new(spawnWaitPos)
							State.HoldPosition = spawnWaitPos
						end
						if os.clock() - since > Config.MissingTimeout then
							Blacklist[mob.Name] = os.clock() + Config.BlacklistTime
							missingSince[mob.Name] = nil
							State.Target = nil
							State.TargetIsland = nil
						end
					end
				end
			end)
			if not ok then warn("[AutoFarm:priority]", err) end
		else
			setEnemyRef(nil)
			State.HoldPosition = nil
		end
		task.wait(Config.FruitScanDelay)
	end
end

-- M1 แบบเกมอัพเดทใหม่: tool.RemoteEvent:FireServer("CM1"/"FM1"/"SM1", 1)  (หมัด / ผล / ดาบ)
-- ปืน = tool.Remote:FireServer("Fire", ตำแหน่งเป้า)  ชื่อรีโมทตามอาวุธที่ถืออยู่จริง ผลไหนไม่มี RemoteEvent = ไม่มี M1 ก็ข้าม
local function m1Info(tool: Tool): (RemoteEvent?, string?)
	local c = tostring(tool:GetAttribute("ToolCategory") or tool.ToolTip or "")
	if c == "Gun" then
		local r = tool:FindFirstChild("Remote")
		if r and r:IsA("RemoteEvent") then return r, "Fire" end
		return nil, nil
	end
	local prefix: string? = nil
	if c == "Melee" or tool.Name == "Combat" then prefix = "CM1"
	elseif c == "Blox Fruit" then prefix = "FM1"
	elseif c == "Sword" then prefix = "SM1" end
	local r = tool:FindFirstChild("RemoteEvent")
	if prefix and r and r:IsA("RemoteEvent") then return r, prefix end
	local old = tool:FindFirstChild("M1Remote")
	if old and old:IsA("RemoteEvent") then return old, "OLD" end -- ทางสำรองสำหรับอาวุธที่ยังใช้ระบบเก่า
	return nil, nil
end

local function heldM1(ch: Model): (Tool?, RemoteEvent?, string?)
	for _, item in ipairs(ch:GetChildren()) do
		if item:IsA("Tool") then
			local r, p = m1Info(item)
			if r and p then return item, r, p end
		end
	end
	return nil, nil, nil
end

local function attackLoop()
	local lastEquip = 0
	while alive do
		local spd = Config.SpeedTable[math.clamp(Config.Burst, 1, #Config.SpeedTable)]
		if State.Enabled and farmActive() and not State.FruitBusy and not X.skillBusy then
			local ok, err = pcall(function()
				local enemy = currentEnemy
				if not enemy or not enemy.Parent then return end
				local eh = enemy:FindFirstChildOfClass("Humanoid")
				if not eh or eh.Health <= 0 then return end
				local ch, ahrp, hum = getChar()
				if not ch or not hum or not ahrp then return end
				local aer = enemy:FindFirstChild("HumanoidRootPart")
				if not aer or not aer:IsA("BasePart") or (ahrp.Position - aer.Position).Magnitude > 30 then return end

				local held, m1, prefix = heldM1(ch)
				local want = State.SelectedTool ~= "" and State.SelectedTool or nil
				if not held or (want and held.Name ~= want) then
					if os.clock() - lastEquip > 0.3 then
						lastEquip = os.clock()
						local tool = nil
						if want then
							local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
							tool = (bp and bp:FindFirstChild(want)) or ch:FindFirstChild(want)
						end
						tool = tool or getAttackTool()
						if tool and tool:IsA("Tool") and tool.Parent ~= ch then
							selfEquip = true
							hum:EquipTool(tool)
							selfEquip = false
						end
					end
				end
				if not m1 or not prefix then return end
				local epos = aer.Position
				for _ = 1, spd.n do
					if prefix == "Fire" then
						m1:FireServer("Fire", epos)
					elseif prefix == "OLD" then
						m1:FireServer(1)
					else
						m1:FireServer(prefix, 1)
					end
				end
			end)
			selfEquip = false
			if not ok then warn("[AutoFarm:attack]", err) end
		end
		task.wait(spd.wait + Config.AttackDelay)
	end
end

--------------------------------------------------------------------
-- Auto Accessories (ใส่ของตกแต่ง Tool ที่ ToolCategory=Accessory) / Auto Chest (วาปเก็บหีบ)
--------------------------------------------------------------------
local function accessoryTools(): { Tool }
	local out: { Tool } = {}
	local function scan(h: Instance?)
		if not h then return end
		for _, t in ipairs(h:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("ToolCategory") == "Accessory" then table.insert(out, t) end
		end
	end
	scan(LocalPlayer:FindFirstChildOfClass("Backpack"))
	scan(LocalPlayer.Character)
	return out
end

-- ใส่ของตกแต่ง: ยิง Remote ของ Tool นั้นตรงๆ  (Backpack["ชื่อของ"].Remote:FireServer()) ตามชื่อของที่มีในตัว
task.spawn(function()
	local lastFire = 0
	local fails = 0
	while alive do
		if State.AutoAccessory and State.Enabled then
			pcall(function()
				local ch = LocalPlayer.Character
				local pick: Tool? = nil
				for _, t in ipairs(accessoryTools()) do
					if State.AccessoryChoice == "" or t.Name == State.AccessoryChoice then pick = t break end
				end
				if not pick then return end
				local cur = LocalPlayer:FindFirstChild("CurrentAccessory", true)
				local worn = (cur and cur:IsA("StringValue")) and (cur :: StringValue).Value or ""
				local onBody = ch and ch:FindFirstChild(pick.Name)
				if worn == pick.Name or (onBody and onBody:IsA("Accessory")) then
					fails = 0
					return
				end
				if os.clock() - lastFire < (fails >= 2 and 60 or 2.5) then return end
				lastFire = os.clock()
				local rm = pick:FindFirstChild("Remote")
				if rm and rm:IsA("RemoteEvent") then
					rm:FireServer()
					fails += 1
				end
			end)
		end
		task.wait(1)
	end
end)

local function isChestName(n: string): boolean
	return n:match("^Chest%d*$") ~= nil
end

local function loadedChests(): { Instance }
	local out: { Instance } = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model")) and isChestName(d.Name) and d.Parent and d.Parent.Name ~= "Chest" then
			table.insert(out, d)
		end
	end
	return out
end

task.spawn(function()
	while alive do
		if State.AutoChest and State.Enabled then
			pcall(function()
				local got = 0
				local function sweep()
					local _, hrp = getChar()
					if not hrp then return end
					local list = loadedChests()
					table.sort(list, function(x, y)
						local px, py = targetPart(x), targetPart(y)
						if not px or not py then return false end
						return (px.Position - hrp.Position).Magnitude < (py.Position - hrp.Position).Magnitude
					end)
					for _, c in ipairs(list) do
						if not (State.AutoChest and alive and State.Enabled) then return end
						if c.Parent then
							State.FruitBusy = true
							setStatus("เก็บหีบ: " .. c.Name)
							interact(c, 0.35)
							got += 1
						end
					end
				end
				sweep()
				for _, p in ipairs(Config.ChestRoute) do
					if not (State.AutoChest and alive and State.Enabled) then break end
					State.FruitBusy = true
					setStatus("วาปไปจุดหีบ...")
					visit(p + Vector3.new(0, 6, 0), 0.8)
					sweep()
				end
			end)
			State.FruitBusy = false
			State.HoldPosition = nil
			for _ = 1, Config.ChestCycleWait do
				if not State.AutoChest or not alive then break end
				task.wait(1)
			end
		else
			task.wait(1)
		end
	end
end)


--------------------------------------------------------------------
-- v20: สกิลทุกอาวุธ (แพ็กเก็ตจริงจาก Cobalt: SkillState + Tool.Remote) / เล็งสกิลใส่ผู้เล่น / Dash / ร้านค้า / บอส / ทีม
--------------------------------------------------------------------
do
	local SKILL_CATS: { [string]: boolean } = { ["Melee"] = true, ["Blox Fruit"] = true, ["Sword"] = true, ["Gun"] = true }
	local KEYS = { "Z", "X", "C", "V", "F" }
	local reqCache: { [string]: any } = {}
	local reqTry: { [string]: number } = {}
	local lastCast: { [string]: number } = {}
	X.respawnAt = os.clock()
	local VIMd: any = nil
	pcall(function() VIMd = game:GetService("VirtualInputManager") end)

	local function cat(tool: Instance): string
		return tostring(tool:GetAttribute("ToolCategory") or (tool :: any).ToolTip or "")
	end
	local function isSkillTool(t: Instance): boolean
		if not t:IsA("Tool") then return false end
		if not SKILL_CATS[cat(t)] then return false end
		local r = t:FindFirstChild("Remote")
		return r ~= nil and r:IsA("RemoteEvent")
	end
	X.isSkillTool = isSkillTool

	-- ค่า Mastery ปัจจุบันของอาวุธ (ลูกใน Tool ชื่อ Mastery หรือ attribute ของผู้เล่น Mastery_<ชื่อ>)
	function X.mastery(tool: Tool): number
		local m = tool:FindFirstChild("Mastery")
		if m and m:IsA("ValueBase") then
			local v = tonumber((m :: any).Value)
			if v then return v end
		end
		local nm = (tool.Name:gsub("[^%w]", "_"))
		local a = LocalPlayer:GetAttribute("Mastery_" .. nm)
		return tonumber(a) or 0
	end

	-- อ่านแผงสกิลบนจอ (แถวที่มีข้อความ "Mas. 90" และ "[X]") ตอนที่ถืออาวุธนั้นอยู่
	local function parsePanel(): { [string]: number }?
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then return nil end
		local req: { [string]: number } = {}
		local found = 0
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local n = (d :: any).Text:match("^%s*Mas%.?%s*(%d+)%s*$")
				if n then
					local row: Instance? = d.Parent
					local key: string? = nil
					for _ = 1, 2 do
						if not row then break end
						for _, s in ipairs(row:GetDescendants()) do
							if s:IsA("TextLabel") or s:IsA("TextButton") then
								local k = (s :: any).Text:match("^%s*%[(%u)%]%s*$")
								if k then key = k break end
							end
						end
						if key then break end
						row = row.Parent
					end
					if key and req[key] == nil then
						req[key] = tonumber(n) :: number
						found += 1
					end
				end
			end
		end
		return found > 0 and req or nil
	end

	-- ทางสำรอง: อ่านจาก ModuleScript SkillSetup ของอาวุธ (เดารูปแบบทั่วไป)
	local function scanSetup(tool: Tool): { [string]: number }?
		local ms = tool:FindFirstChild("SkillSetup")
		if not (ms and ms:IsA("ModuleScript")) then return nil end
		local ok, data = pcall(require, ms)
		if not ok or type(data) ~= "table" then return nil end
		local out: { [string]: number } = {}
		local function walk(t: any, depth: number)
			if depth > 3 then return end
			for k, v in pairs(t) do
				if type(v) == "table" then
					if type(k) == "string" and #k == 1 and k:upper():match("[ZXCVF]") then
						for kk, vv in pairs(v) do
							if type(vv) == "number" and tostring(kk):lower():find("mast", 1, true) then out[k:upper()] = vv end
						end
					end
					walk(v, depth + 1)
				end
			end
		end
		pcall(walk, data, 0)
		return next(out) and out or nil
	end

	function X.skillReq(tool: Tool, held: boolean): any
		local c = reqCache[tool.Name]
		if c then return c end
		if os.clock() - (reqTry[tool.Name] or 0) < 15 then return nil end
		if held then
			reqTry[tool.Name] = os.clock()
			local r = parsePanel()
			if r then
				reqCache[tool.Name] = { data = r, gui = true }
				return reqCache[tool.Name]
			end
			local r2 = scanSetup(tool)
			if r2 then
				reqCache[tool.Name] = { data = r2, gui = false }
				return reqCache[tool.Name]
			end
		end
		return nil
	end

	-- สกิลของอาวุธนี้ที่ "มาสเตอรี่ถึงแล้ว" และไม่ติดคูลดาวน์ฝั่งสคริปต์
	function X.readyKeys(tool: Tool, held: boolean): { string }
		local out: { string } = {}
		local mas = X.mastery(tool)
		local req = X.skillReq(tool, held)
		local now = os.clock()
		for _, k in ipairs(KEYS) do
			if State.SkillKeys[k] then
				local ok = true
				if req then
					local need = req.data[k]
					if need ~= nil then ok = mas >= need
					elseif req.gui then ok = false end
				end
				local last = lastCast[tool.Name .. k] or 0
				if ok and (State.NoCooldown or now - last >= Config.SkillRecast) then table.insert(out, k) end
			end
		end
		return out
	end

	-- ยิงสกิลตามแพ็กเก็ตจริง
	function X.castTool(tool: Tool, key: string, pos: Vector3)
		local _, hrp = getChar()
		if not hrp then return end
		local rm = tool:FindFirstChild("Remote")
		if not (rm and rm:IsA("RemoteEvent")) then return end
		lastCast[tool.Name .. key] = os.clock()
		local origin = hrp.Position
		local delta = pos - origin
		local dir = delta.Magnitude > 0.001 and delta.Unit or Vector3.new(0, 0, -1)
		local st: any = Remotes and Remotes:FindFirstChild("SkillState")
		pcall(function()
			if cat(tool) == "Gun" then
				(rm :: RemoteEvent):FireServer(key, false, pos)
				return
			end
			local dur = Config.SkillDuration
			if st then st:FireServer("HoldStart", key, 0) end
			(rm :: RemoteEvent):FireServer(key, true, dir, origin)
			if st then st:FireServer("ActionStart", key, dur) end
			for _ = 1, 3 do (rm :: RemoteEvent):FireServer(key, "update", dir) end
			(rm :: RemoteEvent):FireServer(key, false, dir, origin)
			if st then
				st:FireServer("HoldEnd", key, 0)
				st:FireServer("ActionEnd", key, 0)
			end
		end)
	end

	function X.aimTargetPos(): Vector3?
		if not X.aimWanted() then return nil end
		local p = X.aimPartLive or aimPick()
		return p and (p :: BasePart).Position or nil
	end

	function X.aimWanted(): boolean
		return alive and (State.SkillAimPlayer == true or State.PvPHunt == true)
	end

	local function defaultAimPos(): Vector3
		local pp = X.aimTargetPos()
		if pp then return pp end
		local _, hrp = getChar()
		local e = currentEnemy
		local er = e and e.Parent and e:FindFirstChild("HumanoidRootPart") :: BasePart?
		if er and hrp and (er.Position - hrp.Position).Magnitude < 120 then return er.Position end
		local ok, p = pcall(function() return LocalPlayer:GetMouse().Hit.Position end)
		if ok and p then return p :: Vector3 end
		return hrp and (hrp.Position + hrp.CFrame.LookVector * 30) or Vector3.zero
	end

	-- No Cooldown: ยิงสกิลที่กำลังกดค้างซ้ำด้วยอาวุธที่ถืออยู่
	function X.castHeld(k: string)
		local ch = LocalPlayer.Character
		if not ch then return end
		for _, t in ipairs(ch:GetChildren()) do
			if isSkillTool(t) then
				X.castTool(t :: Tool, k, defaultAimPos())
				return
			end
		end
	end

	local function nearestMobPos(range: number): Vector3?
		local _, hrp = getChar()
		if not hrp or not Enemies then return nil end
		local best: Vector3? = nil
		local bd = range
		for _, e in ipairs(Enemies:GetChildren()) do
			local h = e:FindFirstChildOfClass("Humanoid")
			local r = e:FindFirstChild("HumanoidRootPart") :: BasePart?
			if h and r and h.Health > 0 then
				local d = (r.Position - hrp.Position).Magnitude
				if d <= bd then bd = d best = r.Position end
			end
		end
		return best
	end

	-- ออโต้สกิล: วนทุกอาวุธที่มี (หมัด/ผล/ดาบ/ปืน) ใช้เฉพาะสกิลที่มาสเตอรี่ถึง
	function X.autoSkillStep(force: boolean?)
		if X.skillBusy then return end
		if os.clock() - X.respawnAt < 2 then return end
		local ch, hrp, hum = getChar()
		if not ch or not hrp or not hum then return end

		local tpos: Vector3? = nil
		local e = currentEnemy
		local er = e and e.Parent and e:FindFirstChild("HumanoidRootPart") :: BasePart?
		if er and (er.Position - hrp.Position).Magnitude <= Config.SkillRange then tpos = er.Position end
		if not tpos and (State.SkillAimPlayer or State.PvPHunt) then
			local p = aimPick()
			if p then tpos = (p :: BasePart).Position end
		end
		if not tpos then tpos = nearestMobPos(Config.SkillRange) end
		if not tpos then return end

		local list: { Tool } = {}
		if State.SkillAllTools then
			for _, t in ipairs(allTools()) do
				if isSkillTool(t) then table.insert(list, t) end
			end
		else
			for _, t in ipairs(ch:GetChildren()) do
				if isSkillTool(t) then table.insert(list, t :: Tool) break end
			end
			if #list == 0 then
				local pf = getAttackTool()
				if pf and isSkillTool(pf) then table.insert(list, pf) end
			end
		end

		local preferred = getAttackTool()
		local didEquip = false
		local casted = false
		for _, t in ipairs(list) do
			if not (alive and State.Enabled and (force or State.AutoSkill)) then break end
			if t:GetAttribute("MasteryLoaded") == false then continue end
			local isHeld = t.Parent == ch
			local keys = X.readyKeys(t, isHeld)
			if #keys == 0 then continue end
			if not isHeld then
				X.skillBusy = true
				didEquip = true
				selfEquip = true
				pcall(function() hum:EquipTool(t) end)
				selfEquip = false
				task.wait(0.25)
				keys = X.readyKeys(t, true) -- ถือแล้ว: อ่านแผงสกิลเพื่อรู้ว่าต้องมาสเตอรี่เท่าไร
			end
			for _, k in ipairs(keys) do
				if not (alive and State.Enabled) then break end
				X.castTool(t, k, tpos :: Vector3)
				casted = true
				task.wait(0.06)
			end
		end
		if didEquip then
			if preferred and preferred.Parent ~= ch then
				selfEquip = true
				pcall(function() hum:EquipTool(preferred) end)
				selfEquip = false
			end
			X.skillBusy = false
		end
		X.skillBusy = false
		if casted then X.primed = true end
	end

	-- แปลงอาร์กิวเมนต์ของ Remote สกิล ให้ทิศ/ตำแหน่งชี้ไปที่ผู้เล่นที่ใกล้ที่สุด
	function X.retarget(packed: any): any
		local tp = X.aimTargetPos()
		if not tp then return nil end
		local _, hrp = getChar()
		if not hrp then return nil end
		local d = (tp :: Vector3) - hrp.Position
		if d.Magnitude < 0.01 then return nil end
		local dir = d.Unit
		local args: any = table.pack(table.unpack(packed, 1, packed.n))
		local hasUnit = false
		for i = 1, args.n do
			local v = args[i]
			if typeof(v) == "Vector3" and math.abs(v.Magnitude - 1) < 0.02 then
				args[i] = dir
				hasUnit = true
			end
		end
		for i = 1, args.n do
			local v = args[i]
			if typeof(v) == "CFrame" then
				args[i] = CFrame.lookAt(v.Position, tp :: Vector3)
			elseif typeof(v) == "Vector3" and not hasUnit and v.Magnitude > 1.5 then
				args[i] = tp
			end
		end
		return args
	end

	table.insert(connections, RunService.RenderStepped:Connect(function()
		if X.aimWanted() then X.aimPartLive = aimPick() else X.aimPartLive = nil end
	end))
	-- ตอนกดสกิล (และเปิด PvP/เล็งผู้เล่น) หันตัวไปทางเป้าเสี้ยววิ ให้ CFrame ตัวละครล็อคใส่คนใกล้สุด
	table.insert(connections, RunService.Heartbeat:Connect(function()
		if os.clock() < X.faceUntil and X.aimWanted() and X.aimPartLive then
			local _, hrp = getChar()
			if hrp then
				local p = (X.aimPartLive :: BasePart).Position
				local flat = Vector3.new(p.X, hrp.Position.Y, p.Z)
				if (flat - hrp.Position).Magnitude > 0.5 then hrp.CFrame = CFrame.lookAt(hrp.Position, flat) end
			end
		end
	end))

	table.insert(connections, LocalPlayer.CharacterAdded:Connect(function()
		X.respawnAt = os.clock()
		X.primed = false
		X.skillBusy = false
		skillRemote = nil
		skillState = nil
		for k in pairs(reqCache) do reqCache[k] = nil end
		for k in pairs(reqTry) do reqTry[k] = nil end
	end))

	--------------------------------------------------------------------
	-- Dash (ปุ่มบนหน้าจอ กดค้างรัวๆ): กด Q + คลิกปุ่ม Dodge ของเกม
	--------------------------------------------------------------------
	function X.findDodgeButton(): GuiObject?
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local cag = pg and pg:FindFirstChild("ContextActionGui")
		if not cag then return nil end
		for _, d in ipairs(cag:GetDescendants()) do
			if d:IsA("TextLabel") and d.Text == "Dodge" and d.Parent and d.Parent:IsA("GuiButton") then
				return d.Parent :: GuiObject
			end
		end
		return nil
	end

	function X.dash()
		pcall(function()
			if VIMd then
				VIMd:SendKeyEvent(true, Enum.KeyCode.Q, false, game)
				VIMd:SendKeyEvent(false, Enum.KeyCode.Q, false, game)
			end
		end)
		if Config.DashUseClick then
			pcall(function()
				local btn: GuiObject? = X.dodgeBtn
				if not (btn and btn.Parent) then
					btn = X.findDodgeButton()
					X.dodgeBtn = btn
				end
				if btn and VIMd and btn.Visible and btn.AbsoluteSize.X > 0 then
					local c = btn.AbsolutePosition + btn.AbsoluteSize / 2
					VIMd:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
					VIMd:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
				end
			end)
		end
	end

	do
		local dg = Instance.new("ScreenGui")
		dg.Name = "KaimookDash"
		dg.ResetOnSpawn = false
		dg.DisplayOrder = 50
		pcall(function() dg.Parent = (gethui and gethui()) or CoreGui end)
		if not dg.Parent then dg.Parent = LocalPlayer:WaitForChild("PlayerGui") end
		X.dashGui = dg
		local b = Instance.new("TextButton")
		b.Name = "Dash"
		b.Size = UDim2.fromOffset(60, 60)
		b.Position = UDim2.new(0.2, 0, 0.62, 0)
		b.BackgroundColor3 = Color3.fromRGB(255, 130, 195)
		b.BackgroundTransparency = 0.12
		b.Text = "💨\nDash"
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.TextColor3 = Color3.new(1, 1, 1)
		b.AutoButtonColor = false
		b.Parent = dg
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(1, 0)
		bc.Parent = b
		local bs = Instance.new("UIStroke")
		bs.Color = Color3.new(1, 1, 1)
		bs.Thickness = 2
		bs.Parent = b

		local pressing, dragMode = false, false
		local startPos = Vector2.zero
		local startUI = b.Position
		local function isPtr(i: InputObject): boolean
			return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
		end
		table.insert(connections, b.InputBegan:Connect(function(i: InputObject)
			if not isPtr(i) then return end
			pressing = true
			dragMode = false
			startPos = Vector2.new(i.Position.X, i.Position.Y)
			startUI = b.Position
			task.spawn(function()
				task.wait(0.1) -- รอดูว่าลากย้ายปุ่มหรือกดค้าง
				while pressing and not dragMode and alive do
					X.dash()
					task.wait(Config.DashInterval)
				end
			end)
		end))
		table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
			if pressing and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
				local d = Vector2.new(i.Position.X, i.Position.Y) - startPos
				if d.Magnitude > 18 then dragMode = true end
				if dragMode then
					b.Position = UDim2.new(startUI.X.Scale, startUI.X.Offset + d.X, startUI.Y.Scale, startUI.Y.Offset + d.Y)
				end
			end
		end))
		table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
			if isPtr(i) then pressing = false end
		end))
		task.spawn(function()
			while alive do
				b.Visible = State.DashButton == true
				task.wait(0.4)
			end
		end)
	end

	--------------------------------------------------------------------
	-- ร้านค้า (รีโมทเดียวกัน เปลี่ยนแค่ชื่อ) / บอส / ทีม
	--------------------------------------------------------------------
	X.SHOP = {
		{ Title = "🥋 หมัด (Fighting Style)", Remote = "FightStyleRequest", Items = {
			"Black Leg", "Electric", "Water Kung Fu", "Dragon Claw", "Superhuman", "Death Step", "Sharkman Karate",
			"Electric Claw", "Dragon Talon", "Godhuman" } },
		{ Title = "⚔ ดาบ", Remote = "SwordDealerRequest", Items = {
			"Cutlass", "Katana", "Iron Mace", "Dual-Headed Blade", "Bisento", "Pipe", "Triple Katana", "Dual Katana",
			"Soul Cane", "Saber", "Pole", "Midnight Blade", "Shisui", "Saddi", "Wando", "Rengoku" } },
		{ Title = "🔫 ปืน", Remote = "GunDealerRequest", Items = {
			"Cannon", "Refined Slingshot", "Slingshot", "Flintlock", "Musket", "Dual Flintlock", "Refined Flintlock",
			"Bazooka", "Acidum Rifle", "Kabucha", "Bizarre Rifle" } },
		{ Title = "🍎 ผลไม้ (ซื้อด้วย Beli)", Remote = "FruitStockRequest", Items = {
			"Light-Light", "Bomb-Bomb", "Spike-Spike", "Chop-Chop", "Spring-Spring", "Kilo-Kilo", "Smoke-Smoke",
			"Flame-Flame", "Ice-Ice", "Sand-Sand", "Dark-Dark", "Magma-Magma", "Quake-Quake", "Buddha-Buddha",
			"Rumble-Rumble", "Rubber-Rubber" } },
		{ Title = "🦘 ความสามารถ", Remote = "AbilityTeacherRequest", Items = { "Geppo", "Buso", "Soru", "Ken" } },
	}

	function X.shopBuy(remoteName: string, item: string): boolean
		item = tostring(item):gsub("^%s+", ""):gsub("%s+$", "")
		if item == "" then return false end
		local rf: any = Remotes and Remotes:FindFirstChild(remoteName)
		if not rf then return false end
		local ok = pcall(function()
			if remoteName == "FruitStockRequest" then
				rf:InvokeServer("BuyBeli", { Fruit = item })
			elseif rf:IsA("RemoteFunction") then
				rf:InvokeServer("Buy", item)
			else
				rf:FireServer("Buy", item)
			end
		end)
		return ok
	end

	function X.bossNames(): { string }
		local out: { string } = { "" }
		for _, isl in ipairs(Islands) do
			for _, m in ipairs(isl.Mobs) do
				if m.Boss then table.insert(out, m.Name) end
			end
		end
		table.insert(out, Config.SaberBossName)
		return out
	end

	function X.bossEntry(name: string): { Mob: any, Island: any }?
		for _, isl in ipairs(Islands) do
			for _, m in ipairs(isl.Mobs) do
				if m.Name == name then return { Mob = m, Island = isl } end
			end
		end
		if name == Config.SaberBossName then
			return { Mob = { Name = name, Level = 0, Boss = true, Number = 0, Spawn = Config.SaberBossSpawn }, Island = nil }
		end
		return nil
	end

	function X.bossLevel(name: string): number
		local e = X.bossEntry(name)
		return e and e.Mob.Level or 0
	end

	function X.bossAlive(name: string): boolean
		return findAliveEnemy(name) ~= nil
	end

	function X.fireTeam(): boolean
		local ev: any = Remotes and Remotes:FindFirstChild("TeamChosen")
		if ev and ev:IsA("RemoteEvent") and LocalPlayer:GetAttribute("HasChosenTeam") ~= true then
			pcall(function() ev:FireServer(State.TeamChoice) end)
			return true
		end
		return false
	end
	task.spawn(function()
		task.wait(2)
		if State.AutoTeam then X.fireTeam() end
	end)

	function X.saveRemoteLog(): string
		local txt = table.concat(X.allLog, "\n")
		pcall(function()
			if writefile then
				if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
				writefile(SAVE_DIR .. "/remote_log.txt", txt)
			end
		end)
		return ("บันทึก %d บรรทัด -> %s/remote_log.txt"):format(#X.allLog, SAVE_DIR)
	end
end

local noclipParts: { BasePart } = {}
local lastNoclip = 0

local function moveStep()
	if not State.Enabled then return end
	local ch, hrp, hum0 = getChar()
	if not ch or not hrp then return end

	if os.clock() - lastNoclip > 0.5 then
		lastNoclip = os.clock()
		noclipParts = {}
		for _, p in ipairs(ch:GetDescendants()) do
			if p:IsA("BasePart") and p ~= anchorPart and p ~= waterPart then
				table.insert(noclipParts, p)
			end
		end
	end
	for _, p in ipairs(noclipParts) do
		if p.CanCollide then p.CanCollide = false end
	end

	local farming = farmActive() and not State.FruitBusy
	if hum0 then
		if farming then
			if hum0.AutoRotate then hum0.AutoRotate = false end -- ล็อกการหมุน ไม่ให้หันไปทางอื่น
		elseif not hum0.AutoRotate then
			hum0.AutoRotate = true
		end
	end
	if not farming then return end
	local enemy = currentEnemy
	if not enemy or not enemy.Parent then
		if Config.AntiFall and not State.HoldPosition then
			State.HoldPosition = hrp.Position
		end
		return
	end
	local er = enemy:FindFirstChild("HumanoidRootPart")
	local eh = enemy:FindFirstChildOfClass("Humanoid")
	if not er or not er:IsA("BasePart") or not eh or eh.Health <= 0 then
		if Config.AntiFall and not State.HoldPosition then
			State.HoldPosition = hrp.Position
		end
		return
	end

	State.HoldPosition = nil
	anchorPart.Parent = nil
	local fwd = er.CFrame.LookVector
	local flatFwd = Vector3.new(fwd.X, 0, fwd.Z)
	if flatFwd.Magnitude < 0.01 then flatFwd = Vector3.new(0, 0, 1) end
	local pos = er.Position - flatFwd.Unit * Config.BehindDist + Vector3.new(0, Config.AttackHeight, 0)
	local aimAt = er.Position
	if Config.FaceFlat and Vector3.new(er.Position.X - pos.X, 0, er.Position.Z - pos.Z).Magnitude > 0.5 then
		aimAt = Vector3.new(er.Position.X, pos.Y, er.Position.Z) -- หันหน้าตรงเข้าหามอน ไม่ก้มเงย
	end
	hrp.CFrame = CFrame.lookAt(pos, aimAt)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end

--------------------------------------------------------------------
-- ฟังก์ชันเสริม: Auto Buso / ซื้อ EXP x2
--------------------------------------------------------------------
local BusoRemote: any = Remotes and Remotes:FindFirstChild("EquipBuso")
local TestingEvent: any = Remotes and Remotes:FindFirstChild("TestingEvent")

local function fireBuso()
	if BusoRemote and BusoRemote:IsA("RemoteEvent") then
		pcall(function() BusoRemote:FireServer() end)
	end
end

local function busoAfterSpawn()
	if not State.AutoBuso then return end
	task.wait(Config.BusoDelayAfterSpawn)
	if alive and State.AutoBuso then fireBuso() end
end
table.insert(connections, LocalPlayer.CharacterAdded:Connect(function()
	task.spawn(busoAfterSpawn)
end))
if State.AutoBuso and LocalPlayer.Character then
	task.spawn(busoAfterSpawn)
end

-- ฟังก์ชันเสริมร้านค้า/สุ่มผล/อัพสตัต
local function testingBuy(a: string, b: string, c: number, d: number)
	local ev: any = Remotes and Remotes:FindFirstChild("TestingEvent")
	if ev and ev:IsA("RemoteFunction") then
		return pcall(function() return ev:InvokeServer(a, b, c, d) end)
	end
	return false
end

task.spawn(function()
	while alive do
		if State.AutoCandyFruit then testingBuy("CandyFruit", "Buy", 1, 1) end
		task.wait(Config.CandyFruitInterval)
	end
end)

task.spawn(function()
	while alive do
		if State.AutoBFRandom then
			local ev: any = Remotes and Remotes:FindFirstChild("BFRandom")
			if ev then
				pcall(function()
					if ev:IsA("RemoteFunction") then ev:InvokeServer("Buy") elseif ev:IsA("RemoteEvent") then ev:FireServer("Buy") end
				end)
			end
			local t0 = os.clock()
			while alive and State.AutoBFRandom and os.clock() - t0 < Config.BFRandomInterval do task.wait(0.25) end
		else
			task.wait(0.25)
		end
	end
end)

task.spawn(function()
	while alive do
		if State.AutoStat then
			local ev: any = Remotes and Remotes:FindFirstChild("RequestAddStat")
			if ev and ev:IsA("RemoteEvent") then pcall(function() ev:FireServer(State.StatChoice, 1) end) end
		end
		task.wait(Config.StatInterval)
	end
end)

task.spawn(function()
	while alive do
		if State.AutoExp and TestingEvent and TestingEvent:IsA("RemoteFunction") then
			pcall(function() TestingEvent:InvokeServer("Candy", "Buy", 1, 1) end)
		end
		task.wait(Config.ExpBuyInterval)
	end
end)

--------------------------------------------------------------------
-- HTTP / ใบอนุญาต / แอดมิน
--------------------------------------------------------------------
local function httpFn(): any
	return (syn and syn.request) or (http and http.request) or http_request or request
end

local ADMIN_TOKEN_FILE = SAVE_DIR .. "/admin_token.txt"
local LICENSE_CACHE_FILE = SAVE_DIR .. "/license_cache.json"

local function readTextFile(path: string): string?
	local ok, res = pcall(function()
		if isfile and readfile and isfile(path) then return readfile(path) end
		return nil
	end)
	if ok then return res end
	return nil
end
local function writeTextFile(path: string, text: string)
	pcall(function()
		if not writefile then return end
		if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
		writefile(path, text)
	end)
end

local adminToken = (readTextFile(ADMIN_TOKEN_FILE) or ""):gsub("%s+", "")

local function isAdminName(): boolean
	local me = LocalPlayer.Name:lower()
	for _, n in ipairs(Config.AdminNames) do
		if n:lower() == me then return true end
	end
	return false
end
local IS_ADMIN = isAdminName()

local lastApiError = ""
local function api(path: string, body: any, useToken: boolean?): any
	local fn = httpFn()
	if Config.LicenseUrl == "" then return nil end
	if not fn then lastApiError = "ตัวรันไม่มีฟังก์ชัน request/http_request" return nil end
	local headers: any = { ["Content-Type"] = "application/json" }
	if useToken or adminToken ~= "" then headers["X-Admin-Token"] = adminToken end
	local ok, res = pcall(fn, {
		Url = (Config.LicenseUrl :: string):gsub("%s+", ""):gsub("/+$", "") .. path,
		Method = "POST",
		Headers = headers,
		Body = HttpService:JSONEncode(body),
	})
	if not ok or not res then lastApiError = "request ล้มเหลว: " .. tostring(res) return nil end
	local code = res.StatusCode or 0
	if code < 200 or code >= 300 then lastApiError = "HTTP " .. tostring(code) .. " " .. tostring(res.Body):sub(1, 80) return nil end
	local okd, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
	if okd then return data end
	lastApiError = "ตอบกลับไม่ใช่ JSON: " .. tostring(res.Body):sub(1, 80)
	return nil
end

local License = {
	Enabled = Config.LicenseUrl ~= "",
	ExpiresAt = 0,
	ServerNow = 0,
	FetchedClock = 0,
	Admin = false,
}

local function licenseRemaining(): number
	return License.ExpiresAt - (License.ServerNow + (os.clock() - License.FetchedClock))
end

local function doKick()
	alive = false
	State.Enabled = false
	pcall(function() LocalPlayer:Kick(Config.KickMessage) end)
end

local function ping(): boolean
	local data = api("/ping", {
		userId = LocalPlayer.UserId,
		name = LocalPlayer.Name,
		display = LocalPlayer.DisplayName,
		running = State.Enabled,
		trialDays = Config.TrialDays,
	})
	if data and data.ok then
		License.ExpiresAt = data.expiresAt
		License.ServerNow = data.now
		License.FetchedClock = os.clock()
		License.Admin = data.admin == true
		writeTextFile(LICENSE_CACHE_FILE, HttpService:JSONEncode({ exp = data.expiresAt, uid = LocalPlayer.UserId }))
		return true
	end
	if data and not data.ok then lastApiError = "เซิร์ฟเวอร์ปฏิเสธ: " .. tostring(data.error) end
	return false
end

if License.Enabled then
	local okFirst = false
	for attempt = 1, 3 do
		okFirst = ping()
		if okFirst then break end
		task.wait(1.5)
	end
	if not okFirst then
		local raw = readTextFile(LICENSE_CACHE_FILE)
		local exp = 0
		if raw then
			local okc, d = pcall(function() return HttpService:JSONDecode(raw) end)
			if okc and d and d.uid == LocalPlayer.UserId then exp = d.exp end
		end
		License.ExpiresAt = exp
		License.ServerNow = os.time()
		License.FetchedClock = os.clock()
		if exp == 0 then
			warn("[LICENSE] " .. lastApiError)
			pcall(function() LocalPlayer:Kick("เชื่อมต่อเซิร์ฟเวอร์ใบอนุญาตไม่ได้ — ลองใหม่อีกครั้ง\n[" .. lastApiError .. "]") end)
			return
		end
	end
	if not License.Admin and licenseRemaining() <= 0 then
		doKick()
		return
	end
	task.spawn(function()
		while alive do
			task.wait(Config.PingInterval)
			if not alive then break end
			pcall(ping)
			if not License.Admin and licenseRemaining() <= 0 then
				doKick()
				break
			end
		end
	end)
end

local function fmtDur(sec: number): string
	if sec <= 0 then return "หมดเวลา" end
	local d = math.floor(sec / 86400)
	local h = math.floor((sec % 86400) / 3600)
	local m = math.floor((sec % 3600) / 60)
	if d > 0 then return ("%d วัน %d ชม. %d นาที"):format(d, h, m) end
	if h > 0 then return ("%d ชม. %d นาที"):format(h, m) end
	return ("%d นาที %d วิ"):format(m, math.floor(sec % 60))
end

--------------------------------------------------------------------
-- ธีม UI (ปรับสี/สไตล์ได้ในหน้า ⚙ และบันทึกลงไฟล์อัตโนมัติ)
--------------------------------------------------------------------
local TweenService = game:GetService("TweenService")
local THEME_FILE = SAVE_DIR .. "/theme_" .. tostring(LocalPlayer.UserId) .. ".json"

local function toHex(c: Color3): string
	return ("#%02X%02X%02X"):format(math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
end

local function fromHex(s: string): Color3?
	local h = s:gsub("[%s#]", "")
	if #h ~= 6 or h:find("%X") then return nil end
	local r, g, b = tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)
	if not (r and g and b) then return nil end
	return Color3.fromRGB(r, g, b)
end

local function lum(c: Color3): number
	return 0.299 * c.R + 0.587 * c.G + 0.114 * c.B
end

-- สไตล์สำเร็จรูป: kaimook = ของผู้ขาย / plain = UI เรียบๆ สำหรับคนที่ไม่ต้องการ UI น่ารัก
local THEME_PRESETS: { [string]: any } = {
	kaimook = { Mode = "kawaii", Frame = "#FFC9E3", Border = "#FF8FC7", Accent = "#FF5FA8", Rainbow = true, Anim = true, UseImage = true, Transp = 0.0, Corner = 26, ImageScale = 1 },
	plain = { Mode = "plain", Frame = "#1E1E22", Border = "#3C3C44", Accent = "#4DA3FF", Rainbow = false, Anim = false, UseImage = false, Transp = 0.08, Corner = 8, ImageScale = 1 },
	mint = { Mode = "kawaii", Frame = "#CFF5E4", Border = "#6FD6B0", Accent = "#2FB98A", Rainbow = false, Anim = true, UseImage = true, Transp = 0.0, Corner = 26, ImageScale = 1 },
	night = { Mode = "kawaii", Frame = "#2A2342", Border = "#9A7BFF", Accent = "#B28DFF", Rainbow = false, Anim = true, UseImage = true, Transp = 0.0, Corner = 26, ImageScale = 1 },
}

local Theme: any = { ImageUrl = "" }

local function applyPresetTable(p: any)
	Theme.Mode = p.Mode
	Theme.Frame = fromHex(p.Frame) :: Color3
	Theme.Border = fromHex(p.Border) :: Color3
	Theme.Accent = fromHex(p.Accent) :: Color3
	Theme.Rainbow = p.Rainbow
	Theme.Anim = p.Anim
	Theme.UseImage = p.UseImage
	Theme.Transp = p.Transp
	Theme.Corner = p.Corner
	Theme.ImageScale = p.ImageScale or 1
end
applyPresetTable(THEME_PRESETS.kaimook)

pcall(function()
	if isfile and readfile and isfile(THEME_FILE) then
		local d = HttpService:JSONDecode(readfile(THEME_FILE))
		if typeof(d) == "table" then
			for _, k in ipairs({ "Frame", "Border", "Accent" }) do
				if typeof(d[k]) == "string" then Theme[k] = fromHex(d[k]) or Theme[k] end
			end
			for _, k in ipairs({ "Rainbow", "Anim", "UseImage" }) do
				if typeof(d[k]) == "boolean" then Theme[k] = d[k] end
			end
			for _, k in ipairs({ "Transp", "Corner", "ImageScale" }) do
				if typeof(d[k]) == "number" then Theme[k] = d[k] end
			end
			if d.Mode == "plain" or d.Mode == "kawaii" then Theme.Mode = d.Mode end
			if typeof(d.ImageUrl) == "string" then Theme.ImageUrl = d.ImageUrl end
		end
	end
end)

local function saveTheme()
	pcall(function()
		if not writefile then return end
		if makefolder and (not isfolder or not isfolder(SAVE_DIR)) then makefolder(SAVE_DIR) end
		writefile(THEME_FILE, HttpService:JSONEncode({
			Mode = Theme.Mode, Frame = toHex(Theme.Frame), Border = toHex(Theme.Border), Accent = toHex(Theme.Accent),
			Rainbow = Theme.Rainbow, Anim = Theme.Anim, UseImage = Theme.UseImage, Transp = Theme.Transp,
			Corner = Theme.Corner, ImageScale = Theme.ImageScale, ImageUrl = Theme.ImageUrl,
		}))
	end)
end


--------------------------------------------------------------------
-- พื้นหลัง
--------------------------------------------------------------------
local BG_B64 = "" -- รูปเริ่มต้นถูกเอาออกแล้ว (ใส่รูปที่ USER_BG_URL / USER_BG_B64 ด้านบนสุด)

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64Lookup: { [number]: number } = {}
for i = 1, 64 do B64Lookup[string.byte(B64, i)] = i - 1 end

local function b64decode(data: string): string
	data = data:gsub("[^%w%+/=]", "")
	local out: { string } = {}
	for i = 1, #data, 4 do
		local a, b, c, d = string.byte(data, i, i + 3)
		local n = (B64Lookup[a] or 0) * 262144 + (B64Lookup[b] or 0) * 4096 + (B64Lookup[c or 61] or 0) * 64 + (B64Lookup[d or 61] or 0)
		local b1 = n // 65536
		local b2 = (n // 256) % 256
		local b3 = n % 256
		if c == 61 or c == nil then
			table.insert(out, string.char(b1))
		elseif d == 61 or d == nil then
			table.insert(out, string.char(b1, b2))
		else
			table.insert(out, string.char(b1, b2, b3))
		end
	end
	return table.concat(out)
end

local function imageExt(bytes: string): string?
	if bytes:sub(1, 4) == "\137PNG" then return ".png" end
	if bytes:sub(1, 2) == "\255\216" then return ".jpg" end
	return nil
end

local bgLoadCount = 0
local function loadBackgroundAsset(): string?
	local gca = (getcustomasset :: any) or (getsynasset :: any)
	if not (writefile and gca) then return nil end

	local bytes: string? = nil
	local baseUrl: string = (USER_BG_URL ~= "" and USER_BG_URL) or (Config.BackgroundSource :: string)
	local pick: string = (Theme.ImageUrl ~= "" and Theme.ImageUrl) or baseUrl
	local src = pick:gsub("^%s+", ""):gsub("%s+$", "")
	if src:match("^https?://") then
		local fn = httpFn()
		if fn then
			local ok, res = pcall(fn, { Url = src, Method = "GET" })
			if ok and res and res.Body and imageExt(res.Body) then bytes = res.Body end
		end
	end
	if not bytes and USER_BG_B64 ~= "" then
		local clean = USER_BG_B64:gsub("^%s*data:[^,]*,", ""):gsub("%s+", "")
		local ok, dec = pcall(b64decode, clean)
		if ok and imageExt(dec) then bytes = dec end
	end
	if not bytes then
		local ok, dec = pcall(b64decode, BG_B64)
		if ok and imageExt(dec) then bytes = dec end
	end
	if not bytes then return nil end

	bgLoadCount += 1
	local path = BG_DIR .. "/hub_bg" .. tostring(bgLoadCount) .. (imageExt(bytes) :: string)
	local okw = pcall(function()
		if makefolder then
			if not isfolder or not isfolder(SAVE_DIR) then makefolder(SAVE_DIR) end
			if not isfolder or not isfolder(BG_DIR) then makefolder(BG_DIR) end
		end
		writefile(path, bytes :: string)
	end)
	if not okw then return nil end
	local oka, id = pcall(function() return gca(path) end)
	if oka and typeof(id) == "string" and id ~= "" then return id end
	return nil
end

--------------------------------------------------------------------
-- UI (สไตล์ mini mall น่ารัก + โหมดเรียบ / ปรับสีได้ในหน้า ⚙)
--------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "KaimookHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local function buildUI()
local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in pairs(props) do (o :: any)[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function tween(o: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 60, 60)),
	ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 190, 40)),
	ColorSequenceKeypoint.new(0.34, Color3.fromRGB(90, 235, 90)),
	ColorSequenceKeypoint.new(0.50, Color3.fromRGB(50, 220, 255)),
	ColorSequenceKeypoint.new(0.67, Color3.fromRGB(80, 100, 255)),
	ColorSequenceKeypoint.new(0.84, Color3.fromRGB(200, 70, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 60, 60)),
})
local rainbowGradients: { UIGradient } = {}

-- ระบบธีม: ทุก widget ลงทะเบียนฟังก์ชันใส่สี แล้วเรียก applyTheme() ตอนเปลี่ยนสี
local themeHooks: { () -> () } = {}
local function onTheme(fn: () -> ())
	table.insert(themeHooks, fn)
	pcall(fn)
end
local function applyTheme()
	for _, f in ipairs(themeHooks) do pcall(f) end
end

local function rowColor(): Color3
	if lum(Theme.Frame) > 0.5 then return (Theme.Frame :: Color3):Lerp(Color3.new(1, 1, 1), 0.6) end
	return (Theme.Frame :: Color3):Lerp(Color3.new(1, 1, 1), 0.1)
end
local function textColor(): Color3
	return lum(rowColor()) > 0.55 and Color3.fromRGB(70, 40, 90) or Color3.fromRGB(245, 240, 255)
end
local function cornerR(): UDim
	return UDim.new(0, math.min((Theme.Corner :: number) * 0.5, 16))
end

-- เอฟเฟกต์ "ดึ๋ง": กดแล้วยุบ ปล่อยแล้วเด้งกลับแบบยางยืด
local function bounceify(btn: GuiButton)
	local sc = make("UIScale", { Name = "KM_Scale" }, btn)
	-- ไม่ย่อปุ่มตอนกด (ย่อแล้วปุ่มหลุดจากนิ้ว ทำให้กดไม่ติด) ดึ๋งเฉพาะหลังกดเสร็จ
	btn.Activated:Connect(function()
		if Theme.Anim then
			sc.Scale = 0.93
			tween(sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end)
end

local vpSize = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 450)
local WIN_W = math.clamp(vpSize.X - 40, 320, 460) -- กว้างสุด 460 (ย่อตามจอ)
local WIN_H = math.clamp(vpSize.Y - 80, 260, 490) -- สูงสุด 490 (ย่อตามจอ ไม่ให้ล้นขอบบน/ล่าง)
local PAGE_POS = UDim2.fromOffset(10, 96)

local frame = make("Frame", {
	Name = "Main",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Size = UDim2.fromOffset(WIN_W, WIN_H),
	Position = UDim2.new(0.5, 0, 0.5, 18), -- กลางจอ
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Active = true,
	ClipsDescendants = true,
	Visible = true,
}, gui)
local frameCorner = make("UICorner", { CornerRadius = UDim.new(0, 26) }, frame)
local frameGrad = make("UIGradient", { Rotation = 60 }, frame)
local winScale = make("UIScale", { Scale = 1 }, frame)
local frameStroke = make("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(1, 1, 1) }, frame)
local strokeGrad = make("UIGradient", { Color = RAINBOW }, frameStroke)
table.insert(rainbowGradients, strokeGrad)

local bgImageId: string? = nil

local girl = make("ImageLabel", {
	Name = "Girl",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(1, 1),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Crop,
	ImageTransparency = 1,
	ZIndex = 1,
	Visible = false,
}, frame)
local girlCorner = make("UICorner", { CornerRadius = UDim.new(0, 26) }, girl)

local dim = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 8, 20),
	BorderSizePixel = 0,
	ZIndex = 2,
	Visible = false,
}, frame)
make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.75),
		NumberSequenceKeypoint.new(0.55, 0.85),
		NumberSequenceKeypoint.new(1, 0.95),
	}),
}, dim)
local dimCorner = make("UICorner", { CornerRadius = UDim.new(0, 26) }, dim)

onTheme(function()
	local hasImg = Theme.UseImage and bgImageId ~= nil
	girl.Visible = hasImg
	dim.Visible = hasImg
	frameCorner.CornerRadius = UDim.new(0, Theme.Corner)
	girlCorner.CornerRadius = UDim.new(0, Theme.Corner)
	dimCorner.CornerRadius = UDim.new(0, Theme.Corner)
	girl.Size = UDim2.fromScale(Theme.ImageScale, Theme.ImageScale)
	frame.BackgroundTransparency = Theme.Transp
	if Theme.Mode == "plain" then
		frameGrad.Enabled = false
		frame.BackgroundColor3 = Theme.Frame
	else
		frameGrad.Enabled = true
		frame.BackgroundColor3 = Color3.new(1, 1, 1)
		frameGrad.Color = ColorSequence.new(Theme.Frame, (Theme.Frame :: Color3):Lerp(Theme.Accent, 0.35))
	end
	frameStroke.Thickness = Theme.Mode == "plain" and 1.5 or 3
	strokeGrad.Enabled = Theme.Rainbow
	frameStroke.Color = Theme.Rainbow and Color3.new(1, 1, 1) or Theme.Border
end)

-- รูปพื้นหลัง: เฟดเข้า + ซูมนิดๆ ตอนเปลี่ยน
local function setBackgroundImage(id: string)
	bgImageId = id
	girl.Image = id
	applyTheme()
	if Theme.Anim then
		girl.ImageTransparency = 1
		girl.Size = UDim2.fromScale(Theme.ImageScale * 1.15, Theme.ImageScale * 1.15)
		tween(girl, 0.9, { ImageTransparency = 0.02, Size = UDim2.fromScale(Theme.ImageScale, Theme.ImageScale) }, Enum.EasingStyle.Back)
	else
		girl.ImageTransparency = 0.02
		girl.Size = UDim2.fromScale(Theme.ImageScale, Theme.ImageScale)
	end
end

-- ส่วนหัว
local dragZone = make("Frame", { Size = UDim2.new(1, -56, 0, 92), BackgroundTransparency = 1, ZIndex = 3 }, frame)

local title = make("TextLabel", {
	Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -120, 0, 26),
	BackgroundTransparency = 1, Text = "🍡 " .. Config.HubName, Font = Enum.Font.GothamBlack, TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
}, frame)
local titleStroke = make("UIStroke", { Thickness = 1.2, Transparency = 0.2 }, title)
local subtitle = make("TextLabel", {
	Position = UDim2.fromOffset(16, 33), Size = UDim2.new(1, -120, 0, 16),
	BackgroundTransparency = 1, Text = "mini mall • ฟาร์มน่ารัก ✧", Font = Enum.Font.Gotham, TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5,
}, frame)
onTheme(function()
	local onImg = Theme.UseImage and bgImageId ~= nil
	local c = onImg and Color3.new(1, 1, 1) or (lum(Theme.Frame) > 0.5 and Color3.fromRGB(80, 40, 100) or Color3.new(1, 1, 1))
	title.TextColor3 = c
	subtitle.TextColor3 = c
	titleStroke.Color = onImg and Color3.fromRGB(60, 0, 80) or Theme.Frame
	titleStroke.Enabled = Theme.Mode ~= "plain"
	title.Text = (Theme.Mode == "plain" and "" or "🍡 ") .. Config.HubName
	subtitle.Text = Theme.Mode == "plain" and "ฟาร์มออโต้" or "mini mall • ฟาร์มน่ารัก ✧"
end)

-- ประกายน่ารัก ๆ ลอยเบา ๆ ตรงหัว
local sparkles: { TextLabel } = {}
for i = 1, 3 do
	local s = make("TextLabel", {
		Position = UDim2.new(1, -150 - i * 22, 0, 12), Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1,
		Text = i == 2 and "✿" or "✦", Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 5,
	}, frame)
	table.insert(sparkles, s)
end
onTheme(function()
	for _, s in ipairs(sparkles) do
		s.Visible = Theme.Mode ~= "plain"
		s.TextColor3 = Theme.Accent
	end
end)

-- ปุ่มฟันเฟือง (แทนกากบาท) -> เปิดหน้าตั้งค่า UI
local gear = make("TextButton", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(34, 34),
	Text = "⚙", Font = Enum.Font.GothamBold, TextSize = 20, ZIndex = 6, AutoButtonColor = false, BorderSizePixel = 0,
}, frame)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, gear)
onTheme(function()
	gear.BackgroundColor3 = Theme.Accent
	gear.TextColor3 = lum(Theme.Accent) > 0.6 and Color3.fromRGB(60, 30, 80) or Color3.new(1, 1, 1)
	gear.BackgroundTransparency = 0.05
end)
bounceify(gear)

local tabBar = make("Frame", {
	Position = UDim2.fromOffset(12, 56), Size = UDim2.new(1, -24, 0, 30), BackgroundTransparency = 1, ZIndex = 5,
}, frame)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5) }, tabBar)

local pages: { [string]: ScrollingFrame } = {}
local tabButtons: { [string]: TextButton } = {}
local activeTab = "farm"
local lastMainTab = "farm"

local function newPage(name: string): ScrollingFrame
	local p = make("ScrollingFrame", {
		Name = name, Position = PAGE_POS, Size = UDim2.new(1, -20, 1, -158),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 5, Visible = false,
	}, frame)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, p)
	pages[name] = p
	return p
end

local function styleTabs()
	for n, b in pairs(tabButtons) do
		local on = (n == activeTab)
		b.BackgroundColor3 = on and Theme.Accent or rowColor()
		b.BackgroundTransparency = on and 0.05 or 0.25
		if on then
			b.TextColor3 = lum(Theme.Accent) > 0.6 and Color3.fromRGB(60, 30, 80) or Color3.new(1, 1, 1)
		else
			b.TextColor3 = textColor()
		end
	end
end
table.insert(themeHooks, styleTabs)

local function showTab(name: string)
	activeTab = name
	if name ~= "settings" then lastMainTab = name end
	for n, p in pairs(pages) do
		if n == name then
			if not p.Visible then
				p.Position = PAGE_POS
				p.Visible = true
				if Theme.Anim then
					p.Position = UDim2.fromOffset(22, 96)
					tween(p, 0.22, { Position = PAGE_POS })
				end
			end
		else
			p.Visible = false
		end
	end
	styleTabs()
end

local tabCount = IS_ADMIN and 6 or 5
local tabW = math.floor((WIN_W - 24 - (tabCount - 1) * 5) / tabCount)
local function newTab(name: string, label: string)
	local b = make("TextButton", {
		Size = UDim2.fromOffset(tabW, 30), Text = label, Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 6,
		AutoButtonColor = false, BorderSizePixel = 0, TextScaled = true,
	}, tabBar)
	make("UITextSizeConstraint", { MaxTextSize = 12, MinTextSize = 8 }, b)
	local c = make("UICorner", {}, b)
	onTheme(function() c.CornerRadius = UDim.new(0, math.min((Theme.Corner :: number) * 0.5, 14)) end)
	b.Activated:Connect(function() showTab(name) end)
	bounceify(b)
	tabButtons[name] = b
end

local farmPage = newPage("farm")
newTab("farm", "🌸 ฟาร์ม")
local shopPage = newPage("shop")
newTab("shop", "🍬 ร้าน")
local pvpPage = newPage("pvp")
newTab("pvp", "⚔ PvP")
local tpPage = newPage("tp")
newTab("tp", "🏝 วาป")
local sysPage = newPage("sys")
newTab("sys", "🛠 ระบบ")
local adminPage: ScrollingFrame? = nil
if IS_ADMIN then
	adminPage = newPage("admin")
	newTab("admin", "👑")
end
local settingsPage = newPage("settings")

gear.Activated:Connect(function()
	if activeTab == "settings" then showTab(lastMainTab) else showTab("settings") end
	if Theme.Anim then tween(gear, 0.6, { Rotation = gear.Rotation + 180 }, Enum.EasingStyle.Elastic) end
end)

local order = 0
local function nextOrder(): number order += 1 return order end

local toggleRenderers: { () -> () } = {}

local function rowBase(parent: Instance, height: number): Frame
	local f = make("Frame", { Size = UDim2.new(1, -4, 0, height), BorderSizePixel = 0, LayoutOrder = nextOrder(), ZIndex = 5 }, parent)
	local c = make("UICorner", {}, f)
	onTheme(function()
		f.BackgroundColor3 = rowColor()
		f.BackgroundTransparency = 0.04
		c.CornerRadius = cornerR()
	end)
	return f
end

local function styledLabel(parent: Instance, props: { [string]: any }): TextLabel
	props.BackgroundTransparency = 1
	props.ZIndex = props.ZIndex or 6
	local l = make("TextLabel", props, parent)
	onTheme(function() l.TextColor3 = textColor() end)
	return l
end

-- หมวดพับได้
local function addSection(page: Instance, titleText: string, open: boolean): Frame
	local wrap = make("Frame", {
		Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder(),
	}, page)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
	local header = make("TextButton", {
		Size = UDim2.new(1, 0, 0, 30), BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = 1, ZIndex = 5,
	}, wrap)
	local hc = make("UICorner", {}, header)
	local arrow = make("TextLabel", {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(18, 30), BackgroundTransparency = 1, Text = "▾",
		Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 6,
	}, header)
	local hl = make("TextLabel", {
		Position = UDim2.fromOffset(30, 0), Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Text = titleText,
		Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
	}, header)
	onTheme(function()
		header.BackgroundColor3 = Theme.Accent
		header.BackgroundTransparency = 0.55
		hc.CornerRadius = cornerR()
		arrow.TextColor3 = textColor()
		hl.TextColor3 = textColor()
	end)
	local body = make("Frame", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2, Visible = open,
	}, wrap)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	arrow.Rotation = open and 0 or -90
	header.Activated:Connect(function()
		body.Visible = not body.Visible
		if Theme.Anim then
			tween(arrow, 0.35, { Rotation = body.Visible and 0 or -90 }, Enum.EasingStyle.Back)
		else
			arrow.Rotation = body.Visible and 0 or -90
		end
	end)
	bounceify(header)
	return body
end

local function addToggle(parent: Instance, label: string, get: () -> boolean, set: (boolean) -> ())
	local b = make("TextButton", {
		Size = UDim2.new(1, -4, 0, 38), BorderSizePixel = 0, LayoutOrder = nextOrder(), ZIndex = 5, AutoButtonColor = false, Text = "",
	}, parent)
	local c = make("UICorner", {}, b)
	onTheme(function()
		b.BackgroundColor3 = rowColor()
		b.BackgroundTransparency = 0.04
		c.CornerRadius = cornerR()
	end)
	styledLabel(b, {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -70, 1, 0), Text = label, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})
	local pill = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(42, 22), BorderSizePixel = 0, ZIndex = 6,
	}, b)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	local knob = make("Frame", {
		Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 7,
	}, pill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local function render(animate: boolean)
		local on = get()
		local target = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
		pill.BackgroundColor3 = on and Theme.Accent or Color3.fromRGB(150, 150, 165)
		if animate and Theme.Anim then
			tween(knob, 0.45, { Position = target }, Enum.EasingStyle.Back)
		else
			knob.Position = target
		end
	end
	b.Activated:Connect(function()
		set(not get())
		render(true)
	end)
	bounceify(b)
	table.insert(toggleRenderers, function() render(false) end)
	onTheme(function() render(false) end)
end

local function addButton(parent: Instance, text: string, onClick: (TextButton) -> ()): TextButton
	local b = make("TextButton", {
		Size = UDim2.new(1, -4, 0, 36), BorderSizePixel = 0, Text = text, Font = Enum.Font.GothamBold, TextSize = 12,
		LayoutOrder = nextOrder(), ZIndex = 5, AutoButtonColor = false, TextWrapped = true,
	}, parent)
	local c = make("UICorner", {}, b)
	onTheme(function()
		b.BackgroundColor3 = Theme.Accent
		b.BackgroundTransparency = 0.12
		b.TextColor3 = lum(Theme.Accent) > 0.6 and Color3.fromRGB(60, 30, 80) or Color3.new(1, 1, 1)
		c.CornerRadius = cornerR()
	end)
	b.Activated:Connect(function() onClick(b) end)
	bounceify(b)
	return b
end

local function addButtonRow(parent: Instance, items: { { Text: string, Cb: () -> () } })
	local row = make("Frame", { Size = UDim2.new(1, -4, 0, 36), BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local w = math.floor(((WIN_W - 24 - 4) - (#items - 1) * 6) / #items)
	for i, it in ipairs(items) do
		local b = make("TextButton", {
			Size = UDim2.fromOffset(w, 36), BorderSizePixel = 0, Text = it.Text, Font = Enum.Font.GothamBold, TextSize = 11,
			LayoutOrder = i, ZIndex = 5, AutoButtonColor = false, TextWrapped = true,
		}, row)
		local c = make("UICorner", {}, b)
		onTheme(function()
			b.BackgroundColor3 = Theme.Accent
			b.BackgroundTransparency = 0.12
			b.TextColor3 = lum(Theme.Accent) > 0.6 and Color3.fromRGB(60, 30, 80) or Color3.new(1, 1, 1)
			c.CornerRadius = cornerR()
		end)
		b.Activated:Connect(function() it.Cb() end)
		bounceify(b)
	end
end

local function flashButton(b: TextButton, base: string, ok: boolean)
	b.Text = base .. (ok and "  ✓" or "  ✗")
	task.delay(1.2, function() if b.Parent then b.Text = base end end)
end

local function addSlider(parent: Instance, lo: number, hi: number, get: () -> number, set: (number) -> (), fmt: (number) -> string, onDone: (() -> ())?)
	local row = rowBase(parent, 56)
	local lbl = styledLabel(row, {
		Position = UDim2.fromOffset(12, 3), Size = UDim2.new(1, -24, 0, 22), Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "",
	})
	local hit = make("Frame", { Position = UDim2.new(0, 8, 0, 28), Size = UDim2.new(1, -16, 0, 24), BackgroundTransparency = 1, ZIndex = 7 }, row)
	local track = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(1, -8, 0, 8),
		BackgroundColor3 = Color3.fromRGB(150, 150, 165), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 7,
	}, hit)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, ZIndex = 8 }, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local knob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9,
	}, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local knobStroke = make("UIStroke", { Thickness = 2 }, knob)
	onTheme(function()
		fill.BackgroundColor3 = Theme.Accent
		knobStroke.Color = Theme.Accent
	end)

	local function render()
		local frac = math.clamp((get() - lo) / (hi - lo), 0, 1)
		fill.Size = UDim2.fromScale(frac, 1)
		knob.Position = UDim2.fromScale(frac, 0.5)
		lbl.Text = fmt(get())
	end
	local dragging = false
	local function setFromX(x: number)
		local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		set(math.floor((lo + rel * (hi - lo)) * 100 + 0.5) / 100) -- ทศนิยม 2 ตำแหน่ง
		render()
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			if Theme.Anim then tween(knob, 0.2, { Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Back) end
			setFromX(input.Position.X)
		end
	end)
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			tween(knob, 0.35, { Size = UDim2.fromOffset(18, 18) }, Enum.EasingStyle.Elastic)
			if onDone then onDone() end
		end
	end))
	render()
end

local function addNumberBox(parent: Instance, label: string, get: () -> number, set: (number) -> ())
	local row = rowBase(parent, 38)
	styledLabel(row, {
		Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -110, 1, 0), Text = label, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})
	local box = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(86, 26),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, Text = tostring(get()), TextColor3 = Color3.fromRGB(60, 40, 80),
		Font = Enum.Font.GothamBold, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, box)
	box.FocusLost:Connect(function()
		local n = tonumber(box.Text)
		if n then set(n) end
		box.Text = tostring(get())
	end)
end

local function addColorRow(parent: Instance, label: string, key: string)
	local row = rowBase(parent, 74)
	styledLabel(row, {
		Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 20), Text = label, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local hexBox = make("TextBox", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(86, 22),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, Text = toHex(Theme[key]), TextColor3 = Color3.fromRGB(60, 40, 80),
		Font = Enum.Font.GothamBold, TextSize = 11, ClearTextOnFocus = false, ZIndex = 6,
	}, row)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, hexBox)
	local sw = make("Frame", { Position = UDim2.fromOffset(10, 34), Size = UDim2.new(1, -20, 0, 30), BackgroundTransparency = 1, ZIndex = 6 }, row)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, sw)
	local function setColor(c: Color3)
		Theme[key] = c
		hexBox.Text = toHex(c)
		applyTheme()
		saveTheme()
	end
	local SWATCHES = { "#FFC9E3", "#FF8FC7", "#FF5FA8", "#FFB454", "#FFF0A8", "#CFF5E4", "#2FB98A", "#BFE3FF", "#4DA3FF", "#D8C7FF", "#9A7BFF", "#2A2342", "#1E1E22", "#FFFFFF" }
	local n = #SWATCHES
	local size = math.min(24, math.floor((WIN_W - 44 - (n - 1) * 6) / n))
	for _, hx in ipairs(SWATCHES) do
		local c = fromHex(hx) :: Color3
		local s = make("TextButton", {
			Size = UDim2.fromOffset(size, size), BackgroundColor3 = c, Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 7,
		}, sw)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, s)
		make("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(120, 100, 140), Transparency = 0.4 }, s)
		s.Activated:Connect(function() setColor(c) end)
		bounceify(s)
	end
	hexBox.FocusLost:Connect(function()
		local c = fromHex(hexBox.Text)
		if c then setColor(c) else hexBox.Text = toHex(Theme[key]) end
	end)
end

-- เมนูเลือกแบบเลื่อน (กดแล้วเปิดรายการ เลือกแล้วปิด)
local function addDropdown(parent: Instance, label: string, getOptions: () -> { string }, getValue: () -> string, setValue: (string) -> (), display: ((string) -> string)?, sub: string?)
	local wrap = make("Frame", { Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, parent)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
	local head = make("TextButton", { Size = UDim2.new(1, 0, 0, sub and 52 or 42), BorderSizePixel = 0, AutoButtonColor = false, Text = "", LayoutOrder = 1, ZIndex = 5 }, wrap)
	local hc = make("UICorner", {}, head)
	onTheme(function()
		head.BackgroundColor3 = rowColor()
		head.BackgroundTransparency = 0.04
		hc.CornerRadius = cornerR()
	end)
	styledLabel(head, {
		Position = UDim2.fromOffset(12, sub and 6 or 0), Size = UDim2.new(0.4, -12, 0, sub and 22 or 42), Text = label, Font = Enum.Font.GothamBold, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
	})
	if sub then
		local sl = make("TextLabel", {
			Position = UDim2.fromOffset(12, 29), Size = UDim2.new(0.4, -12, 0, 18), BackgroundTransparency = 1, Text = sub, Font = Enum.Font.Gotham,
			TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
		}, head)
		onTheme(function() sl.TextColor3 = Theme.Accent end)
	end
	local pill = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0.58, 0, 0, 30), BorderSizePixel = 0, ZIndex = 6 }, head)
	local pc = make("UICorner", { CornerRadius = UDim.new(0, 10) }, pill)
	local valLbl = make("TextLabel", {
		Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7, Text = "",
	}, pill)
	local arrow = make("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1,
		Text = "⇕", Font = Enum.Font.GothamBold, TextSize = 14, ZIndex = 7,
	}, pill)
	onTheme(function()
		pill.BackgroundColor3 = Theme.Accent
		pill.BackgroundTransparency = 0.15
		pc.CornerRadius = UDim.new(0, math.min((Theme.Corner :: number) * 0.4, 12))
		local tc = lum(Theme.Accent) > 0.6 and Color3.fromRGB(60, 30, 80) or Color3.new(1, 1, 1)
		valLbl.TextColor3 = tc
		arrow.TextColor3 = tc
	end)
	local function shown(v: string): string
		return display and display(v) or v
	end
	local function renderValue() valLbl.Text = shown(getValue()) end
	renderValue()

	local list = make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 0), BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2, Visible = false, ZIndex = 8, ClipsDescendants = true,
	}, wrap)
	local lc = make("UICorner", {}, list)
	make("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) }, list)
	onTheme(function()
		list.BackgroundColor3 = rowColor()
		list.BackgroundTransparency = 0.0
		lc.CornerRadius = cornerR()
	end)
	local open = false
	local function close()
		open = false
		if Theme.Anim then
			tween(list, 0.18, { Size = UDim2.new(1, 0, 0, 0) })
			task.delay(0.2, function() if not open then list.Visible = false end end)
		else
			list.Visible = false
		end
	end
	local function build()
		for _, c in ipairs(list:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		local cur = getValue()
		local opts = getOptions()
		for i, o in ipairs(opts) do
			local b = make("TextButton", {
				Size = UDim2.new(1, 0, 0, 30), BorderSizePixel = 0, AutoButtonColor = false, Text = shown(o), Font = Enum.Font.GothamMedium,
				TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = i, ZIndex = 9,
			}, list)
			make("UIPadding", { PaddingLeft = UDim.new(0, 10) }, b)
			local bc = make("UICorner", {}, b)
			local sel = (o == cur)
			b.BackgroundColor3 = sel and Theme.Accent or rowColor()
			b.BackgroundTransparency = sel and 0.2 or 1
			b.TextColor3 = (sel and lum(Theme.Accent) > 0.6) and Color3.fromRGB(60, 30, 80) or textColor()
			bc.CornerRadius = UDim.new(0, 8)
			b.Activated:Connect(function()
				setValue(o)
				renderValue()
				close()
			end)
		end
		return #opts
	end
	head.Activated:Connect(function()
		if open then close() return end
		open = true
		local n = build()
		list.Visible = true
		local h = math.min(n, 5) * 33 + 8
		if Theme.Anim then
			list.Size = UDim2.new(1, 0, 0, 0)
			tween(list, 0.3, { Size = UDim2.new(1, 0, 0, h) }, Enum.EasingStyle.Back)
		else
			list.Size = UDim2.new(1, 0, 0, h)
		end
	end)
	bounceify(head)
	return renderValue
end

-- ชิปเลือกหลายตัว (เช่น เลือกสกิล Z X C V F)
local function addChips(parent: Instance, label: string, keys: { string }, get: (string) -> boolean, set: (string, boolean) -> ())
	local row = rowBase(parent, 64)
	styledLabel(row, {
		Position = UDim2.fromOffset(12, 4), Size = UDim2.new(1, -24, 0, 20), Text = label, Font = Enum.Font.GothamMedium, TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local holder = make("Frame", { Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -20, 0, 30), BackgroundTransparency = 1, ZIndex = 6 }, row)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, holder)
	local w = math.floor(((WIN_W - 44) - (#keys - 1) * 6) / #keys)
	for _, k in ipairs(keys) do
		local b = make("TextButton", {
			Size = UDim2.fromOffset(w, 30), BorderSizePixel = 0, AutoButtonColor = false, Text = k, Font = Enum.Font.GothamBlack, TextSize = 14, ZIndex = 7,
		}, holder)
		local bc = make("UICorner", {}, b)
		local function render()
			local on = get(k)
			b.BackgroundColor3 = on and Theme.Accent or Color3.fromRGB(150, 150, 165)
			b.BackgroundTransparency = on and 0.05 or 0.45
			b.TextColor3 = on and (lum(Theme.Accent) > 0.6 and Color3.fromRGB(60, 30, 80) or Color3.new(1, 1, 1)) or Color3.new(1, 1, 1)
			bc.CornerRadius = cornerR()
		end
		onTheme(render)
		b.Activated:Connect(function()
			set(k, not get(k))
			render()
		end)
		bounceify(b)
	end
end

local function setMain(v: boolean)
	State.Enabled = v
	if not v then
		setStatus("ปิดอยู่")
		State.HoldPosition = nil
		anchorPart.Parent = nil
	end
end

--------------------------------------------------------------------
-- หน้า ฟาร์ม: ทุกอย่างที่เกี่ยวกับการฟาม (รวมสกิลออโต้ ผลไม้ ตัวช่วย) อยู่ที่นี่
--------------------------------------------------------------------
do
	local s1 = addSection(farmPage, "🌸 ฟาร์มหลัก", true)
	addToggle(s1, "ระบบฟาร์มหลัก (เปิด/ปิดทั้งหมด)", function() return State.Enabled end, setMain)
	addToggle(s1, "ฟามเลเวล", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
	addToggle(s1, "รับเควสอัตโนมัติ", function() return State.AutoQuest end, function(v) State.AutoQuest = v end)
	addToggle(s1, "Auto Saber (ทำเควสหา Saber แล้วตีบอส)", function() return State.AutoSaber end, function(v)
		State.AutoSaber = v
		if v then SQ.step = 1 SQ.tries = 0 SQ.rounds = 0 end
	end)
	addToggle(s1, "Auto Candy (ฟามมอนทุกตัวที่เกิด)", function() return State.AutoCandy end, function(v) State.AutoCandy = v end)
	addToggle(s1, "ตีมอนใกล้ๆ ตอนรอมอนหลักเกิด", function() return Config.AllowSecondary end, function(v) Config.AllowSecondary = v end)

	local s2 = addSection(farmPage, "⚔ การโจมตี", true)
	do
		local names = { "x1 (ทุก 0.1 วิ)", "x2 (0.03 วิ)", "x3 (0.01 วิ)", "x4 (ทุกเฟรม)", "x5 สูงสุด (ทุกเฟรม x3)" }
		local function label(): string return "ความเร็วตี: " .. names[Config.Burst] .. "  ⟳" end
		addButton(s2, label(), function(b)
			Config.Burst = Config.Burst % #names + 1
			b.Text = label()
		end)
	end
	local renderWeapon = addDropdown(s2, "Weapon Select", function()
		local names = { "" }
		for _, t in ipairs(allTools()) do
			if t:GetAttribute("ToolCategory") ~= "Accessory" then table.insert(names, t.Name) end
		end
		return names
	end, function() return State.SelectedTool end, function(v)
		State.SelectedTool = v
	end, function(v) return v == "" and "อัตโนมัติ" or v end, "Select Weapon To Use")
	addButton(s2, "🔄 Refresh Weapon Dropdown", function(b)
		renderWeapon()
		flashButton(b, "🔄 Refresh Weapon Dropdown", true)
	end)
	addSlider(s2, Config.MinAttackHeight, Config.MaxAttackHeight, function() return Config.AttackHeight end,
		function(v) Config.AttackHeight = v end,
		function(v) return ("ความสูงตอนฟาม: %.2f studs  (%d ถึง %d)"):format(v, Config.MinAttackHeight, Config.MaxAttackHeight) end)
	addSlider(s2, Config.MinBehind, Config.MaxBehind, function() return Config.BehindDist end,
		function(v) Config.BehindDist = v end,
		function(v) return ("ลอยหลังมอน: %.2f studs  (ติดลบ = ข้างหน้า)"):format(v) end)
	addToggle(s2, "หันหน้าเข้ามอนแนวนอน (ตัวไม่เอียง)", function() return Config.FaceFlat end, function(v) Config.FaceFlat = v end)

	local s3 = addSection(farmPage, "🍎 ผลไม้", true)
	addToggle(s3, "เก็บผลไม้ (ลำดับที่ 1)", function() return State.AutoFruit end, function(v) State.AutoFruit = v end)
	addToggle(s3, "Bring Fruit (ดึงผลเข้าตัว / ไม่ได้ก็วาปเก็บแล้วกลับที่เดิมทันที)", function() return State.BringFruit end, function(v) State.BringFruit = v end)

	local s3b = addSection(farmPage, "🎁 เก็บของ / ตกแต่ง", true)
	addToggle(s3b, "Auto Chest (วาปเก็บหีบทุกเกาะ)", function() return State.AutoChest end, function(v) State.AutoChest = v end)
	addToggle(s3b, "Auto Accessories (ใส่ของตกแต่งอัตโนมัติ)", function() return State.AutoAccessory end, function(v) State.AutoAccessory = v end)
	addDropdown(s3b, "เลือก Accessory", function()
		local names = { "" }
		for _, t in ipairs(accessoryTools()) do table.insert(names, t.Name) end
		return names
	end, function() return State.AccessoryChoice end, function(v) State.AccessoryChoice = v end, function(v) return v == "" and "ตัวแรกที่เจอ" or v end, "ใส่ของตกแต่งที่มีในตัว")

	local s4 = addSection(farmPage, "✨ สกิลออโต้ (ทดลอง)", true)
	addToggle(s4, "Skill No Cooldown (กดสกิลค้างยิงถี่)", function() return State.NoCooldown end, function(v) State.NoCooldown = v end)
	addToggle(s4, "ใช้สกิลออโต้ตอนฟาม (ทุกอาวุธ: หมัด/ผล/ดาบ/ปืน เฉพาะสกิลที่มาสเตอรี่ถึง)", function() return State.AutoSkill end, function(v) State.AutoSkill = v end)
	addToggle(s4, "วนใช้ทุกอาวุธในตัว (ปิด = ใช้เฉพาะที่ถืออยู่)", function() return State.SkillAllTools end, function(v) State.SkillAllTools = v end)
	addToggle(s4, "เล็งสกิลใส่ผู้เล่นที่ใกล้สุด (ทุกสกิลที่กดเอง + ออโต้)", function() return State.SkillAimPlayer end, function(v) State.SkillAimPlayer = v end)
	addNumberBox(s4, "ระยะออโต้สกิล (studs)", function() return Config.SkillRange end, function(v) Config.SkillRange = math.clamp(v, 10, 2000) end)
	addToggle(s4, "ใช้เวลาสกิลเดิมของเกม (ถ้า 0 ไม่ได้ผล)", function() return Config.SkillKeepGameDuration end, function(v) Config.SkillKeepGameDuration = v end)
	addChips(s4, "เลือกสกิลที่ใช้ออโต้ (กดเพื่อเปิด/ปิดแต่ละปุ่ม)", { "Z", "X", "C", "V", "F" }, function(k) return State.SkillKeys[k] == true end, function(k, v) State.SkillKeys[k] = v end)

	local s5 = addSection(farmPage, "🛡 ตัวช่วยฟาร์ม", true)
	addToggle(s5, "Auto Buso (เปิดตอนรัน / เกิดใหม่)", function() return State.AutoBuso end, function(v)
		State.AutoBuso = v
		if v then task.spawn(fireBuso) end
	end)
	addToggle(s5, "Auto ซื้อ EXP x2 (ทุก 0.3 วิ)", function() return State.AutoExp end, function(v) State.AutoExp = v end)
	do
		local stats = { "Melee", "Defense", "Sword", "Gun", "Blox Fruit" }
		local function label(): string return "อัพสตัตที่เลือก: " .. State.StatChoice .. "  ⟳" end
		addButton(s5, label(), function(b)
			local idx = table.find(stats, State.StatChoice) or 0
			State.StatChoice = stats[idx % #stats + 1]
			b.Text = label()
		end)
		addToggle(s5, "ออโต้อัพสตัต (ทุก 0.01 วิ)", function() return State.AutoStat end, function(v) State.AutoStat = v end)
	end
	addToggle(s5, "กันตกแมพ / ล็อกตัว", function() return Config.AntiFall end, function(v)
		Config.AntiFall = v
		if not v then anchorPart.Parent = nil State.HoldPosition = nil end
	end)
	addToggle(s5, "กันน้ำ", function() return State.WaterWalk end, function(v) State.WaterWalk = v end)
	addToggle(s5, "ปุ่ม Dash บนหน้าจอ (กดค้างรัวๆ / ลากย้ายได้)", function() return State.DashButton end, function(v) State.DashButton = v end)

	local sT = addSection(farmPage, "🏴‍☠️ ทีม", true)
	addToggle(sT, "เข้าฝั่งอัตโนมัติตอนรัน (ถ้ายังไม่ได้เลือกทีม)", function() return State.AutoTeam end, function(v) State.AutoTeam = v end)
	addDropdown(sT, "เลือกทีม", function() return { "Pirates", "Marines" } end, function() return State.TeamChoice end, function(v) State.TeamChoice = v end, nil, "ใช้ตอนรันสคริปต์")
	addButton(sT, "เข้าฝั่งตอนนี้", function(b) flashButton(b, "เข้าฝั่งตอนนี้", X.fireTeam()) end)

	local sB = addSection(farmPage, "👹 เลือกบอสตี (รีเฟรชทุก 1 วิ)", true)
	local renderBoss = addDropdown(sB, "Select Boss", function() return X.bossNames() end, function() return State.BossSelect end,
		function(v) State.BossSelect = v end, function(v)
			if v == "" then return "— ยังไม่เลือก —" end
			return ("%s Lv.%d %s"):format(v, X.bossLevel(v), X.bossAlive(v) and "🟢" or "🔴")
		end, "🟢 เกิดแล้ว  🔴 ยังไม่เกิด")
	addToggle(sB, "Auto Boss (ไปตีบอสที่เลือกเมื่อเกิด)", function() return State.AutoBoss end, function(v) State.AutoBoss = v end)
	addToggle(sB, "รับเควสของบอสด้วย", function() return State.BossQuest end, function(v) State.BossQuest = v end)
	task.spawn(function()
		while alive do
			task.wait(1)
			pcall(renderBoss)
		end
	end)
end

--------------------------------------------------------------------
-- หน้า ร้าน: สุ่มผล / ซื้อของ
--------------------------------------------------------------------
do
	local r1 = addSection(shopPage, "🎰 สุ่มผล", true)
	addToggle(r1, "ออโต้สุ่มผล (โคเคน ทุก 0.3 วิ)", function() return State.AutoCandyFruit end, function(v) State.AutoCandyFruit = v end)
	addToggle(r1, "ออโต้สุ่มผล BFRandom (ทุก 10 วิ)", function() return State.AutoBFRandom end, function(v) State.AutoBFRandom = v end)
	local r2 = addSection(shopPage, "🛒 ร้านค้า", true)
	for _, it in ipairs({
		{ "ซื้อของลำดับที่ 3", "Candy", 3 },
		{ "ซื้อหมวกซานต้า", "CandyHats", 2 },
		{ "รีสตัต", "Candy", 2 },
	}) do
		local text, a, d = it[1], it[2], it[3]
		addButton(r2, text, function(b)
			local ok = testingBuy(a, "Buy", 1, d)
			flashButton(b, text, ok)
		end)
	end
	addButton(r2, "ซื้อฮาคิสังเกต (Ken)", function(b)
		flashButton(b, "ซื้อฮาคิสังเกต (Ken)", kenBuy())
	end)

	for _, ct in ipairs(X.SHOP) do
		local sec = addSection(shopPage, ct.Title, false)
		local sel = { v = ct.Items[1] }
		addDropdown(sec, "เลือกรายการ", function() return ct.Items end, function() return sel.v end, function(v) sel.v = v end, nil, ct.Remote)
		addButton(sec, "ซื้อที่เลือก", function(b) flashButton(b, "ซื้อที่เลือก", X.shopBuy(ct.Remote, sel.v)) end)
		local trow = rowBase(sec, 38)
		local tbox = make("TextBox", {
			Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 26), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1,
			Text = "", PlaceholderText = "พิมพ์ชื่อเอง (ตามชื่อในเกมเป๊ะๆ)", TextColor3 = Color3.fromRGB(60, 40, 80),
			PlaceholderColor3 = Color3.fromRGB(150, 130, 170), Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6,
			TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
		}, trow)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, tbox)
		addButton(sec, "ซื้อชื่อที่พิมพ์", function(b) flashButton(b, "ซื้อชื่อที่พิมพ์", X.shopBuy(ct.Remote, tbox.Text)) end)
		addButton(sec, "ซื้อทุกอย่างในหมวดนี้ (ทีละอัน)", function(b)
			b.Text = "กำลังซื้อ..."
			task.spawn(function()
				for _, it in ipairs(ct.Items) do
					X.shopBuy(ct.Remote, it)
					task.wait(0.25)
				end
				b.Text = "ส่งคำสั่งซื้อครบ " .. #ct.Items .. " รายการแล้ว ✓"
				task.delay(2.5, function() if b.Parent then b.Text = "ซื้อทุกอย่างในหมวดนี้ (ทีละอัน)" end end)
			end)
		end)
	end
end

--------------------------------------------------------------------
-- หน้า PvP
--------------------------------------------------------------------
do
	local p1 = addSection(pvpPage, "⚔ ผู้เล่น", true)
	addToggle(p1, "PvP ล่าผู้เล่น (วาปหา 10 วิแล้วเปลี่ยนเป้า)", function() return State.PvPHunt end, function(v) State.PvPHunt = v end)
	addToggle(p1, "ESP ผู้เล่น (แดง=เปิด PvP เขียว=ปลอดภัย + เลเวล)", function() return State.ESP end, function(v) State.ESP = v end)
	addToggle(p1, "เล็งสกิลใส่ผู้เล่นที่ใกล้สุด (กดสกิลอะไรก็ล็อคเป้า)", function() return State.SkillAimPlayer end, function(v) State.SkillAimPlayer = v end)
	local p2 = addSection(pvpPage, "🎯 Aimbot", true)
	addToggle(p2, "ล็อคเป้า Aimbot (คนใกล้สุดในระยะ)", function() return State.AimLock end, function(v) State.AimLock = v end)
	addNumberBox(p2, "ระยะ Aimbot (พิมพ์เลข studs)", function() return Config.AimRange end, function(v) Config.AimRange = math.clamp(v, 5, 5000) end)
	local p3 = addSection(pvpPage, "💨 วิ่งไว", true)
	addToggle(p3, "วิ่งไว", function() return State.SpeedRun end, function(v) State.SpeedRun = v end)
	addNumberBox(p3, "ความเร็ววิ่ง (พิมพ์เลข)", function() return Config.RunSpeed end, function(v) Config.RunSpeed = math.clamp(v, 16, 500) end)
end

--------------------------------------------------------------------
-- หน้า วาป: เลือกเกาะแล้ววาปไปกลางเกาะ ลอยสูงแล้วตกลงมาจากฟ้า
--------------------------------------------------------------------
do
	local TP_ISLANDS: { { any } } = {
		{ "Starter Island", "เกาะเริ่มต้น", V(1205, 17, 1579) },
		{ "Jungle", "เกาะป่า", V(-1239, 14, -290) },
		{ "Pirate Village", "หมู่บ้านโจรสลัด", V(-1119, 31, 4094) },
		{ "Desert", "ทะเลทราย", V(1282, 6, 4427) },
		{ "Frozen Village", "หมู่บ้านน้ำแข็ง", V(1215, 105, -1430) },
		{ "Marine Fortress", "ป้อมทหารเรือ", V(-4823, 20, 4282) },
		{ "Sky Island", "เกาะบนฟ้า", V(-5087, 387, -2552) },
		{ "Prison", "คุก", V(5172, 3, 824) },
		{ "Colosseum", "สนามประลอง", V(-1628, 6, -2987) },
		{ "Magma Village", "หมู่บ้านลาวา", V(-5616, 76, 8665) },
		{ "Upper Sky 1", "เกาะฟ้าชั้นบน 1", V(-4721, 842, -1985) },
		{ "Upper Sky 2", "เกาะฟ้าชั้นบน 2 (บอส Wysper)", V(-7802, 5545, -606) },
		{ "Upper Sky 3", "เกาะฟ้าชั้นบน 3 (Thunder God)", V(-7763, 5607, -1974) },
		{ "Fishman Island", "เกาะมนุษย์เงือก", V(61428, 30, 1358) },
		{ "Fountain City", "เมืองน้ำพุ", V(5638, 50, 4445) },
	}
	local labels: { string } = {}
	for _, it in ipairs(TP_ISLANDS) do table.insert(labels, ("%s (%s)"):format(it[1], it[2])) end

	local g1 = addSection(tpPage, "🏝 วาปไปเกาะ", true)
	addDropdown(g1, "เลือกเกาะ", function() return labels end, function() return labels[State.TpIdx] end, function(v)
		State.TpIdx = table.find(labels, v) or 1
	end)
	addNumberBox(g1, "ลอยสูงจากเกาะ (studs)", function() return Config.TpHeight end, function(v) Config.TpHeight = math.clamp(v, 0, 3000) end)
	addButton(g1, "🚀 วาปไปเกาะที่เลือก (ตกลงมาจากฟ้า)", function(b)
		local it = TP_ISLANDS[State.TpIdx]
		local _, hrp = getChar()
		if not it or not hrp then return end
		setMain(false) -- หยุดฟาร์มกันดึงตัวกลับ (เปิดใหม่เองที่ปุ่ม "ระบบฟาร์มหลัก")
		for _, r in ipairs(toggleRenderers) do r() end
		b.Text = "กำลังวาป..."
		task.spawn(function()
			local p: Vector3 = it[3]
			streamTo(p)
			task.wait(0.5)
			State.HoldPosition = nil
			anchorPart.Parent = nil
			local _, h2 = getChar()
			if h2 then
				h2.CFrame = CFrame.new(p.X, p.Y + Config.TpHeight, p.Z)
				h2.AssemblyLinearVelocity = Vector3.zero
			end
			b.Text = "🚀 วาปไปเกาะที่เลือก (ตกลงมาจากฟ้า)"
			setStatus("วาปไป " .. it[1])
		end)
	end)
	styledLabel(g1, {
		Size = UDim2.new(1, -4, 0, 30), Text = "วาปแล้วระบบฟาร์มจะถูกปิดให้ เปิดใหม่ได้ในแท็บฟาร์ม", Font = Enum.Font.Gotham, TextSize = 11,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
	})
end

--------------------------------------------------------------------
-- หน้า ระบบ: ลดแลค / เครื่องมือ dump
--------------------------------------------------------------------
do
	local y0 = addSection(sysPage, "💾 บันทึก / รีเซ็ต (ต้องกดเอง)", true)
	addButton(y0, "💾 Save ฟังชั่นทั้งหมด", function(b) flashButton(b, "💾 Save ฟังชั่นทั้งหมด", X.saveAll()) end)
	addButton(y0, "♻ Reset ฟังชั่นทั้งหมด", function(b)
		X.resetAll()
		for _, r in ipairs(toggleRenderers) do r() end
		b.Text = "♻ รีเซ็ตแล้ว ✓ (ตัวเลข/ปุ่มเลือกอัปเดตเมื่อเปิดหน้าใหม่)"
		task.delay(2.5, function() if b.Parent then b.Text = "♻ Reset ฟังชั่นทั้งหมด" end end)
	end)
	styledLabel(y0, {
		Size = UDim2.new(1, -4, 0, 44), Text = "ไม่เซฟอัตโนมัติแล้ว: ตั้งค่าเสร็จกด Save เอง รอบหน้าที่รันสคริปต์จะโหลดค่าที่เซฟไว้ให้ / Reset = กลับค่าเริ่มต้นและลบไฟล์เซฟ",
		Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
	})
	local y1 = addSection(sysPage, "🚀 ลดแลค", true)
	addButton(y1, "Boot Ultra FPS (ภาพกาก ขาวดำ ลดแลคสุด)", function(b)
		applyUltraFps()
		b.Text = "Boot Ultra FPS: เปิดแล้ว (ย้อนกลับต้อง rejoin)"
	end)
	local noRenderOn = false
	addToggle(y1, "ปิดเรนเดอร์ 3D (ถ้ามอนไม่เกิดให้ปิด)", function() return noRenderOn end, function(v) noRenderOn = v setNoRender(v) end)
	local y2 = addSection(sysPage, "🧰 เครื่องมือ", true)
	addButton(y2, "Dump เควส Saber (ไฟล์ saber_dump.txt)", function(b)
		b.Text = "กำลัง Dump..."
		task.spawn(function()
			local n = saberDump()
			b.Text = ("Dump แล้ว %d บรรทัด -> PR_AutoFarm_Configs/saber_dump.txt"):format(n)
		end)
	end)
	addButton(y2, "เซฟบันทึกสกิล (skill_log.txt)", function(b)
		b.Text = saveSkillLog()
		task.delay(3, function() b.Text = "เซฟบันทึกสกิล (skill_log.txt)" end)
	end)
	addToggle(y2, "จับ Remote ทุกตัวที่เกมส่ง (เปิดแล้วกด Dodge/ซื้อของ ฯลฯ แล้วกดเซฟ)", function() return X.logAll end, function(v) X.logAll = v end)
	addButton(y2, "เซฟบันทึก Remote (remote_log.txt)", function(b)
		b.Text = X.saveRemoteLog()
		task.delay(3, function() b.Text = "เซฟบันทึก Remote (remote_log.txt)" end)
	end)
	addButton(y2, "คัดลอกพิกัดตัวเอง (Vector3)", function(b)
		local _, hrp = getChar()
		if hrp then
			local p = hrp.Position
			local txt = ("Vector3.new(%.1f, %.1f, %.1f)"):format(p.X, p.Y, p.Z)
			pcall(function() if setclipboard then setclipboard(txt) end end)
			b.Text = txt
			task.delay(3, function() b.Text = "คัดลอกพิกัดตัวเอง (Vector3)" end)
		end
	end)
end

--------------------------------------------------------------------
-- หน้า ⚙ ตั้งค่า UI
--------------------------------------------------------------------
local reloadBackground: (any) -> ()
do
	local bgBusy = false
	reloadBackground = function(cb)
		if bgBusy then return end
		bgBusy = true
		task.spawn(function()
			local id = loadBackgroundAsset()
			bgBusy = false
			if id and alive then
				setBackgroundImage(id)
			end
			if cb then cb(id ~= nil) end
		end)
	end

	local t1 = addSection(settingsPage, "🎨 สไตล์สำเร็จรูป", true)
	local function usePreset(name: string)
		local keepUrl = Theme.ImageUrl
		applyPresetTable(THEME_PRESETS[name])
		Theme.ImageUrl = keepUrl
		applyTheme()
		saveTheme()
		if Theme.Anim then
			winScale.Scale = 0.94
			tween(winScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Elastic)
		end
	end
	addButtonRow(t1, {
		{ Text = "🌸 kaimook (ของผม)", Cb = function() usePreset("kaimook") end },
		{ Text = "⬜ UI เรียบ", Cb = function() usePreset("plain") end },
	})
	addButtonRow(t1, {
		{ Text = "🍃 มิ้นต์", Cb = function() usePreset("mint") end },
		{ Text = "🌙 ราตรี", Cb = function() usePreset("night") end },
	})

	local t2 = addSection(settingsPage, "🖌 สีของ UI", true)
	addColorRow(t2, "สีพื้นหลังหน้าต่าง", "Frame")
	addColorRow(t2, "สีกรอบ (ตอนปิดขอบรุ้ง)", "Border")
	addColorRow(t2, "สีปุ่ม / สีเน้น", "Accent")
	local function themeToggle(parent: Instance, label: string, key: string)
		addToggle(parent, label, function() return Theme[key] end, function(v)
			Theme[key] = v
			applyTheme()
			saveTheme()
		end)
	end
	themeToggle(t2, "ขอบรุ้งหมุน", "Rainbow")
	themeToggle(t2, "แอนิเมชันดึ๋งๆ", "Anim")
	addSlider(t2, 0, 0.9, function() return Theme.Transp end, function(v) Theme.Transp = v applyTheme() end,
		function(v) return ("ความโปร่งใสหน้าต่าง: %.2f"):format(v) end, saveTheme)
	addSlider(t2, 4, 36, function() return Theme.Corner end, function(v) Theme.Corner = v applyTheme() end,
		function(v) return ("ความโค้งมุม: %d"):format(math.floor(v + 0.5)) end, saveTheme)

	local t3 = addSection(settingsPage, "🖼 รูปพื้นหลัง", true)
	themeToggle(t3, "ใช้รูปพื้นหลัง", "UseImage")
	addSlider(t3, 0.3, 1, function() return Theme.ImageScale end, function(v) Theme.ImageScale = v applyTheme() end,
		function(v) return ("ขนาดรูปพื้นหลัง: %d%% ของหน้าต่าง"):format(math.floor(v * 100 + 0.5)) end, saveTheme)
	local urlRow = rowBase(t3, 40)
	local urlBox = make("TextBox", {
		Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 28), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1,
		Text = Theme.ImageUrl, PlaceholderText = "วางลิงก์รูป .png/.jpg ตรงๆ", TextColor3 = Color3.fromRGB(60, 40, 80),
		PlaceholderColor3 = Color3.fromRGB(150, 130, 170), Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6,
		TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
	}, urlRow)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, urlBox)
	addButtonRow(t3, {
		{ Text = "ใช้รูปนี้", Cb = function()
			Theme.ImageUrl = urlBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
			Theme.UseImage = true
			saveTheme()
			reloadBackground(function(ok)
				applyTheme()
				urlBox.PlaceholderText = ok and "โหลดรูปสำเร็จ ✓" or "โหลดรูปไม่ได้ ✗ (ต้องเป็นลิงก์ .png/.jpg ตรงๆ)"
			end)
		end },
		{ Text = "ใช้รูปเริ่มต้น", Cb = function()
			Theme.ImageUrl = ""
			urlBox.Text = ""
			saveTheme()
			reloadBackground(function(ok)
				urlBox.PlaceholderText = ok and "ใช้รูปที่ตั้งไว้บนสุดของสคริปต์ ✓" or "ไม่มีรูปเริ่มต้น"
			end)
		end },
	})
	styledLabel(t3, {
		Size = UDim2.new(1, -4, 0, 32), Text = "รูปแบบ base64 ใส่ที่ตัวแปร USER_BG_B64 บนสุดของสคริปต์ (วิธีเดิม)", Font = Enum.Font.Gotham,
		TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
	})
end

local adminRows: { [number]: any } = {}
local adminStatusLbl: TextLabel? = nil
local adminSearch = ""

if IS_ADMIN and adminPage then
	local ap = adminPage :: ScrollingFrame

	local tokRow = rowBase(ap, 36)
	local tokBox = make("TextBox", {
		Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -92, 1, -10), BackgroundColor3 = Color3.fromRGB(35, 25, 55),
		Text = adminToken, PlaceholderText = "ADMIN TOKEN", TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = Color3.fromRGB(160, 150, 190),
		Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6, TextXAlignment = Enum.TextXAlignment.Left,
	}, tokRow)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, tokBox)
	local tokBtn = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(70, 26),
		BackgroundColor3 = Color3.fromRGB(60, 210, 120), Text = "บันทึก", TextColor3 = Color3.fromRGB(10, 40, 20),
		Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 6,
	}, tokRow)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, tokBtn)
	tokBtn.Activated:Connect(function()
		adminToken = tokBox.Text:gsub("%s+", "")
		writeTextFile(ADMIN_TOKEN_FILE, adminToken)
		tokBtn.Text = "แล้ว ✓"
		task.delay(1, function() tokBtn.Text = "บันทึก" end)
	end)

	local searchRow = rowBase(ap, 36)
	local searchBox = make("TextBox", {
		Position = UDim2.fromOffset(8, 5), Size = UDim2.new(1, -16, 1, -10), BackgroundColor3 = Color3.fromRGB(35, 25, 55),
		Text = "", PlaceholderText = "🔍 ค้นหาชื่อ / ไอดี", TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = Color3.fromRGB(160, 150, 190),
		Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, ZIndex = 6, TextXAlignment = Enum.TextXAlignment.Left,
	}, searchRow)
	make("UICorner", { CornerRadius = UDim.new(0, 7) }, searchBox)

	adminStatusLbl = make("TextLabel", {
		Size = UDim2.new(1, -4, 0, 18), BackgroundTransparency = 1, Text = "ยังไม่ได้เชื่อมต่อ", TextColor3 = Color3.fromRGB(235, 225, 255),
		Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(), ZIndex = 6,
	}, ap)

	local function matches(rec: any): boolean
		if adminSearch == "" then return true end
		local q = adminSearch:lower()
		return tostring(rec.userId):find(q, 1, true) ~= nil
			or tostring(rec.name):lower():find(q, 1, true) ~= nil
			or tostring(rec.display):lower():find(q, 1, true) ~= nil
	end

	local function applyFilter()
		for _, r in pairs(adminRows) do
			r.frame.Visible = matches(r.rec)
		end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		adminSearch = searchBox.Text
		applyFilter()
	end)

	local function makeRow(rec: any): any
		local f = make("Frame", {
			Size = UDim2.new(1, -4, 0, 82), BackgroundColor3 = Color3.fromRGB(18, 12, 30), BackgroundTransparency = 0.3,
			BorderSizePixel = 0, ZIndex = 5,
		}, ap)
		make("UICorner", { CornerRadius = UDim.new(0, 9) }, f)
		local av = make("ImageLabel", {
			Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = Color3.fromRGB(40, 30, 60),
			Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(rec.userId), ZIndex = 6,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, av)
		local dot = make("Frame", {
			Position = UDim2.fromOffset(38, 38), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Color3.fromRGB(120, 120, 130),
			BorderSizePixel = 0, ZIndex = 8,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		make("UIStroke", { Thickness = 1.5, Color = Color3.fromRGB(18, 12, 30) }, dot)
		local nameL = make("TextLabel", {
			Position = UDim2.fromOffset(56, 6), Size = UDim2.new(1, -64, 0, 18), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6,
		}, f)
		local stL = make("TextLabel", {
			Position = UDim2.fromOffset(56, 24), Size = UDim2.new(1, -64, 0, 14), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(220, 210, 245), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
		}, f)
		local timeL = make("TextLabel", {
			Position = UDim2.fromOffset(56, 38), Size = UDim2.new(1, -64, 0, 14), BackgroundTransparency = 1, Text = "",
			Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Color3.fromRGB(255, 225, 140), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
		}, f)
		local box = make("TextBox", {
			Position = UDim2.fromOffset(8, 54), Size = UDim2.new(1, -96, 0, 22), BackgroundColor3 = Color3.fromRGB(35, 25, 55),
			Text = "1", PlaceholderText = "จำนวนวัน", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Gotham, TextSize = 12, ZIndex = 6,
			ClearTextOnFocus = false,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
		local add = make("TextButton", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 54), Size = UDim2.fromOffset(74, 22),
			BackgroundColor3 = Color3.fromRGB(60, 210, 120), Text = "+ เพิ่มเวลา", TextColor3 = Color3.fromRGB(10, 40, 20),
			Font = Enum.Font.GothamBold, TextSize = 11, ZIndex = 6,
		}, f)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, add)
		local row = { frame = f, dot = dot, nameL = nameL, stL = stL, timeL = timeL, rec = rec }
		add.Activated:Connect(function()
			local days = tonumber(box.Text)
			if not days then return end
			add.Text = "..."
			local res = api("/admin/add", { userId = row.rec.userId, days = days }, true)
			add.Text = (res and res.ok) and "สำเร็จ ✓" or "ผิดพลาด"
			if res and res.ok then
				row.rec.expiresAt = res.expiresAt
				row.rec.baseNow = res.now
				row.rec.baseClock = os.clock()
			end
			task.delay(1.2, function() add.Text = "+ เพิ่มเวลา" end)
		end)
		return row
	end

	local function adminPoll()
		local data = api("/admin/list", {}, true)
		if not data or not data.users then
			if adminStatusLbl then (adminStatusLbl :: TextLabel).Text = "เชื่อมต่อไม่ได้ / TOKEN ไม่ถูกต้อง" end
			return
		end
		local online, running = 0, 0
		for _, u in ipairs(data.users) do
			local r = adminRows[u.userId]
			if not r then
				r = makeRow(u)
				adminRows[u.userId] = r
			end
			r.rec = u
			u.baseNow = data.now
			u.baseClock = os.clock()
			local isOnline = (data.now - u.lastSeen) < Config.PingInterval * 2 + 10
			r.isOnline = isOnline
			r.isRunning = isOnline and u.running == 1
			if isOnline then online += 1 end
			if r.isRunning then running += 1 end
			r.nameL.Text = ("%s  (@%s)"):format(u.display, u.name)
			r.frame.LayoutOrder = 100 + (r.isRunning and 0 or (isOnline and 1000 or 2000)) + (u.userId % 997)
		end
		if adminStatusLbl then
			(adminStatusLbl :: TextLabel).Text = ("ผู้ใช้ทั้งหมด %d • ออนไลน์ %d • กำลังฟาร์ม %d"):format(#data.users, online, running)
		end
		applyFilter()
	end

	task.spawn(function()
		while alive do
			if License.Enabled then pcall(adminPoll) end
			task.wait(5)
		end
	end)
	task.spawn(function()
		while alive do
			for _, r in pairs(adminRows) do
				local u = r.rec
				local remain = u.expiresAt - (u.baseNow + (os.clock() - u.baseClock))
				if u.admin == 1 then
					r.timeL.Text = "แอดมิน (ไม่หมดอายุ)"
				else
					r.timeL.Text = "เหลือ: " .. fmtDur(remain)
				end
				if r.isRunning then
					r.dot.BackgroundColor3 = Color3.fromRGB(60, 210, 120)
					r.stL.Text = "🟢 ออนไลน์ • กำลังรันสคริปต์ฟาร์ม"
				elseif r.isOnline then
					r.dot.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
					r.stL.Text = "🟡 ออนไลน์ • เปิดสคริปต์แต่ยังไม่ได้ฟาร์ม"
				else
					r.dot.BackgroundColor3 = Color3.fromRGB(120, 120, 130)
					r.stL.Text = "⚫ ออฟไลน์ • เห็นล่าสุด " .. fmtDur(math.max(0, u.baseNow + (os.clock() - u.baseClock) - u.lastSeen)) .. "ก่อน"
				end
			end
			task.wait(1)
		end
	end)
	if not License.Enabled then
		(adminStatusLbl :: TextLabel).Text = "ยังไม่ได้ตั้งค่า LicenseUrl (ดูวิธีตั้งค่าในแชท)"
	end
end

-- ฟุตเตอร์สถานะ
local footer = make("Frame", {
	AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 44), BorderSizePixel = 0, ZIndex = 5,
}, frame)
local footerCorner = make("UICorner", {}, footer)
onTheme(function()
	footer.BackgroundColor3 = rowColor()
	footer.BackgroundTransparency = 0.12
	footerCorner.CornerRadius = cornerR()
end)
local statusLabel = styledLabel(footer, {
	Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 11, TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Text = "",
})

showTab("farm")

--------------------------------------------------------------------
-- ปุ่มเปิด/ปิด UI เล็ก ๆ (ลากย้ายได้ แทนปุ่มกากบาท)
--------------------------------------------------------------------
local miniBtn = make("ImageButton", {
	Name = "Toggle", Position = UDim2.new(0, 14, 0, 14), Size = UDim2.fromOffset(60, 60), BorderSizePixel = 0,
	ScaleType = Enum.ScaleType.Crop, ImageTransparency = 1, AutoButtonColor = false, ZIndex = 20,
}, gui)
local miniCorner = make("UICorner", { CornerRadius = UDim.new(0, 18) }, miniBtn)
local miniStroke = make("UIStroke", { Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(1, 1, 1) }, miniBtn)
local miniStrokeGrad = make("UIGradient", { Color = RAINBOW }, miniStroke)
table.insert(rainbowGradients, miniStrokeGrad)
local miniIcon = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 4), BackgroundTransparency = 1, Text = "🍡", TextSize = 24,
	Font = Enum.Font.GothamBold, ZIndex = 22,
}, miniBtn)
local miniName = make("TextLabel", {
	Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -20), BackgroundTransparency = 1, Text = Config.HubName,
	Font = Enum.Font.GothamBlack, TextSize = 9, ZIndex = 22, TextTruncate = Enum.TextTruncate.AtEnd,
}, miniBtn)
local miniNameStroke = make("UIStroke", { Thickness = 1.1, Color = Color3.fromRGB(60, 0, 80) }, miniName)
onTheme(function()
	local hasImg = Theme.UseImage and bgImageId ~= nil
	miniCorner.CornerRadius = UDim.new(0, math.max(8, math.min((Theme.Corner :: number) * 0.7, 22)))
	miniBtn.BackgroundColor3 = Theme.Accent
	miniBtn.BackgroundTransparency = 0.05
	miniBtn.ImageTransparency = hasImg and 0 or 1
	miniIcon.Visible = Theme.Mode ~= "plain"
	miniIcon.TextTransparency = hasImg and 1 or 0
	miniName.TextColor3 = (hasImg or lum(Theme.Accent) < 0.6) and Color3.new(1, 1, 1) or Color3.fromRGB(60, 30, 80)
	miniNameStroke.Enabled = hasImg
	miniStroke.Thickness = Theme.Mode == "plain" and 1.5 or 2.5
	miniStrokeGrad.Enabled = Theme.Rainbow
	miniStroke.Color = Theme.Rainbow and Color3.new(1, 1, 1) or Theme.Border
	if bgImageId then miniBtn.Image = bgImageId :: string end
end)
bounceify(miniBtn)

-- เปิด/ปิดหน้าต่างพร้อมแอนิเมชันเด้ง
local winOpen = true
local winToken = 0
local function setWindowVisible(v: boolean)
	winOpen = v
	winToken += 1
	local my = winToken
	if v then
		frame.Visible = true
		if Theme.Anim then
			winScale.Scale = 0.6
			tween(winScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			winScale.Scale = 1
		end
	else
		if Theme.Anim then
			tween(winScale, 0.2, { Scale = 0.6 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.delay(0.22, function()
				if my == winToken then frame.Visible = false end
			end)
		else
			frame.Visible = false
		end
	end
end

local function makeDraggable(handle: GuiObject, target: GuiObject, onClick: (() -> ())?)
	local dragging, dragStart, startPos, moved = false, Vector2.zero, target.Position, 0
	table.insert(connections, handle.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = 0
			dragStart = Vector2.new(i.Position.X, i.Position.Y)
			startPos = target.Position
		end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(i: InputObject)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = Vector2.new(i.Position.X, i.Position.Y) - dragStart
			moved = math.max(moved, d.Magnitude)
			if moved > 6 then
				target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end))
	table.insert(connections, UserInputService.InputEnded:Connect(function(i: InputObject)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if moved <= 6 and onClick then onClick() end
		end
	end))
end
makeDraggable(dragZone, frame)
makeDraggable(miniBtn, miniBtn, function() setWindowVisible(not winOpen) end)

-- เปิดหน้าต่างครั้งแรกให้เด้งเข้ามา
if Theme.Anim then
	winScale.Scale = 0.6
	tween(winScale, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
end

task.spawn(function() reloadBackground(nil) end)

table.insert(connections, RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if Theme.Rainbow then
		local rot = (t * 70) % 360
		for _, g in ipairs(rainbowGradients) do g.Rotation = rot end
	end
	if Theme.Mode ~= "plain" and frame.Visible then
		for i, s in ipairs(sparkles) do
			s.TextTransparency = 0.15 + 0.4 * (0.5 + 0.5 * math.sin(t * 2.2 + i * 1.7))
			s.Position = UDim2.new(1, -150 - i * 22, 0, 12 + math.floor(math.sin(t * 1.6 + i) * 2.5 + 0.5))
		end
	end
end))

task.spawn(function()
	while alive do
		pcall(function()
			local lic = ""
			if License.Enabled then
				lic = License.Admin and " • สิทธิ์: แอดมิน" or (" • เหลือ: " .. fmtDur(licenseRemaining()))
			end
			statusLabel.Text = ("🌸 %s\nเลเวล %d%s"):format(State.Status, getLevel(), lic)
		end)
		task.wait(0.25)
	end
end)
end
buildUI()



--------------------------------------------------------------------
-- เชื่อม Loop
--------------------------------------------------------------------
task.spawn(function()
	while alive do
		pcall(scanWorld)
		task.wait(15)
	end
end)

if Enemies then
	table.insert(connections, Enemies.ChildAdded:Connect(function(c)
		task.spawn(function()
			local t0 = os.clock()
			while c.Parent and not c:GetAttribute("SpawnName") and os.clock() - t0 < 1 do task.wait() end
			local nm = c:GetAttribute("SpawnName")
			local tgt = State.Target
			local want = (tgt and nm == tgt.Name) or (State.AutoSaber and nm == Config.SaberBossName and saberDoorOpen() == true)
			if not want or not State.Enabled then return end
			local er = c:WaitForChild("HumanoidRootPart", 1.5)
			local eh = c:FindFirstChildOfClass("Humanoid")
			if er and eh and eh.Health > 0 then setEnemyRef(c) end
		end)
	end))
end

pcall(function()
	local vu = game:GetService("VirtualUser")
	table.insert(connections, LocalPlayer.Idled:Connect(function()
		vu:CaptureController()
		vu:ClickButton2(Vector2.new())
	end))
end)

if LOW_LAG_ON_RUN then task.spawn(applyLowLag) end
task.spawn(priorityLoop)
task.spawn(attackLoop)

table.insert(connections, RunService.Heartbeat:Connect(function()
	local ok, err = pcall(function()
		moveStep()
		updateWater()
		updateAntiFall()
	end)
	if not ok then warn("[AutoFarm:heartbeat]", err) end
end))

genv.__PR_AUTOFARM = {
	Destroy = function()
		alive = false
		State.Enabled = false
		State.HoldPosition = nil
		for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
		pcall(function() gui:Destroy() end)
		pcall(function() waterPart:Destroy() end)
		pcall(function() anchorPart:Destroy() end)
		pcall(function() espGui:Destroy() end)
		pcall(function() X.dashGui:Destroy() end)
		pcall(function() RunService:Set3dRenderingEnabled(true) end)
	end,
}
