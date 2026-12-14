-- Remote Spy by LS Hub
-- Requires executor with getrawmetatable, setreadonly, newcclosure, hookmetamethod support

local WindUI
do
    local ok, result = pcall(function()
        return require("./src/Init")
    end)
    if ok then
        WindUI = result
    else
        WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
    end
end

-- ═══════════════════════════════════════
--  STATE
-- ═══════════════════════════════════════
local Logs       = {}       -- { type, name, args, time }
local Blacklist  = {}       -- name → true
local MaxLogs    = 500
local FilterText = ""
local Paused     = false

local LogAdded   = Instance.new("BindableEvent")

-- ═══════════════════════════════════════
--  HELPERS
-- ═══════════════════════════════════════
local function serialize(v, depth)
    depth = depth or 0
    if depth > 3 then return "..." end
    local t = typeof(v)
    if t == "string"   then return '"' .. v:sub(1, 60):gsub("\n","\\n") .. '"' end
    if t == "number"   then return tostring(v) end
    if t == "boolean"  then return tostring(v) end
    if t == "nil"      then return "nil" end
    if t == "Instance" then return v.ClassName .. ' "' .. v.Name .. '"' end
    if t == "table"    then
        local parts = {}
        for k, val in pairs(v) do
            table.insert(parts, tostring(k) .. "=" .. serialize(val, depth + 1))
            if #parts >= 8 then table.insert(parts, "...") break end
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    if t == "Vector3"  then return ("V3(%.2f,%.2f,%.2f)"):format(v.X, v.Y, v.Z) end
    if t == "CFrame"   then return ("CF(%.1f,%.1f,%.1f)"):format(v.X, v.Y, v.Z) end
    if t == "Color3"   then return ("RGB(%d,%d,%d)"):format(v.R*255, v.G*255, v.B*255) end
    if t == "Enum"     or t == "EnumItem" then return tostring(v) end
    if t == "UDim2"    then return tostring(v) end
    if t == "Vector2"  then return ("V2(%.2f,%.2f)"):format(v.X, v.Y) end
    return t
end

local function argsToString(args)
    local parts = {}
    for i = 1, #args do
        parts[i] = serialize(args[i])
    end
    return table.concat(parts, ", ")
end

local function timestamp()
    return ("%02d:%02d:%02d"):format(
        os.date("*t").hour,
        os.date("*t").min,
        os.date("*t").sec
    )
end

local function addLog(logType, remote, args)
    if Paused then return end
    local name = remote:GetFullName()

    -- blacklist check
    if Blacklist[remote.Name] or Blacklist[name] then return end

    -- filter check (applied at capture time for performance)
    local entry = {
        type = logType,
        name = remote.Name,
        full = name,
        args = argsToString(args),
        raw  = args,
        time = timestamp(),
    }

    table.insert(Logs, 1, entry)
    if #Logs > MaxLogs then table.remove(Logs) end

    LogAdded:Fire(entry)
end

-- ═══════════════════════════════════════
--  HOOK  (uses hookmetamethod if available, else raw mt patch)
-- ═══════════════════════════════════════
local hooked = false

local function hookRemotes()
    if hooked then return end
    hooked = true

    -- Method 1: hookmetamethod (most executors)
    if hookmetamethod then
        hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            local method = getnamecallmethod()
            local args   = {...}

            if method == "FireServer" and self:IsA("RemoteEvent") then
                addLog("FireServer", self, args)
            elseif method == "InvokeServer" and self:IsA("RemoteFunction") then
                addLog("InvokeServer", self, args)
            elseif method == "FireAllClients" and self:IsA("RemoteEvent") then
                addLog("FireAllClients", self, args)
            elseif method == "FireClient" and self:IsA("RemoteEvent") then
                addLog("FireClient", self, args)
            end

            return hookmetamethod(game, "__namecall")(self, ...)
        end))

    -- Method 2: raw metatable patch
    elseif getrawmetatable and setreadonly then
        local mt = getrawmetatable(game)
        local old = mt.__namecall
        setreadonly(mt, false)
        mt.__namecall = newcclosure(function(self, ...)
            local method = getnamecallmethod()
            local args   = {...}

            if method == "FireServer" and pcall(function() return self:IsA("RemoteEvent") end) then
                addLog("FireServer", self, args)
            elseif method == "InvokeServer" and pcall(function() return self:IsA("RemoteFunction") end) then
                addLog("InvokeServer", self, args)
            end

            return old(self, ...)
        end)
        setreadonly(mt, true)
    else
        warn("[RemoteSpy] Executor tidak mendukung hook metatable!")
    end

    -- Hook OnClientEvent & OnClientInvoke via signal wrap
    -- Scan seluruh game tree untuk Remote
    task.spawn(function()
        local function watchRemote(r)
            if r:IsA("RemoteEvent") then
                r.OnClientEvent:Connect(function(...)
                    addLog("OnClientEvent", r, {...})
                end)
            elseif r:IsA("RemoteFunction") then
                local orig = r.OnClientInvoke
                r.OnClientInvoke = function(...)
                    addLog("OnClientInvoke", r, {...})
                    if orig then return orig(...) end
                end
            end
        end

        local function scanDescendants(obj)
            for _, v in ipairs(obj:GetDescendants()) do
                pcall(watchRemote, v)
            end
            obj.DescendantAdded:Connect(function(v)
                pcall(watchRemote, v)
            end)
        end

        scanDescendants(game)
    end)
