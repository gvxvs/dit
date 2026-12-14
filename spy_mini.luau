-- Remote Spy MINI - tanpa WindUI
-- Blacklist HerdSpawn dulu, main sebentar, lalu ketik di chat: /save

local Logs      = {}
local Blacklist = { HerdSpawn = false }  -- ganti true buat blacklist
local Paused    = false

-- ── Serializer ──────────────────────────────────────────────
local function ser(v, d)
    d = d or 0
    if d > 4 then return "..." end
    local t = typeof(v)
    if t == "string"   then return '"'..v:sub(1,80)..'"' end
    if t == "number"   then return tostring(math.floor(v*1000)/1000) end
    if t == "boolean"  then return tostring(v) end
    if t == "nil"      then return "nil" end
    if t == "Instance" then return v.ClassName..'("'..v.Name..'")' end
    if t == "Vector3"  then return ("V3(%.2f,%.2f,%.2f)"):format(v.X,v.Y,v.Z) end
    if t == "CFrame"   then return ("CF(%.1f,%.1f,%.1f)"):format(v.X,v.Y,v.Z) end
    if t == "table" then
        local p = {}
        for k, val in pairs(v) do
            table.insert(p, tostring(k).."="..ser(val, d+1))
        end
        return "{"..table.concat(p,", ").."}"
    end
    return t
end

local function addLog(logType, remote, args)
    if Paused then return end
    local name = remote.Name
    if Blacklist[name] then return end
    local parts = {}
    for _, a in ipairs(args) do table.insert(parts, ser(a)) end
    table.insert(Logs, {
        type = logType,
        name = name,
        full = remote:GetFullName(),
        args = table.concat(parts, " | "),
        time = os.clock(),
    })
    if #Logs > 500 then table.remove(Logs, 1) end
end

-- ── Notifikasi ringkas ───────────────────────────────────────
local function notif(title, text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification",{
            Title = title, Text = text, Duration = 4
        })
    end)
end

-- ── Save ke file / clipboard ─────────────────────────────────
local function saveAll()
    local hs = game:GetService("HttpService")
    local arr = {}
    for _, e in ipairs(Logs) do
        table.insert(arr, { type=e.type, name=e.name, full=e.full, args=e.args })
    end
    local ok, json = pcall(function() return hs:JSONEncode(arr) end)
    if not ok then json = "JSONEncode gagal: "..tostring(json) end

    -- coba writefile
    local saved = false
    for _, path in ipairs({"spy_logs.json","workspace/spy_logs.json"}) do
        if pcall(function() writefile(path, json) end) then
            notif("Saved!", path.." ("..#arr.." log)")
            saved = true
            break
        end
    end
    if not saved then
        if setclipboard then
            setclipboard(json)
            notif("Clipboard!", #arr.." log disalin")
        else
            notif("Gagal", "writefile & clipboard tidak ada")
        end
    end
end

-- ── Hook ────────────────────────────────────────────────────
if hookmetamethod then
    local orig
    orig = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local m = getnamecallmethod()
        pcall(function()
            local a = {...}
            if m == "FireServer" and self:IsA("RemoteEvent") then
                addLog("FS", self, a)
            elseif m == "InvokeServer" and self:IsA("RemoteFunction") then
                addLog("INV", self, a)
            elseif m == "FireAllClients" and self:IsA("RemoteEvent") then
                addLog("FAC", self, a)
            elseif m == "FireClient" and self:IsA("RemoteEvent") then
                addLog("FC", self, a)
            end
        end)
        return orig(self, ...)
    end))
elseif getrawmetatable and setreadonly then
    local mt = getrawmetatable(game)
    local old = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local m = getnamecallmethod()
        pcall(function()
            local a = {...}
            if m == "FireServer" and self:IsA("RemoteEvent") then
                addLog("FS", self, a)
            elseif m == "InvokeServer" and self:IsA("RemoteFunction") then
                addLog("INV", self, a)
            end
        end)
        return old(self, ...)
    end)
    setreadonly(mt, true)
end

-- Hook OnClientEvent
task.spawn(function()
    local function watch(r)
        if r:IsA("RemoteEvent") then
            r.OnClientEvent:Connect(function(...)
                addLog("OC", r, {...})
            end)
        end
    end
    for _, v in ipairs(game:GetDescendants()) do pcall(watch, v) end
    game.DescendantAdded:Connect(function(v) pcall(watch, v) end)
end)

-- ── Chat command /save ───────────────────────────────────────
local lp = game:GetService("Players").LocalPlayer
lp.Chatted:Connect(function(msg)
    local m = msg:lower()
    if m == "/save" then
        saveAll()
    elseif m == "/pause" then
        Paused = not Paused
        notif("Spy", Paused and "PAUSED" or "RESUMED")
    elseif m == "/clear" then
        Logs = {}
        notif("Spy", "Log cleared")
    elseif m:sub(1,3) == "/bl" then
        local name = msg:sub(5)
        if name ~= "" then
            Blacklist[name] = true
            notif("Blacklist", name)
        end
    end
end)

-- ── Simple GUI button (layar pojok kiri bawah) ───────────────
local sg = game:GetService("StarterGui")
pcall(function()
    local lp2 = game:GetService("Players").LocalPlayer
    local pg   = lp2:WaitForChild("PlayerGui")

    local screen = Instance.new("ScreenGui")
    screen.Name = "SpyMini"
    screen.ResetOnSpawn = false
    screen.Parent = pg

    local function makeBtn(text, posY, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 110, 0, 36)
        btn.Position = UDim2.new(0, 8, 1, posY)
        btn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
        btn.TextColor3 = Color3.fromRGB(220, 220, 220)
        btn.Text = text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.BorderSizePixel = 0
        btn.Parent = screen
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        btn.MouseButton1Click:Connect(cb)
        return btn
    end

    makeBtn("💾 Save JSON",  -44, saveAll)
    makeBtn("⏸ Pause/Play", -88, function()
        Paused = not Paused
        notif("Spy", Paused and "PAUSED" or "RESUMED")
    end)
    makeBtn("🗑 Clear Log",  -132, function()
        Logs = {}
        notif("Spy", "Cleared ("..#Logs.." log)")
    end)

    -- Counter
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 110, 0, 24)
    lbl.Position = UDim2.new(0, 8, 1, -156)
    lbl.BackgroundTransparency = 1
    lbl.TextColor3 = Color3.fromRGB(180, 180, 180)
    lbl.Text = "Spy: 0 log"
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.Parent = screen

    task.spawn(function()
        while task.wait(0.5) do
            lbl.Text = ("Spy: %d log%s"):format(#Logs, Paused and " [PAUSE]" or "")
        end
    end)
end)

notif("LS Spy Mini", "Aktif! Ketik /save atau tekan tombol")
