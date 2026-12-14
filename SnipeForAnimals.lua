-- LS Hub - Snipe For Animals
-- Auto Farm by Louissxe
-- Remotes: HerdShoot(id, true), ShotFx(Vector3), HerdSpawn listener

local WindUI
do
    local ok, r = pcall(function() return require("./src/Init") end)
    WindUI = ok and r or loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
end

-- ═══════════════════════════════════
--  SERVICES & REMOTES
-- ═══════════════════════════════════
local RS      = game:GetService("ReplicatedStorage")
local Remotes = RS:WaitForChild("Remotes", 10)

assert(Remotes, "[LS Hub] Folder Remotes tidak ditemukan!")

local HerdShoot = Remotes:WaitForChild("HerdShoot", 5)
local ShotFx    = Remotes:WaitForChild("ShotFx",    5)
local HerdSpawn = Remotes:WaitForChild("HerdSpawn", 5)
local HerdWatch = Remotes:WaitForChild("HerdWatch", 5)

-- ═══════════════════════════════════
--  STATE
-- ═══════════════════════════════════
local AutoShoot    = false
local ShootDelay   = 0.15   -- detik antar tembakan
local AnimalTimeout = 25    -- detik sebelum ID dianggap hilang
local TotalShot    = 0
local TotalCaught  = 0

local ActiveAnimals = {}    -- [id] = true

-- ═══════════════════════════════════
--  INIT: daftar herd ke server
-- ═══════════════════════════════════
pcall(function()
    HerdWatch:FireServer({1, 2, 3, 4, 5})
end)

-- ═══════════════════════════════════
--  TRACK ANIMALS dari HerdSpawn
-- ═══════════════════════════════════
HerdSpawn.OnClientEvent:Connect(function(data)
    if type(data) == "table" and data.Id then
        ActiveAnimals[data.Id] = true
        -- Hapus setelah timeout
        task.delay(AnimalTimeout, function()
            ActiveAnimals[data.Id] = nil
        end)
    end
end)

-- ═══════════════════════════════════
--  AUTO SHOOT LOOP
-- ═══════════════════════════════════
local function randomShotPos()
    -- Posisi tembak acak di area map (dari data log)
    return Vector3.new(
        math.random(-5, 15),
        math.random(-19, -14),
        math.random(70, 85)
    )
end

task.spawn(function()
    while true do
        task.wait(ShootDelay)
        if AutoShoot then
            for id in pairs(ActiveAnimals) do
                local ok = pcall(function()
                    HerdShoot:FireServer(id, true)
                    ShotFx:FireServer(randomShotPos())
                end)
                if ok then
                    TotalShot += 1
                end
            end
        end
    end
end)

-- ═══════════════════════════════════
--  WINDOW
-- ═══════════════════════════════════
local Window = WindUI:CreateWindow({
    Title         = "LS Hub - Snipe For Animals",
    Author        = "developed by Louissxe",
    Folder        = "LSHub-SnipeAnimals",
    Icon          = "crosshair",
    Transparent   = true,
    NewElements   = true,
    Size          = UDim2.fromOffset(580, 380),
    ToggleKey     = Enum.KeyCode.G,
    HideSearchBar = false,
    Topbar = {
        Height      = 44,
        ButtonsType = "Default",
    },
    OpenButton = {
        Title           = "Open LS Hub",
        CornerRadius    = UDim.new(0.3, 0),
        StrokeThickness = 3,
        Enabled         = true,
        Draggable       = true,
        OnlyMobile      = false,
        Color           = ColorSequence.new(
            Color3.fromRGB(107, 49, 255),
            Color3.fromRGB(215, 48, 221)
        ),
    },
})

-- ─── Tab: Auto Farm ───────────────
local TabFarm = Window:Tab({
    Title = "Auto Farm",
    Icon  = "crosshair",
})

-- Status display
local ParagraphStatus = TabFarm:Paragraph({
    Title = "Status: OFF",
    Desc  = "Animals tracked: 0  |  Shot: 0",
})

-- Auto refresh status
task.spawn(function()
    while true do
        task.wait(0.5)
        local count = 0
        for _ in pairs(ActiveAnimals) do count += 1 end
        pcall(function()
            ParagraphStatus:SetTitle(("Status: %s"):format(AutoShoot and "▶ ON" or "⏸ OFF"))
            ParagraphStatus:SetDesc(("Animals tracked: %d  |  Total shot: %d"):format(count, TotalShot))
        end)
    end
end)

TabFarm:Toggle({
    Title    = "Auto Shoot",
    Value    = false,
    Callback = function(v)
        AutoShoot = v
        WindUI:Notify({
            Title   = v and "Auto Shoot ON" or "Auto Shoot OFF",
            Content = v and "Menembak semua hewan otomatis" or "Dihentikan",
            Duration = 2,
        })
    end,
})

TabFarm:Slider({
    Title    = "Shoot Delay (detik)",
    Value    = 15,
    Range    = {5, 100},
    Callback = function(v)
        ShootDelay = v / 100  -- 0.05 - 1.00 detik
    end,
})

TabFarm:Slider({
    Title    = "Animal Timeout (detik)",
    Value    = 25,
    Range    = {5, 60},
    Callback = function(v)
        AnimalTimeout = v
    end,
})

TabFarm:Divider()

TabFarm:Button({
    Title    = "Clear Animal List",
    Icon     = "trash",
    Callback = function()
        ActiveAnimals = {}
        WindUI:Notify({ Title = "Cleared", Content = "Animal list dikosongkan", Duration = 2 })
    end,
})

TabFarm:Button({
    Title    = "Re-register HerdWatch",
    Icon     = "rotate-ccw",
    Callback = function()
        pcall(function()
            HerdWatch:FireServer({1, 2, 3, 4, 5})
        end)
        WindUI:Notify({ Title = "Done", Content = "HerdWatch dikirim ulang", Duration = 2 })
    end,
})

-- ─── Tab: Info ────────────────────
local TabInfo = Window:Tab({
    Title = "Info",
    Icon  = "info",
})

TabInfo:Paragraph({
    Title = "Cara Kerja",
    Desc  = "Script menangkap ID hewan dari HerdSpawn lalu otomatis menembak pakai HerdShoot(id, true)",
})
TabInfo:Paragraph({
    Title = "HerdShoot",
    Desc  = "FireServer(id: number, true) — tembak hewan dengan ID tertentu",
})
TabInfo:Paragraph({
    Title = "HerdSpawn",
    Desc  = "OnClientEvent — server kirim data hewan baru setiap spawn",
})
TabInfo:Paragraph({
    Title = "Tips",
    Desc  = "Kalau auto shoot tidak jalan, coba klik Re-register HerdWatch dulu",
})
TabInfo:Divider()
TabInfo:Paragraph({
    Title = "⚠️ Catatan",
    Desc  = "Server mungkin punya rate limit — jangan set delay terlalu kecil atau bisa kick",
})
