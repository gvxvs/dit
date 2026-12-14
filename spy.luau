-- Remote Spy by LS Hub
-- Requires executor with hookmetamethod / getrawmetatable + setreadonly + newcclosure

-- Notifikasi native Roblox (muncul tanpa WindUI)
local function rbxNotif(title, text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title    = title,
            Text     = text,
            Duration = 5,
        })
    end)
end

rbxNotif("LS Spy", "Loading WindUI...")

local WindUI
do
    local ok, result = pcall(function()
        local src = game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua")
        return loadstring(src)()
    end)
    if ok and result then
        WindUI = result
        rbxNotif("LS Spy", "WindUI loaded!")
    else
        rbxNotif("LS Spy", "WindUI GAGAL: " .. tostring(result))
        error("[LS Spy] WindUI gagal load: " .. tostring(result))
    end
end

-- ═══════════════════════════════════════
--  STATE
-- ═══════════════════════════════════════
local Logs       = {}
local Blacklist  = {}
local MaxLogs    = 300
local FilterText = ""
local Paused     = false

-- ═══════════════════════════════════════
--  HELPERS
-- ═══════════════════════════════════════
local function serialize(v, depth)
    depth = depth or 0
    if depth > 3 then return "..." end
    local t = typeof(v)
    if t == "string"   then return '"' .. v:sub(1, 50):gsub("\n","\\n") .. '"' end
    if t == "number"   then return tostring(v) end
    if t == "boolean"  then return tostring(v) end
    if t == "nil"      then return "nil" end
    if t == "Instance" then return v.ClassName .. '("' .. v.Name .. '")' end
    if t == "table"    then
        local parts = {}
        for k, val in pairs(v) do
            table.insert(parts, tostring(k) .. "=" .. serialize(val, depth + 1))
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    if t == "Vector3"  then return ("V3(%.2f,%.2f,%.2f)"):format(v.X, v.Y, v.Z) end
    if t == "CFrame"   then return ("CF(%.1f,%.1f,%.1f)"):format(v.X, v.Y, v.Z) end
    if t == "Color3"   then return ("RGB(%d,%d,%d)"):format(v.R*255, v.G*255, v.B*255) end
    if t == "Vector2"  then return ("V2(%.2f,%.2f)"):format(v.X, v.Y) end
    if t == "UDim2"    then return tostring(v) end
    return t
end

local function argsToString(args)
    local parts = {}
    for i = 1, #args do parts[i] = serialize(args[i]) end
    return table.concat(parts, ", ")
end

local function timestamp()
    local t = os.date("*t")
    return ("%02d:%02d:%02d"):format(t.hour, t.min, t.sec)
end

local function addLog(logType, remote, args)
    if Paused then return end
    local name = remote:GetFullName()
    if Blacklist[remote.Name] or Blacklist[name] then return end

    table.insert(Logs, 1, {
        type = logType,
        name = remote.Name,
        full = name,
        args = argsToString(args),
        time = timestamp(),
    })
    if #Logs > MaxLogs then table.remove(Logs) end
end

-- ═══════════════════════════════════════
--  HOOK
-- ═══════════════════════════════════════
local hooked = false
local function hookRemotes()
    if hooked then return end
    hooked = true

    if hookmetamethod then
        local original
        original = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            -- pcall supaya error spy tidak memblokir aksi game
            pcall(function()
                local args = {...}
                if method == "FireServer" and self:IsA("RemoteEvent") then
                    addLog("FireServer", self, args)
                elseif method == "InvokeServer" and self:IsA("RemoteFunction") then
                    addLog("InvokeServer", self, args)
                elseif method == "FireAllClients" and self:IsA("RemoteEvent") then
                    addLog("FireAllClients", self, args)
                elseif method == "FireClient" and self:IsA("RemoteEvent") then
                    addLog("FireClient", self, args)
                end
            end)
            return original(self, ...)
        end))

    elseif getrawmetatable and setreadonly then
        local mt  = getrawmetatable(game)
        local old = mt.__namecall
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            local method = getnamecallmethod()
            pcall(function()
                local args = {...}
                if method == "FireServer" and self:IsA("RemoteEvent") then
                    addLog("FireServer", self, args)
                elseif method == "InvokeServer" and self:IsA("RemoteFunction") then
                    addLog("InvokeServer", self, args)
                end
            end)
            return old(self, ...)
        end)
        setreadonly(mt, true)
    else
        warn("[RemoteSpy] Executor tidak mendukung hook!")
    end

    -- Hook server→client signals
    task.spawn(function()
        local function watchRemote(r)
            if r:IsA("RemoteEvent") then
                r.OnClientEvent:Connect(function(...)
                    addLog("OnClientEvent", r, {...})
                end)
            end
        end
        for _, v in ipairs(game:GetDescendants()) do pcall(watchRemote, v) end
        game.DescendantAdded:Connect(function(v) pcall(watchRemote, v) end)
    end)