end

hookRemotes()

-- ═══════════════════════════════════════
--  UI
-- ═══════════════════════════════════════
local Window = WindUI:CreateWindow({
    Title       = "LS Hub - Remote Spy",
    Author      = "developed by Louissxe",
    Folder      = "LSHub-RemoteSpy",
    Icon        = "rbxassetid://71378712183818",
    Transparent = true,
    IconSize    = 24,
    NewElements = true,
    Size        = UDim2.fromOffset(620, 420),
    ToggleKey   = Enum.KeyCode.G,
    HideSearchBar = false,
    Topbar = {
        Height      = 44,
        ButtonsType = "Default",
    },
    OpenButton = {
        Title         = "Remote Spy",
        CornerRadius  = UDim.new(0.3, 0),
        StrokeThickness = 3,
        Enabled       = true,
        Draggable     = true,
        OnlyMobile    = false,
        Color         = ColorSequence.new(
            Color3.fromRGB(107, 49, 255),
            Color3.fromRGB(215, 48, 221)
        )
    },
})

-- ─── Tab: Spy ─────────────────────────
local TabSpy = Window:Tab({
    Title = "Spy",
    Icon  = "rbxassetid://6031068420",
})

-- Status bar
local LabelCount = TabSpy:Label({
    Title = "Log: 0  |  Status: Aktif",
})

-- Filter
TabSpy:Input({
    Title       = "Filter nama remote",
    Placeholder = "Ketik nama remote...",
    Callback    = function(v)
        FilterText = v:lower()
    end,
})

-- Toggle pause
TabSpy:Toggle({
    Title   = "Pause Logging",
    Default = false,
    Callback = function(v)
        Paused = v
    end,
})

-- Log frame (ScrollingFrame simulasi via banyak label — WindUI standard)
local LogLabels = {}
local MaxVisible = 15

for i = 1, MaxVisible do
    LogLabels[i] = TabSpy:Label({ Title = "" })
end

local function refreshLogUI()
    local visible = {}
    local count = 0
    for _, entry in ipairs(Logs) do
        local nameMatch = FilterText == "" or entry.name:lower():find(FilterText, 1, true)
        if nameMatch then
            table.insert(visible, entry)
            count = count + 1
            if count >= MaxVisible then break end
        end
    end

    for i = 1, MaxVisible do
        local entry = visible[i]
        if entry then
            local typeColor = {
                FireServer     = "🔴",
                InvokeServer   = "🟠",
                FireAllClients = "🟡",
                FireClient     = "🟡",
                OnClientEvent  = "🔵",
                OnClientInvoke = "🟢",
            }
            local icon = typeColor[entry.type] or "⚪"
            LogLabels[i]:SetTitle(
                ("%s [%s] %s  |  %s"):format(icon, entry.time, entry.name, entry.args ~= "" and entry.args or "(no args)")
            )
        else
            LogLabels[i]:SetTitle("")
        end
    end

    LabelCount:SetTitle(("Log: %d  |  Status: %s  |  Filter: %s"):format(
        #Logs,
        Paused and "PAUSE" or "Aktif",
        FilterText ~= "" and FilterText or "semua"
    ))
end

-- Auto-refresh tiap 0.5 detik agar tidak spam re-render
task.spawn(function()
    while true do
        task.wait(0.5)
        pcall(refreshLogUI)
    end
end)