end

hookRemotes()

-- ═══════════════════════════════════════
--  WINDOW
-- ═══════════════════════════════════════
local Window = WindUI:CreateWindow({
    Title         = "LS Hub - Remote Spy",
    Author        = "developed by Louissxe",
    Folder        = "LSHub-RemoteSpy",
    Icon          = "search",
    Transparent   = true,
    NewElements   = true,
    Size          = UDim2.fromOffset(620, 420),
    ToggleKey     = Enum.KeyCode.G,
    HideSearchBar = false,
    Topbar = {
        Height      = 44,
        ButtonsType = "Default",
    },
    OpenButton = {
        Title           = "Remote Spy",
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

-- ─── Tab: Spy ─────────────────────────
local TabSpy = Window:Tab({
    Title = "Spy",
    Icon  = "search",
})

-- Status (Paragraph bukan Label)
local ParagraphCount = TabSpy:Paragraph({
    Title = "Log: 0  |  Status: Aktif",
    Desc  = "Filter: semua",
})

TabSpy:Input({
    Title       = "Filter nama remote",
    Placeholder = "Ketik nama remote...",
    Callback    = function(v)
        FilterText = v:lower()
    end,
})

TabSpy:Toggle({
    Title    = "Pause Logging",
    Value    = false,  -- bukan Default
    Callback = function(v)
        Paused = v
    end,
})

TabSpy:Divider()

-- Slot log (Paragraph bukan Label)
local LogSlots = {}
local MaxVisible = 12
for i = 1, MaxVisible do
    LogSlots[i] = TabSpy:Paragraph({ Title = "", Desc = "" })
end

local function refreshLogUI()
    local visible = {}
    for _, entry in ipairs(Logs) do
        local match = FilterText == "" or entry.name:lower():find(FilterText, 1, true)
        if match then
            table.insert(visible, entry)
            if #visible >= MaxVisible then break end
        end
    end

    local typeIcon = {
        FireServer     = "[S>C]",
        InvokeServer   = "[INV]",
        FireAllClients = "[S>A]",
        FireClient     = "[S>1]",
        OnClientEvent  = "[C<S]",
        OnClientInvoke = "[C<I]",
    }

    for i = 1, MaxVisible do
        local e = visible[i]
        if e then
            local icon = typeIcon[e.type] or "[???]"
            LogSlots[i]:SetTitle(("%s %s  [%s]"):format(icon, e.name, e.time))
            LogSlots[i]:SetDesc(e.args ~= "" and e.args or "(no args)")
        else
            LogSlots[i]:SetTitle("")
            LogSlots[i]:SetDesc("")
        end
    end

    ParagraphCount:SetTitle(("Log: %d  |  %s"):format(
        #Logs, Paused and "⏸ PAUSE" or "▶ Aktif"
    ))
    ParagraphCount:SetDesc("Filter: " .. (FilterText ~= "" and FilterText or "semua"))
end

task.spawn(function()
    while true do
        task.wait(0.5)
        pcall(refreshLogUI)
    end
end)

TabSpy:Divider()

TabSpy:Button({
    Title    = "Copy Log Teratas",
    Icon     = "copy",
    Callback = function()
        for _, entry in ipairs(Logs) do
            local match = FilterText == "" or entry.name:lower():find(FilterText, 1, true)
            if match then
                if setclipboard then
                    setclipboard(("[%s] %s  =>  %s"):format(entry.type, entry.full, entry.args))
                    WindUI:Notify({ Title = "Copied!", Content = entry.name, Duration = 2 })
                end
                break
            end
        end
    end,
})

TabSpy:Button({
    Title    = "Copy Semua Log",
    Icon     = "clipboard-list",
    Callback = function()
        local lines = {}
        for _, entry in ipairs(Logs) do
            local match = FilterText == "" or entry.name:lower():find(FilterText, 1, true)
            if match then
                table.insert(lines, ("[%s][%s] %s  =>  %s"):format(
                    entry.type, entry.time, entry.full, entry.args))
            end
        end
        if setclipboard then
            setclipboard(table.concat(lines, "\n"))
            WindUI:Notify({ Title = "Copied!", Content = #lines .. " log disalin", Duration = 2 })
        end
    end,
})

TabSpy:Button({
    Title    = "Clear Log",
    Icon     = "trash",
    Callback = function()
        Logs = {}
        refreshLogUI()
    end,
})

TabSpy:Divider()

TabSpy:Button({
    Title    = "Save ke JSON",
    Icon     = "save",
    Callback = function()
        local hs = game:GetService("HttpService")
        local arr = {}
        for _, e in ipairs(Logs) do
            table.insert(arr, {
                type = e.type,
                name = e.name,
                full = e.full,
                args = e.args,
                time = e.time,
            })
        end
        local ok, json = pcall(function() return hs:JSONEncode(arr) end)
        if not ok then
            WindUI:Notify({ Title = "Error", Content = "JSONEncode gagal", Duration = 3 })
            return
        end

        -- Coba tulis ke beberapa path (Delta Android simpan di workspace-nya)
        local paths = {
            "spy_logs.json",                               -- Delta workspace (relatif)
            "workspace/spy_logs.json",
        }
        local saved = false
        for _, path in ipairs(paths) do
            local ok2 = pcall(function() writefile(path, json) end)
            if ok2 then
                saved = true
                WindUI:Notify({
                    Title   = "Tersimpan!",
                    Content = path .. " (" .. #arr .. " log)",
                    Duration = 4,
                })
                break
            end
        end
        if not saved then
            -- Fallback: copy ke clipboard
            if setclipboard then
                setclipboard(json)
                WindUI:Notify({
                    Title   = "writefile gagal",
                    Content = "JSON disalin ke clipboard",
                    Duration = 4,
                })
            else
                WindUI:Notify({ Title = "Error", Content = "writefile & clipboard tidak tersedia", Duration = 3 })
            end
        end
    end,
})

-- ─── Tab: Blacklist ────────────────────
local TabBL = Window:Tab({
    Title = "Blacklist",
    Icon  = "shield-off",
})

TabBL:Paragraph({
    Title = "Blacklist Remote",
    Desc  = "Remote yang di-blacklist tidak akan dicatat",
})

local BlacklistInput = ""
TabBL:Input({
    Title       = "Nama Remote",
    Placeholder = "misal: Heartbeat, Ping...",
    Callback    = function(v)
        BlacklistInput = v
    end,
})

TabBL:Button({
    Title    = "Tambah ke Blacklist",
    Icon     = "plus",
    Callback = function()
        if BlacklistInput ~= "" then
            Blacklist[BlacklistInput] = true
            WindUI:Notify({ Title = "Blacklisted", Content = BlacklistInput, Duration = 2 })
            BlacklistInput = ""
        end
    end,
})

TabBL:Button({
    Title    = "Tambah Default Noisy Remotes",
    Icon     = "list-filter",
    Callback = function()
        local defaults = {
            "Heartbeat","RenderStepped","Stepped",
            "ReplicateCharacter","PlayerChatted",
            "UpdateClientData","Ping","SyncTime",
            "UpdateHumanoidState","AnimationRequest",
        }
        for _, n in ipairs(defaults) do Blacklist[n] = true end
        WindUI:Notify({ Title = "Ditambahkan", Content = #defaults .. " default remotes", Duration = 3 })
    end,
})

TabBL:Button({
    Title    = "Reset Blacklist",
    Icon     = "rotate-ccw",
    Callback = function()
        Blacklist = {}
        WindUI:Notify({ Title = "Reset", Content = "Blacklist dikosongkan", Duration = 2 })
    end,
})

-- ─── Tab: Info ─────────────────────────
local TabInfo = Window:Tab({
    Title = "Info",
    Icon  = "info",
})

TabInfo:Paragraph({ Title = "[S>C] FireServer",     Desc = "Client kirim ke server" })
TabInfo:Paragraph({ Title = "[INV] InvokeServer",   Desc = "Client request + tunggu response" })
TabInfo:Paragraph({ Title = "[S>A] FireAllClients", Desc = "Server kirim ke semua client" })
TabInfo:Paragraph({ Title = "[S>1] FireClient",     Desc = "Server kirim ke 1 client" })
TabInfo:Paragraph({ Title = "[C<S] OnClientEvent",  Desc = "Server kirim event ke client ini" })
TabInfo:Divider()
TabInfo:Paragraph({ Title = "Tips",
    Desc = "Blacklist noisy remotes dulu → main game → Copy Semua Log → paste ke chat" })

TabInfo:Button({
    Title    = "Print ke Console",
    Icon     = "terminal",
    Callback = function()
        for _, entry in ipairs(Logs) do
            print(("[%s][%s] %s  =>  %s"):format(entry.type, entry.time, entry.full, entry.args))
        end
        WindUI:Notify({ Title = "Done", Content = #Logs .. " log di-print ke console", Duration = 2 })
    end,
})