-- Tombol copy log terakhir yang cocok filter
TabSpy:Button({
    Title    = "Copy Log Teratas ke Clipboard",
    Callback = function()
        for _, entry in ipairs(Logs) do
            local nameMatch = FilterText == "" or entry.name:lower():find(FilterText, 1, true)
            if nameMatch then
                local text = ("[%s] %s::%s(%s)"):format(entry.type, entry.full, entry.name, entry.args)
                if setclipboard then
                    setclipboard(text)
                    TabSpy:Notify({ Title = "Copied!", Text = entry.name, Duration = 2 })
                end
                break
            end
        end
    end,
})

TabSpy:Button({
    Title    = "Copy Semua Log (JSON-like)",
    Callback = function()
        local lines = {}
        for _, entry in ipairs(Logs) do
            local nameMatch = FilterText == "" or entry.name:lower():find(FilterText, 1, true)
            if nameMatch then
                table.insert(lines, ("[%s][%s] %s  =>  %s"):format(
                    entry.type, entry.time, entry.full, entry.args
                ))
            end
        end
        if setclipboard then
            setclipboard(table.concat(lines, "\n"))
            TabSpy:Notify({ Title = "Copied!", Text = #lines .. " log disalin", Duration = 2 })
        end
    end,
})

TabSpy:Button({
    Title    = "Clear Semua Log",
    Callback = function()
        Logs = {}
        refreshLogUI()
    end,
})

-- ─── Tab: Blacklist ────────────────────
local TabBL = Window:Tab({
    Title = "Blacklist",
    Icon  = "rbxassetid://6031225819",
})

TabBL:Label({ Title = "Tambah nama remote yang ingin diabaikan" })

local BlacklistInput = ""
TabBL:Input({
    Title       = "Nama Remote",
    Placeholder = "misal: Heartbeat, ReplicateCharacter...",
    Callback    = function(v)
        BlacklistInput = v
    end,
})

TabBL:Button({
    Title    = "Tambah ke Blacklist",
    Callback = function()
        if BlacklistInput ~= "" then
            Blacklist[BlacklistInput] = true
            TabBL:Notify({ Title = "Blacklisted", Text = BlacklistInput, Duration = 2 })
            BlacklistInput = ""
        end
    end,
})

TabBL:Button({
    Title    = "Tambah Default Noisy Remotes",
    Callback = function()
        local defaults = {
            "Heartbeat", "RenderStepped", "Stepped",
            "ReplicateCharacter", "PlayerChatted",
            "UpdateClientData", "Ping", "SyncTime",
            "UpdateHumanoidState", "AnimationRequest",
        }
        for _, n in ipairs(defaults) do
            Blacklist[n] = true
        end
        TabBL:Notify({ Title = "Ditambahkan", Text = #defaults .. " default remotes", Duration = 3 })
    end,
})

TabBL:Button({
    Title    = "Reset Blacklist",
    Callback = function()
        Blacklist = {}
        TabBL:Notify({ Title = "Reset", Text = "Blacklist dikosongkan", Duration = 2 })
    end,
})

-- ─── Tab: Info ─────────────────────────
local TabInfo = Window:Tab({
    Title = "Info",
    Icon  = "rbxassetid://6026568198",
})

TabInfo:Label({ Title = "🔴 FireServer — client kirim ke server" })
TabInfo:Label({ Title = "🟠 InvokeServer — client request + tunggu response" })
TabInfo:Label({ Title = "🟡 FireAllClients / FireClient — server kirim ke client" })
TabInfo:Label({ Title = "🔵 OnClientEvent — server kirim event ke client ini" })
TabInfo:Label({ Title = "🟢 OnClientInvoke — server invoke function di client" })
TabInfo:Divider()
TabInfo:Label({ Title = "Tips: Filter + Copy → paste ke script kamu" })
TabInfo:Label({ Title = "Blacklist remote noisy dulu biar mudah dibaca" })
TabInfo:Label({ Title = "Max log tersimpan: " .. MaxLogs })

TabInfo:Button({
    Title    = "Print semua log ke Console",
    Callback = function()
        for _, entry in ipairs(Logs) do
            print(("[%s][%s] %s  =>  %s"):format(entry.type, entry.time, entry.full, entry.args))
        end
    end,
})
