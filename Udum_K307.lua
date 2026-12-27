-- Udum - K307 | AOTR Kaitun Suite  [v2.081 - DxZ core port: Slash/Register + Crate + Blades + Planner; UI Udum giu nguyen]
-- Full rewrite from v9.1: UI theo menu Vamp-style (2 cot, section, dropdown, topbar, HUD)
-- Upgrades: Kill Feedback (dem kill that), Strategy Shift, AoE Farm, ArgJitter,
-- SmoothApproach, AbnormalFirst, Anti-AFK that, Tab Power + HUD, AutoSave, RemoteCache refresh
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local Lighting = game:GetService("Lighting")
local TPS = game:GetService("TeleportService")

local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local CONFIG_NAME = "udum_k307_config.json"
local GENV = (getgenv and getgenv()) or _G
local CFG = GENV.AOTR_UK or {}
GENV.AOTR_UK = CFG
GENV.UdumK307 = GENV.UdumK307 or CFG

local Defaults = {
    -- Farm
    FarmEnabled = false,
    FarmMode = "Nearest",
    AttackDelayMin = 0.30,
    AttackDelayMax = 0.75,
    KillRateCap = 0,
    FarmRange = 500,
    FarmGap = 6,
    TeleNape = true,
    NapeStandGap = 5,
    AutoApproach = true,
    SmoothApproach = true,
    SmoothStep = 24,
    BurstFire = true,
    NapeOnly = false,
    ForceSwing = true,
    M1Aim = true,
    AutoRetreat = true,
    RetreatHP = 0.3,
    AoE = true,
    AoECap = 6,
    ArgJitter = true,
    Strategy = true,
    StrategyFailMax = 3,
    -- Learning
    LearnedName = "",
    LearnedArgc = 0,
    LearnedKinds = {},
    LearnedVals = {},
    -- Player
    SpeedHack = true,
    WalkSpeed = 28,
    JumpHack = true,
    JumpPower = 55,
    Noclip = false,
    InfStamina = true,
    AntiAFK = true,
    -- ESP
    ESPEnabled = true,
    ESPNape = true,
    ESPHealth = true,
    ESPDistance = true,
    ESPColor = "Red",
    -- DxZ Suite
    DzMissions = false, DzMName = "Trost", DzMType = "Missions", DzMDiff = "Normal", DzMObj = "Colossal Titan",
    DzHQUpgrades = false, DzHQKinds = "Gas,Blades", DzHQHold = 2.5, DzHQEvery = 45,
    DzAutoEquipSkill = false, DzSkillPick = "Red Flare", DzEquipEvery = 60,
    DzSpearVolley = false, DzSpearCount = 4, DzSpearEvery = 8, DzSpearMaxDist = 250,
    DzImpactGrab = false, DzImpactNotify = true,
    DzAutoSelect = false, DzSlot = 1, DzAutoLobby = false,
    DzAutoWaves = false, DzAutoBlessing = false, DzAutoTowers = false,
    DzAutoSkills = false, DzSkillName = "Red Flare",
    DzAutoPrestige = false, DzPresBoost = "Luck",
    DzAutoInjury = false, DzInjuryPart = "Head",
    DzAutoRoll = false, DzRollKind = "table",
    -- Kaitun
    KaitunEnabled = false,
    KAutoRoll = false,
    KAutoExchange = false,
    KExchangeCount = 35,
    KAutoRedeem = false,
    KAutoClaim = false,
    KAutoQuest = false,
    KAutoSpin = false,
    KReplayPackets = false,
    KCustomRemote = "",
    KCustomArgs = "",
    KRefreshSec = 8,
    -- Power / UI
    HUD = true,
    NotifyOn = true,
    AutoSave = true,
    AutoHideUI = false,
    LowCPU = false,
    LockFPS = 0,
    LogLevel = 1,
    -- Anti / resilience
    Jitter = true,
    IdleInjection = true,
    SuppressAnalytics = true,
    ThreatEnabled = true,
    ThreatMax = 5,
    ThreatAuditSec = 30,
    ReactionMin = 180,
    ReactionMax = 800,
    SessionLimitMin = 25,
    CooldownMin = 3,
    CooldownMax = 7,
    AutoRejoin = true,
    AutoHop = false,
    HopIdleSec = 25,
    -- Webhook
    WebhookURL = "",
    WebhookOnKill = true,
    WebhookOnThreat = true,
    WebhookHeartbeat = 0,
    WebhookRateMin = 1,
    -- DxZ core port (v2.080)
    TopSlash = true,
    PullSpeed = 80,
    AutoCrate = true,
    AutoReloadBlades = true,
    RegisterCap = 2,
    RegisterDmgMin = 200,
    RegisterDmgMax = 240,
    RegisterDurMin = 0.25,
    RegisterDurMax = 0.65,
    MenuKey = "RightControl",
}
for k, v in pairs(Defaults) do
    if CFG[k] == nil then CFG[k] = v end
end
CFG.FarmEnabled = false
CFG.KaitunEnabled = false
CFG.SpyEnabled = false

local ESPColors = {
    Red = Color3.fromRGB(255, 80, 80),
    Green = Color3.fromRGB(70, 255, 120),
    Cyan = Color3.fromRGB(80, 240, 255),
    Yellow = Color3.fromRGB(255, 225, 70),
}
local THEME = {
    BG = Color3.fromRGB(26, 12, 18),
    Box = Color3.fromRGB(34, 18, 26),
    Head = Color3.fromRGB(96, 22, 38),
    Accent = Color3.fromRGB(255, 70, 105),
    Text = Color3.fromRGB(238, 228, 232),
    Sub = Color3.fromRGB(178, 158, 166),
}

local function saveConfig()
    if not writefile then return end
    pcall(function()
        local ser = {}
        for k, v in pairs(CFG) do
            if type(v) ~= "table" then ser[k] = v end
        end
        writefile(CONFIG_NAME, HttpService:JSONEncode(ser))
    end)
end

local function loadConfig()
    if readfile and isfile and isfile(CONFIG_NAME) then
        pcall(function()
            local d = HttpService:JSONDecode(readfile(CONFIG_NAME))
            for k, v in pairs(d) do
                if k == "MenuKey" then
                    CFG[k] = (Enum.KeyCode and Enum.KeyCode[v]) or CFG[k]
                elseif k ~= "LearnedKinds" and k ~= "LearnedVals" then
                    CFG[k] = v
                end
            end
        end)
    end
end
loadConfig()

local State = {
    Kills = 0,
    RealKills = 0,
    KillTimes = {},
    KillTrack = {},
    SessionStart = os.clock(),
    InCooldown = false,
    CooldownUntil = 0,
    LastFire = 0,
    IdleUntil = 0,
    PanicStop = false,
    Busy = false,
    SwingAt = 0,
    NoTargetSince = 0,
    ThreatRisk = 0,
    ThreatPaused = false,
    ThreatClearAt = 0,
    LastApproach = 0,
    Learned = nil,
    LastError = "",
    StratIdx = 1,
    StratFail = 0,
    BootAt = os.time(),
    Status = "IDLE",
}

local function notify(title, msg, dur)
    if not CFG.NotifyOn then return end
    pcall(function()
        StarterGui:SetCore("SendNotification", { Title = title, Text = msg, Duration = dur or 4 })
    end)
end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function rand(a, b) return a + math.random() * (b - a) end
local function log(lvl, ...)
    if CFG.LogLevel >= lvl then print("[UDUM]", ...) end
end
local function getHP(model)
    if not model then return -1 end
    local h = model:FindFirstChildOfClass("Humanoid")
    if h then return h.Health end
    return model:GetAttribute("Health") or model:GetAttribute("HP") or -1
end
local function kpm()
    local now, c = os.clock(), 0
    for _, t in ipairs(State.KillTimes) do
        if now - t <= 60 then c = c + 1 end
    end
    return c
end

-- ============================== WEBHOOK ==============================
local WEB_HTTP = http_request or request or (syn and syn.request) or (fluxus and fluxus.request) or (http and http.request)
local Webhook = { q = {}, lastSend = 0, hbLast = 0 }

local function webPost(item)
    if not WEB_HTTP or not CFG.WebhookURL or CFG.WebhookURL == "" then return false end
    local ok = pcall(function()
        WEB_HTTP({
            Url = CFG.WebhookURL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({
                username = "Udum K307",
                embeds = { item },
            }),
        })
    end)
    return ok
end

Webhook.send = function(title, msg, color)
    if type(title) ~= "string" then title = tostring(title) end
    if type(msg) ~= "string" then msg = tostring(msg) end
    local item = {
        title = title,
        description = msg,
        color = color or 0xE8465E,
        footer = { text = "Udum - K307 | " .. os.date("%H:%M:%S") },
    }
    local now = os.time()
    if now - Webhook.lastSend < math.max(CFG.WebhookRateMin or 1, 0.5) then
        table.insert(Webhook.q, item)
        if #Webhook.q > 30 then table.remove(Webhook.q, 1) end
        return true
    end
    Webhook.lastSend = now
    return webPost(item)
end

Webhook.pump = function()
    if #Webhook.q == 0 then return end
    if os.time() - Webhook.lastSend < math.max(CFG.WebhookRateMin or 1, 0.5) then return end
    local item = table.remove(Webhook.q, 1)
    Webhook.lastSend = os.time()
    webPost(item)
end

Webhook.heartbeat = function()
    if (CFG.WebhookHeartbeat or 0) <= 0 then return end
    if os.time() - Webhook.hbLast < CFG.WebhookHeartbeat * 60 then return end
    Webhook.hbLast = os.time()
    local mins = math.floor((os.time() - State.BootAt) / 60)
    Webhook.send("Heartbeat", string.format("Online **%d phut** | Kills **%d** | Status: %s",
        mins, State.RealKills, State.Status), 0x5865F2)
end

-- ============================== ANTIBAN ==============================
local AntiBan = {}

AntiBan.humanDelay = function()
    return rand(CFG.AttackDelayMin or 0.3, CFG.AttackDelayMax or 0.75)
end

AntiBan.reactionDelay = function()
    local lo, hi = CFG.ReactionMin or 180, CFG.ReactionMax or 800
    local a, b = math.random(), math.random()
    local f = (a + b) / 2
    return (lo + (hi - lo) * f) / 1000
end

AntiBan.isIdle = function()
    return false
end

AntiBan.checkRate = function()
    if (CFG.KillRateCap or 0) > 0 then
        if kpm() >= CFG.KillRateCap then return false end
    end
    return true
end

AntiBan.checkSession = function()
    local now = os.clock()
    if not State.InCooldown and now - State.SessionStart > (CFG.SessionLimitMin or 25) * 60 then
        State.InCooldown = true
        State.CooldownUntil = now + rand(CFG.CooldownMin or 3, CFG.CooldownMax or 7) * 60
        State.Status = "COOLDOWN"
        log(2, "Session limit -> cooldown")
    end
    if State.InCooldown then
        if os.clock() >= State.CooldownUntil then
            State.InCooldown = false
            State.SessionStart = os.clock()
        else
            return false
        end
    end
    return true
end

AntiBan.tick = function()
    if State.ThreatPaused and os.clock() > State.ThreatClearAt then
        State.ThreatPaused = false
        State.ThreatRisk = 0
        log(2, "Threat cleared, resume")
    end
end

local HPOT_NAMES = { "honeypot", "detector", "anticheat", "snitch", "audit", "sentry" }
AntiBan.audit = function()
    if not CFG.ThreatEnabled then return end
    local now = os.clock()
    if now - (AntiBan._lastAudit or 0) < (CFG.ThreatAuditSec or 30) then return end
    AntiBan._lastAudit = now
    local hits = 0
    local sources = { RS, workspace }
    for _, root in ipairs(sources) do
        local ok, list = pcall(function() return root:GetDescendants() end)
        if ok and list then
            for _, o in ipairs(list) do
                local n = tostring(o.Name):lower()
                for _, p in ipairs(HPOT_NAMES) do
                    if n:find(p, 1, true) then hits = hits + 1 break end
                end
            end
        end
    end
    if hits > 0 then
        State.ThreatRisk = State.ThreatRisk + 1
        if State.ThreatRisk >= (CFG.ThreatMax or 5) and not State.ThreatPaused then
            State.ThreatPaused = true
            State.ThreatClearAt = os.clock() + 120
            State.Status = "THREAT PAUSE"
            log(2, "Threat audit PAUSE", hits)
            if CFG.WebhookOnThreat then
                Webhook.send("Threat Audit", "Phat hien `" .. hits .. "` doi tuong nguy hiem, tam dung farm 120s", 0xE74C3C)
            end
        end
    else
        State.ThreatRisk = math.max(0, State.ThreatRisk - 1)
    end
end

-- ============================== REMOTE CACHE ==============================
local RemoteCache = { all = {}, events = {}, functions = {}, byName = {}, built = false, watched = false }

local function cacheRemote(o)
    if o.ClassName ~= "RemoteEvent" and o.ClassName ~= "RemoteFunction" then return end
    table.insert(RemoteCache.all, o)
    RemoteCache.byName[o.Name] = o
    if o.ClassName == "RemoteEvent" then
        table.insert(RemoteCache.events, o)
    else
        table.insert(RemoteCache.functions, o)
    end
end

RemoteCache.build = function(force)
    if RemoteCache.built and not force then return end
    if not RemoteCache.built then
        -- Quet lan dau: toan bo game (bat ca remote sinh runtime trong PlayerScripts/PlayerGui)
        RemoteCache.all, RemoteCache.events, RemoteCache.functions, RemoteCache.byName = {}, {}, {}, {}
        local ok, list = pcall(function() return game:GetDescendants() end)
        if ok and list then
            for _, o in ipairs(list) do cacheRemote(o) end
        end
        RemoteCache.built = true
        log(1, "RemoteCache full scan:", #RemoteCache.all, "remotes")
    else
        -- Quet nhe nhac lai: chi RS + workspace, dedupe theo ten
        local added = 0
        for _, root in ipairs({ RS, workspace }) do
            local ok2, list2 = pcall(function() return root:GetDescendants() end)
            if ok2 and list2 then
                for _, o in ipairs(list2) do
                    if (o.ClassName == "RemoteEvent" or o.ClassName == "RemoteFunction")
                        and RemoteCache.byName[o.Name] == nil then
                        cacheRemote(o)
                        added = added + 1
                    end
                end
            end
        end
        if added > 0 then log(1, "RemoteCache refresh: +" .. added) end
    end
end

RemoteCache.watch = function()
    if RemoteCache.watched then return end
    RemoteCache.watched = true
    pcall(function()
        game.DescendantAdded:Connect(function(o)
            if o.ClassName == "RemoteEvent" or o.ClassName == "RemoteFunction" then
                cacheRemote(o)
                if RemoteCache.onNew then pcall(RemoteCache.onNew, o) end
            end
        end)
    end)
end

RemoteCache.find = function(pattern)
    local p = tostring(pattern):lower()
    for _, r in ipairs(RemoteCache.all) do
        if r.Parent and tostring(r.Name):lower():find(p, 1, true) then return r end
    end
    return nil
end

local function matchesAny(name, pats)
    name = tostring(name):lower()
    for _, p in ipairs(pats) do
        if name:find(p, 1, true) then return true end
    end
    return false
end

local function fireRemote(r, args)
    if not r or not r.Parent then return false end
    if r.ClassName == "RemoteFunction" then
        local ok = pcall(function() r:InvokeServer(table.unpack(args or {})) end)
        return ok
    end
    return pcall(function() r:FireServer(table.unpack(args or {})) end)
end

-- ============================== SPY + LEARN ==============================
local Spy = { log = {}, maxLog = 120, connected = {} }

local function serArg(a)
    local t = typeof(a)
    if t == "Instance" then return a.Name .. ":" .. a.ClassName end
    if t == "Vector3" then return string.format("V3(%.1f,%.1f,%.1f)", a.X, a.Y, a.Z) end
    if t == "CFrame" then return "CF" .. tostring(a.Position) end
    if t == "table" then
        local parts = {}
        for i = 1, math.min(#a, 6) do parts[i] = tostring(a[i]) end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return tostring(a)
end

local function pushSpy(dir, name, args)
    if #Spy.log >= Spy.maxLog then table.remove(Spy.log, 1) end
    local parts = {}
    for i = 1, #args do parts[i] = serArg(args[i]) end
    table.insert(Spy.log, os.date("%H:%M:%S") .. " " .. dir .. " [" .. name .. "] " .. table.concat(parts, ", "))
end

local function classifyArg(a)
    local t = typeof(a)
    if t == "Instance" then return "inst", a.Name end
    if t == "Vector3" then return "vec", nil end
    if t == "CFrame" then return "cf", nil end
    if t == "string" then return "str", a end
    if t == "number" then return "num", a end
    if t == "boolean" then return "bool", a end
    if t == "table" then return "tab", nil end
    return "str", tostring(a)
end

local function looksLikeTitanArg(a)
    if typeof(a) ~= "Instance" then return false end
    if a:IsA("Model") then
        local n = a.Name:lower()
        if n:find("titan") then return true end
        if a:FindFirstChildOfClass("Humanoid") then return true end
        if a:FindFirstChild("Nape") or a:FindFirstChild("Torso") then return true end
    end
    return false
end

local function learnRemote(remote, args, argc)
    local kinds, vals = {}, {}
    for i = 1, argc do
        local k, v = classifyArg(args[i])
        kinds[i], vals[i] = k, v
    end
    State.Learned = { name = remote.Name, path = remote:GetFullName(),
        kinds = kinds, vals = vals, argc = argc, at = os.clock() }
    State.SwingCandidate = nil
    CFG.LearnedName, CFG.LearnedArgc = remote.Name, argc
    CFG.LearnedKinds, CFG.LearnedVals = kinds, vals
    log(1, "LEARNED:", remote.Name, "argc", argc)
    notify("Udum K307", "Da hoc remote tan cong: " .. remote.Name .. " (" .. argc .. " args)", 5)
    Webhook.send("Auto-Learn", "Da hoc remote `" .. remote.Name .. "` argc=" .. argc, 0x2ECC40)
end

-- strat: 1 = day du (model+nape), 2 = chi model, 3 = chi vec
local function buildReplayArgs(template, target, nape, strat)
    strat = strat or 1
    local out, n = {}, 0
    local function put(v)
        if v ~= nil then
            n = n + 1
            out[n] = v
        end
    end
    for i = 1, template.argc do
        local k = template.kinds[i]
        if k == "inst" then
            if strat ~= 3 then
                local want = template.vals[i]
                if want and target then
                    put(target.model:FindFirstChild(want, true) or target.model)
                else
                    put(target and target.model or nil)
                end
            end
        elseif k == "vec" then
            if strat ~= 2 then put(nape) end
        elseif k == "cf" then
            if strat ~= 2 then
                put(CFrame.new(nape or (target and target.hrp.Position) or Vector3.zero))
            end
        else
            put(template.vals[i])
        end
    end
    return out
end

-- ============================== UNIFIED HOOK ==============================
local Hook = { installed = false, fallback = {}, outCount = 0, namecall = false }
local realHookfunction = hookfunction

local function hookSpyCall(remoteName, pack)
    -- Auto-Learn khong phu thuoc SpyEnabled: hook luon hoc remote tan cong
    Hook.outCount = Hook.outCount + 1
    local n = pack.n or 0
    local now = os.clock()
    local inWindow = now - (State.SwingAt or 0) < 1.5
    local first = pack[1]
    local cur = State.Learned
    if looksLikeTitanArg(first) then
        local argc = math.max(n - 1, 0)
        local fresh = not cur or cur.name ~= remoteName or #cur.kinds ~= argc
            or os.clock() - cur.at > 60
        if fresh then
            local args = {}
            for i = 2, n do args[i - 1] = pack[i] end
            learnRemote({ Name = remoteName, GetFullName = function() return remoteName end }, args, argc)
            State.SwingAt = 0
        end
    elseif inWindow and n > 0 and n <= 8 then
        if not cur then
            -- Correlation: remote phat ngay sau khi ta swing -> u evidence remote tan cong
            -- v2.077: chap nhan ca remote ten la (AOTR dat ten kieu "R" / "Remote") neu args
            -- co Model / Vector3 / CFrame -> dau hieu sat thuong manh hon ten
            local strong = false
            for i = 2, n do
                local a = pack[i]
                local ta = typeof(a)
                if (ta == "Instance" and a:IsA("Model")) or ta == "Vector3" or ta == "CFrame" then
                    strong = true
                    break
                end
            end
            if strong or matchesAny(remoteName,
                { "attack", "slash", "hit", "swing", "damage", "cut", "skill", "stab", "strike", "blade", "nape" }) then
                local args = {}
                for i = 2, n do args[i - 1] = pack[i] end
                learnRemote({ Name = remoteName, GetFullName = function() return remoteName end }, args, n - 1)
                State.SwingAt = 0
            elseif not State.SwingCandidate then
                local args = {}
                for i = 2, n do args[i - 1] = pack[i] end
                State.SwingCandidate = { name = remoteName, args = args }
            end
        end
    end
    pushSpy("OUT", remoteName, pack)
end

local function hookRemoteFn(r)
    if not r or Hook.fallback[r] then return end
    Hook.fallback[r] = true
    if not realHookfunction then return end
    local ok = pcall(function()
        local orig = r.FireServer
        realHookfunction(r.FireServer, function(...)
            hookSpyCall(r.Name, table.pack(...))
            return orig(...)
        end)
    end)
    if ok and (Hook.rehookLog == nil or os.clock() - Hook.rehookLog > 5) then
        Hook.rehookLog = os.clock()
        log(1, "Spy v2: per-remote hook OK:", r.Name)
    end
end

Hook.rehook = function()
    for _, r in ipairs(RemoteCache.all) do
        pcall(hookRemoteFn, r)
    end
end

local function installHook()
    if Hook.installed then return end
    if hookmetamethod then
        local ok, err = pcall(function()
            local orig
            orig = hookmetamethod(game, "__namecall", function(self, ...)
                local method = getnamecallmethod()
                local cls = typeof(self) == "Instance" and self.ClassName or "?"
                if CFG.SuppressAnalytics and cls == "AnalyticsService"
                    and tostring(method):sub(1, 3) == "Log" then
                    return
                end
                if (method == "FireServer" or method == "InvokeServer")
                    and (cls == "RemoteEvent" or cls == "RemoteFunction") then
                    hookSpyCall(self.Name, table.pack(...))
                end
                return orig(self, ...)
            end)
            Hook.namecall = true
        end)
        if not ok then
            Hook.namecall = false
            log(2, "Hook __namecall loi:", tostring(err))
        end
    else
        Hook.namecall = false
    end
    -- SPY v2: hook luon tung remote CA KHI namecall OK
    -- bat du: goi kieu remote.FireServer(remote, ...) va ham da cache truoc hook
    Hook.rehook()
    Hook.installed = true
    local cnt = 0
    for _ in pairs(Hook.fallback) do cnt = cnt + 1 end
    log(1, "SPY v2 ON | namecall:", tostring(Hook.namecall), "| hookfn:", cnt, "remotes",
        "| de kiem tra: Dump -> xem 'OUT hooks='; danh 1 phat thi so phai tang")
end

local function connectSpy()
    if #Spy.connected > 0 then return end
    for _, r in ipairs(RemoteCache.events) do
        pcall(function()
            r.OnClientEvent:Connect(function(...)
                pushSpy("IN ", r.Name, table.pack(...))
            end)
        end)
        table.insert(Spy.connected, r)
    end
end

Spy.dump = function()
    local txt = table.concat(Spy.log, "\n")
    local head = "SPY v2 | OUT hooks=" .. Hook.outCount .. " | cache=" .. #RemoteCache.all
        .. " | learned=" .. (State.Learned and State.Learned.name or "khong")
        .. " | namecall=" .. tostring(Hook.namecall)
    print("=== UDUM SPY DUMP | " .. head .. " | " .. #Spy.log .. " dong ===")
    local counts, order = {}, {}
    for _, line in ipairs(Spy.log) do
        local nm = string.match(line, "%[([^%]]+)%]")
        if nm then
            if not counts[nm] then counts[nm] = 0; order[#order + 1] = nm end
            counts[nm] = counts[nm] + 1
        end
    end
    table.sort(order, function(a, b) return counts[a] > counts[b] end)
    for i = 1, math.min(#order, 15) do
        print(string.format("  %3dx %s", counts[order[i]], order[i]))
    end
    for _, line in ipairs(Spy.log) do print(line) end
    print("=== HET DUMP === chup toan bo output console gui lai")
    pcall(function() writefile("udum_spy_dump.txt", head .. "\n" .. txt) end)
    pcall(function() if setclipboard then setclipboard(head .. "\n" .. txt) end end)
    notify("Udum K307", "Dump xong: in console + copy clipboard + luu file. Gui console la du.", 7)
end

-- ============================== TARGETING ==============================
local Targeting = { lastScan = 0, cache = {} }

local function isTitanModel(m)
    if Players:GetPlayerFromCharacter(m) then return false end
    if m == LP.Character then return false end
    local n = m.Name:lower()
    if n:find("player") then return false end
    if n:find("effect") or n:find("beam") or n:find("particle") or n:find("camera") then return false end
    if m:FindFirstChildOfClass("Player") then return false end
    local hum = m:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then
        if n:find("titan") or n:find("abnormal") or n:find("pure") or n:find("crawler") or n:find("elite") then return true end
        if m:FindFirstChild("Nape", true) or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") then return true end
        return true -- NPC con mau: ung vien muc tieu
    end
    if n:find("titan") or n:find("abnormal") or n:find("crawler") or n:find("mob") or n:find("enemy") or n:find("npc") then return true end
    if m:FindFirstChild("Nape", true) then return true end
    if (m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso"))
        and (m:GetAttribute("Health") or m:GetAttribute("HP")) then return true end
    return false
end

Targeting.getTitans = function(force)
    local now = os.clock()
    if not force and now - Targeting.lastScan < 0.8 then return Targeting.cache end
    Targeting.lastScan = now
    local out = {}
    -- v2.079 (port DxZHub): AOTR dat titan trong workspace.Titans - uutien quet folder nay,
    -- chi fallback ve quet toan workspace khi khong tim thay (doi game khac).
    local folder = workspace:FindFirstChild("Titans")
    local scanList = folder and folder:GetChildren() or nil
    if scanList then
        for _, m in ipairs(scanList) do
            if m:IsA("Model") and isTitanModel(m) then
                local hrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                    or m:FindFirstChildWhichIsA("BasePart")
                if hrp then
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    local hp = hum and hum.Health or (m:GetAttribute("Health") or m:GetAttribute("HP") or 100)
                    table.insert(out, { model = m, hrp = hrp, hum = hum, health = hp })
                end
            end
        end
    end
    if #out == 0 then
        local ok, desc = pcall(function() return workspace:GetDescendants() end)
        if not ok then return out end
        for _, m in ipairs(desc) do
            if m:IsA("Model") and isTitanModel(m) then
            local hrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                or m:FindFirstChildWhichIsA("BasePart")
            if hrp then
                local hum = m:FindFirstChildOfClass("Humanoid")
                local hp = hum and hum.Health or (m:GetAttribute("Health") or m:GetAttribute("HP") or 100)
                table.insert(out, { model = m, hrp = hrp, hum = hum, health = hp })
            end
        end
        end
    end
    Targeting.cache = out
    return out
end

Targeting.napePos = function(model)
    -- v2.079 (port DxZHub): uu tien phan Hitboxes.Hit.Nape THAT cua AOTR truoc,
    -- roi moi fall ve tim kiem Nape/Neck cu (cho game khac).
    local hb = model:FindFirstChild("Hitboxes")
    local hit = hb and hb:FindFirstChild("Hit")
    local realNape = hit and hit:FindFirstChild("Nape")
    if realNape and realNape:IsA("BasePart") then
        local back = realNape.CFrame.LookVector * -1
        return realNape.Position + back * 0.9, realNape
    end
    local nape = model:FindFirstChild("Nape", true) or model:FindFirstChild("Neck", true)
    if nape and nape:IsA("BasePart") then
        local back = nape.CFrame.LookVector * -1
        return nape.Position + back * 0.9
    end
    local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidHead")
        or model:FindFirstChild("UpperHead") or model:FindFirstChild("LowerHead")
    if head and head:IsA("BasePart") then
        local back = head.CFrame.LookVector * -1
        return head.Position + back * (head.Size.Z * 0.65 + 0.5) - Vector3.new(0, head.Size.Y * 0.12, 0)
    end
    local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
        or model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    if not torso then return nil end
    local back = torso.CFrame.LookVector * -1
    return torso.Position + back * 1.5 + Vector3.new(0, torso.Size.Y * 0.65 + 1.2, 0)
end

Targeting.standPos = function(model)
    local nape = Targeting.napePos(model)
    if not nape then return nil, nil end
    local anchor = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidHead")
        or model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
        or model:FindFirstChild("HumanoidRootPart")
    local backDir = Vector3.new(0, 1, 0)
    if anchor and anchor:IsA("BasePart") then
        local lv = anchor.CFrame.LookVector
        local flat = Vector3.new(lv.X, 0, lv.Z)
        if flat.Magnitude > 0.001 then backDir = flat.Unit * -1 end
    end
    return nape + backDir * (CFG.NapeStandGap or 5) + Vector3.new(0, 0.5, 0), nape
end

Targeting.pick = function()
    local list = Targeting.getTitans()
    if #list == 0 then return nil end
    local myHRP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP then return nil end
    local myPos = myHRP.Position
    local best, bs = nil, math.huge
    for _, e in ipairs(list) do
        if e.hrp and e.hrp.Parent then
            local d = (e.hrp.Position - myPos).Magnitude
            local hp = e.health or -1
            local score = d
            if CFG.FarmMode == "LowestHP" then
                score = (hp >= 0 and hp or 100) * 8 + d
            elseif CFG.FarmMode == "Nape" then
                score = d + (hp >= 0 and hp or 100)
            elseif CFG.FarmMode == "AbnormalFirst" then
                local n = e.model.Name:lower()
                if n:find("abnormal") or n:find("crawler") or n:find("elite") then
                    score = d - 40
                else
                    score = d + 25
                end
            end
            if hp >= 0 and hp < 60 then score = score * 0.6 end
            if score < bs then best, bs = e, score end
        end
    end
    return best
end

Targeting.nearestInfo = function()
    local myHRP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP then return nil, nil end
    local best, bd = nil, math.huge
    for _, e in ipairs(Targeting.getTitans()) do
        local d = (e.hrp.Position - myHRP.Position).Magnitude
        if d < bd then best, bd = e, d end
    end
    return best, bd
end

-- ============================== FORCE SWING (M1 fallback) ==============================
local Swing = { last = 0, btn = nil }

-- v2.077: AOTR khong nhan M1 qua VirtualInputManager. Tool phai duoc EQUIP truoc khi Activate,
-- neu khong tool:Activate() tra true ma khong co packet nao roi khoi client.
local function equipWeapon()
    local ch = LP.Character
    if not ch then return nil end
    local t = ch:FindFirstChildOfClass("Tool")
    if t then return t end
    local bp = LP:FindFirstChildOfClass("Backpack")
    if not bp then return nil end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    for _, c in ipairs(bp:GetChildren()) do
        if c:IsA("Tool") then
            pcall(function() hum:EquipTool(c) end)
            task.wait(0.12)
            if c.Parent == ch then return c end
        end
    end
    return nil
end

local function findM1Button()
    if Swing.btn and Swing.btn.Parent then return Swing.btn end
    local gui = LP:FindFirstChild("PlayerGui")
    if not gui then return nil end
    local ok, list = pcall(function() return gui:GetDescendants() end)
    if not ok or not list then return nil end
    for _, o in ipairs(list) do
        if o:IsA("TextButton") or o:IsA("ImageButton") then
            local nm = tostring(o.Name):lower()
            local tx = (o:IsA("TextButton") and tostring(o.Text) or ""):lower()
            if nm == "m1" or tx == "m1" or nm:find("attackbtn") or nm:find("attack_button") then
                Swing.btn = o
                return o
            end
        end
    end
    return nil
end

local function clickAt(x, y)
    local ok = false
    pcall(function()
        local VIM = game:GetService("VirtualInputManager")
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
        ok = true
    end)
    if ok then return true end
    pcall(function()
        if mouse1press then
            mouse1press()
            task.wait(0.05)
            pcall(mouse1release)
            ok = true
        end
    end)
    if ok then return true end
    pcall(function()
        if mouse1click then mouse1click(); ok = true end
    end)
    return ok
end

Swing.tap = function(nape)
    if not CFG.ForceSwing then return false end
    if os.clock() - Swing.last < 0.35 then return false end
    local cam = workspace.CurrentCamera
    if not cam then return false end
    Swing.last = os.clock()
    if CFG.M1Aim and nape then
        pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, nape) end)
    end
    local vp = cam.ViewportSize
    local x, y = vp.X / 2, vp.Y / 2
    if nape then
        local ok2, sp = pcall(function() return cam:WorldToViewportPoint(nape) end)
        if ok2 and sp and sp.Z > 0 then
            x = clamp(sp.X, 40, vp.X - 40)
            y = clamp(sp.Y, 60, vp.Y - 60)
        end
    end
    local done = clickAt(x, y)
    if not done then
        local b = findM1Button()
        if b and b.AbsolutePosition then
            done = clickAt(b.AbsolutePosition.X + b.AbsoluteSize.X / 2,
                b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2)
        end
    end
    if done then State.SwingAt = os.clock() end
    return done
end

-- ============================== AOTR DIRECT PROTOCOL (v2.079 - port logic tu DxZHub) ==============================
-- Xac thuc tu nguon DxZHub Kaitun (khong con la suy dien): AOTR goi tan cong qua 2 remote
-- ReplicatedStorage.Assets.Remotes: GET (RemoteFunction, doc data) va POST (RemoteEvent, hanh dong).
-- Chuoi M1 dung cua game:
--   POST:FireServer("Attacks", "Slash", true)
--   POST:FireServer("Hitboxes", "Register", napePart, dmg, dur)
--   POST:FireServer("Attacks", "Slash", false)
-- Thu gui la phan Nape THAT (BasePart trong model.Hitboxes.Hit.Nape) thay vi toa do.
local Proto = { get = nil, post = nil, ready = false, cycles = 0, hits = 0 }

Proto.find = function()
    if Proto.ready and Proto.post and Proto.post.Parent then return true end
    local ok = pcall(function()
        local RS = game:GetService("ReplicatedStorage")
        local assets = RS:FindFirstChild("Assets") or RS:WaitForChild("Assets", 5)
        local rem = assets and (assets:FindFirstChild("Remotes") or assets:WaitForChild("Remotes", 5))
        if not rem then return end
        Proto.get = rem:FindFirstChild("GET") or rem:WaitForChild("GET", 5)
        Proto.post = rem:FindFirstChild("POST") or rem:WaitForChild("POST", 5)
    end)
    if ok and Proto.post then
        if not Proto.ready then log(2, "AOTR protocol: tim thay Assets.Remotes.GET/POST") end
        Proto.ready = true
        return true
    end
    return false
end

Proto.napeParts = function(model)
    local out = {}
    if not model then return out end
    local hb = model:FindFirstChild("Hitboxes")
    local hit = hb and hb:FindFirstChild("Hit")
    if not hit then return out end
    local nape = hit:FindFirstChild("Nape")
    if nape and nape:IsA("BasePart") and nape.Parent then out[#out + 1] = nape end
    if #out == 0 then
        for _, o in ipairs(hit:GetChildren()) do
            if o:IsA("BasePart") and o.Parent then out[#out + 1] = o end
            if #out >= 4 then break end
        end
    end
    return out
end

Proto.registerHit = function(nape, dmgBase)
    if not (Proto.post and nape and nape.Parent) then return false end
    local ok = pcall(function()
        Proto.post:FireServer("Hitboxes", "Register", nape,
            (dmgBase or 200) + math.random() * 40, 0.25 + math.random() * 0.4)
    end)
    if ok then Proto.hits = Proto.hits + 1 end
    return ok
end

Proto.attackCycle = function(napes, dmgBase)
    if not Proto.find() or not napes or #napes == 0 then return 0 end
    local ok0 = pcall(function() Proto.post:FireServer("Attacks", "Slash", true) end)
    if not ok0 then return 0 end
    task.wait(0.03)
    local n = 0
    for _, np in ipairs(napes) do
        if Proto.registerHit(np, dmgBase) then n = n + 1 end
    end
    task.wait(0.12)
    pcall(function() Proto.post:FireServer("Attacks", "Slash", false) end)
    Proto.cycles = Proto.cycles + 1
    return n
end

-- v2.079: Nap luoi cung qua GET:InvokeServer("Spears", "S_Fire", tostring(n)) - cong dung tu DxZHub.
-- Dung khi game cho phep, hoac khi thiet lap targets (titan nho).
Proto.fireSpear = function(idx)
    if not Proto.find() or not Proto.get then return false end
    local ok, res = pcall(function() return Proto.get:InvokeServer("Spears", "S_Fire", tostring(idx or 1)) end)
    if not (ok and res == true) then
        ok, res = pcall(function() return Proto.get:InvokeServer("Spears", "S_Fire", tostring(idx)) end)
    end
    if ok and res == true then Proto.spears = (Proto.spears or 0) + 1 end
    return ok, res
end

-- ============================== ROAR GUARD (v2.079 - port tu DxZHub) ==============================
-- Boss/shifter dang gam (Roar) thi chan tan cong vao boss. Titan con van bi cham binh thuong.
local Roar = { sounds = {}, held = {}, roaring = false, bossRoaring = false }
local SHIFTERS = { ["Eren"] = true, ["Eren Titan"] = true, ["Colossal"] = true,
    ["Colossal Titan"] = true, ["Armored"] = true, ["Armored Titan"] = true,
    ["Beast"] = true, ["Beast Titan"] = true, ["War Hammer"] = true,
    ["Female Titan"] = true, ["Jaw"] = true, ["Cart"] = true, ["Attack Titan"] = true }

Roar.isBossModel = function(m)
    local n = (m.Name or ""):lower()
    return SHIFTERS[m.Name] or m:GetAttribute("Shifter") ~= nil
        or m:GetAttribute("Boss") == true or m:GetAttribute("IsBoss") == true
        or n:find("colossal", 1, true) ~= nil
end

Roar.watch = function(boss)
    -- Theo doi Sound trong model boss: Sound.IsPlaying = boss dang gam
    local t = {}
    pcall(function()
        for _, d in ipairs(boss:GetDescendants()) do
            if d:IsA("Sound") then table.insert(t, d) end
        end
    end)
    return t
end

Roar.isRoaring = function(boss)
    if not Roar.sounds[boss] then Roar.sounds[boss] = Roar.watch(boss) end
    for _, s in ipairs(Roar.sounds[boss]) do
        if s.Parent and s.IsPlaying then return true end
    end
    return false
end

Roar.hold = function(m, signal, now)
    local st = Roar.held[m]
    if signal then
        if not st then Roar.held[m] = { since = now, done = false } end
        return true
    end
    if not st then return false end
    if now - st.since >= 3 then
        st.done = true
        return false
    end
    return true
end

Roar.tick = function()
    local folder = workspace:FindFirstChild("Titans")
    local hold = false
    if folder then
        for _, m in ipairs(folder:GetChildren()) do
            if m:IsA("Model") then
                local attr = m:GetAttribute("Attack") == "Roar"
                if SHIFTERS[m.Name] or attr or Roar.held[m] then
                    local signal = attr
                    if SHIFTERS[m.Name] then
                        local ok, r = pcall(Roar.isRoaring, m)
                        signal = attr or (ok and r) or false
                    end
                    local okH, h = pcall(Roar.hold, m, signal, os.clock())
                    if okH and h then hold = true end
                    if not m.Parent then Roar.sounds[m] = nil end
                end
            end
        end
    end
    for m in pairs(Roar.sounds) do
        if not m.Parent then Roar.sounds[m] = nil end
    end
    for m in pairs(Roar.held) do
        if not m.Parent then Roar.held[m] = nil end
    end
    Roar.bossRoaring = hold
    local minion = false
    if hold and folder then
        for _, m in ipairs(folder:GetChildren()) do
            local hum = m:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and not Roar.isBossModel(m)
                and not m:GetAttribute("Killed") and not m:GetAttribute("Dead") then
                minion = true
                break
            end
        end
    end
    local now = hold and not minion
    if now ~= Roar.roaring then Roar.roaring = now end
end

-- v2.079: Hook POST.FireServer - do packet that + guard roar (port tu DxZHub FireServer wrapper).
-- DxZHub chan packet tan cong khi boss dang gam; Udum lam tuong tu va dem cycles/hits that.
local PostHook = { wrapped = false, count = 0, blocked = 0 }

PostHook.install = function()
    if PostHook.wrapped or not Proto.find() or not Proto.post then return false end
    local raw = Proto.post
    local ok = pcall(function()
        local wrapped = setmetatable({
            OnClientEvent = raw.OnClientEvent,
            FireServer = function(_, a, b, c, ...)
                PostHook.count = PostHook.count + 1
                if Roar.roaring and ((a == "Attacks" and b == "Slash" and c == true)
                    or (a == "Hitboxes" and b == "Register")
                    or (a == "Spears" and b == "S_Explode")) then
                    PostHook.blocked = PostHook.blocked + 1
                    return
                end
                if Roar.bossRoaring and a == "Hitboxes" and b == "Register" and Roar.onBoss(c) then
                    PostHook.blocked = PostHook.blocked + 1
                    return
                end
                return raw:FireServer(a, b, c, ...)
            end,
        }, { __index = raw })
        Proto.post = wrapped
        PostHook.wrapped = true
    end)
    return ok
end

-- Tra ve boss cha cua 1 part (walk up den folder Titans)
PostHook.onBoss = function(part)
    local folder = workspace:FindFirstChild("Titans")
    local cur = part
    while cur and cur.Parent ~= folder do cur = cur.Parent end
    return cur ~= nil and Roar.isBossModel(cur)
end

-- ============================== REAL INPUT ENGINE (v2.076) ==============================
-- Goc re cua loi "Kills 0 / KPM 0.0": (1) M1 qua VirtualInputManager khong tao packet
-- that o nhieu executor -> server khong nhan sat thuong; (2) KillTrack chi duoc ghi khi
-- remote FireServer thanh cong, nen moi kill bang duong M1 deu vo hinh voi bo dem.
-- Giai: thang 4 muc remote -> Tool:Activate -> CAS callback replay -> VIM click,
-- va ghi KillTrack o MOI muc.
local RealInput = { binds = {}, installed = false, path = "-", lastUse = "-", attempts = 0 }
local CAS = game:GetService("ContextActionService")
local UIS = game:GetService("UserInputService")

local function synthInput(x, y)
    local o
    if not pcall(function() o = Instance.new("InputObject") end) or not o then return nil end
    pcall(function()
        o.UserInputType = Enum.UserInputType.MouseButton1
        o.UserInputState = Enum.UserInputState.Begin
        o.Position = Vector3.new(x or 0, y or 0, 0)
        o.Delta = Vector3.new(0, 0, 0)
        o.KeyCode = Enum.KeyCode.Unknown
    end)
    return o
end

RealInput.install = function()
    if RealInput.installed then return end
    if not hookmetamethod or not getnamecallmethod then return end
    local prev
    local ok = pcall(function()
        prev = hookmetamethod(game, "__namecall", function(self, ...)
            local m = getnamecallmethod()
            if self == CAS and (m == "BindAction" or m == "BindActionAtPriority") then
                local a = { ... }
                if type(a[1]) == "string" and type(a[2]) == "function" then
                    RealInput.binds[a[1]] = a[2]
                end
            end
            if prev then return prev(self, ...) end
        end)
    end)
    if not ok or not prev then return end
    RealInput.installed = true
    log(2, "RealInput hook on, CAS binds se duoc thu lai")
end

RealInput.act = {
    tool = function()
        -- v2.077: tu equip vu khi tu Backpack (truoc day chi tim Tool da equip -> fail im lang)
        local tool = equipWeapon()
        if not tool then return false end
        if not pcall(function() tool:Activate() end) then return false end
        -- Activate thanh cong KHONG dong nghia da gui packet: Farm.m1 doi chieu Hook.outCount
        return true
    end,
    cas = function(x, y)
        if not RealInput.installed then RealInput.install() end
        local inp = synthInput(x, y)
        if not inp then return false end
        local n = 0
        for name, fn in pairs(RealInput.binds) do
            pcall(fn, name, Enum.UserInputState.Begin, inp)
            pcall(fn, name, Enum.UserInputState.End, inp)
            n = n + 1
        end
        return n > 0
    end,
    vim = function(x, y, nape)
        return Swing.tap(nape)
    end,
}

-- ============================== DXZ CORE PORT (v2.080 - logic port tu DxZHub Kaitun) ==============================
-- Port nguyen lop giao thuc AOTR tu p3.txt (DxZHub Kaitun), tap hop lai vao kien truc Udum:
--   1) Chuoi tan cong: POST "Attacks","Slash",true -> POST "Hitboxes","Register",NapePart,dmg,dur -> POST "Attacks","Slash",false
--   2) Reload kiem: GET "Blades","Reload" (true = OK) -> fail thi giup R qua VIM nhu DxZ
--   3) Crate: workspace.Waves.Crates.Crate_<ten> ; Occupied nil + Active true ; grab = dung tren crate (+4) -> wait 0.15 -> GET "Equipment","Crate"
--   4) Planner lobby: chon mission theo quest con thieu (Utgard/Giant Forest/Outskirts)
--   5) Top Slash: keo nape titan ve nguoi bang AssemblyLinearVelocity roi ban Register
local LP = game:GetService("Players").LocalPlayer
local DxZ = { TIERS = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Divine" },
    GOALS = { Towers = 3, ["Retrieve Missing Supplies"] = 2, ["Defend Missing Supplies"] = 2,
        ["Ice Burst Stones"] = 2, Escort = 2 }, done = nil }

DxZ.ready = function()
    return Proto and Proto.post and Proto.post.Parent ~= nil
end

DxZ.napeParts = function(model)
    local hb = model and model:FindFirstChild("Hitboxes")
    local hit = hb and hb:FindFirstChild("Hit")
    if not hit then return {} end
    local out = {}
    local nape = hit:FindFirstChild("Nape")
    if nape then
        out[1] = nape
    else
        -- boss: tat ca BasePart trong Hit deu la diem sat thuong hop le (toi da 4)
        for _, p in ipairs(hit:GetChildren()) do
            if p:IsA("BasePart") then
                out[#out + 1] = p
                if #out >= 4 then break end
            end
        end
    end
    return out
end

DxZ.registerHit = function(part)
    if not (part and DxZ.ready()) then return false end
    return pcall(Proto.post.FireServer, Proto.post, "Hitboxes", "Register", part,
        200 + math.random() * 40, 0.25 + math.random() * 0.4)
end

DxZ.cycle = function(model)
    if not DxZ.ready() then return 0 end
    local parts = DxZ.napeParts(model)
    if #parts == 0 then return 0 end
    local n = 0
    pcall(function() Proto.post:FireServer("Attacks", "Slash", true) end)
    local cap = CFG.RegisterCap or 2
    for _, p in ipairs(parts) do
        if DxZ.registerHit(p) then n = n + 1 end
        if n >= cap then break end
    end
    pcall(function() Proto.post:FireServer("Attacks", "Slash", false) end)
    if n > 0 then
        Hook.outCount = (Hook.outCount or 0) + n
        RealInput.path = "DXZ"
        RealInput.lastUse = "DXZ"
    end
    return n
end

DxZ.reloadBlades = function()
    if not DxZ.ready() then return false end
    local ok = false
    pcall(function() ok = Proto.get:InvokeServer("Blades", "Reload") == true end)
    if ok then
        RealInput.path = "DXZ-RELOAD"
        return true
    end
    -- remote khong duoc -> lui ve giup R nhu DxZ lam
    pcall(function()
        local vim = game:GetService("VirtualInputManager")
        vim:SendKeyEvent(true, Enum.KeyCode.R, false, game)
        task.wait(0.1)
        vim:SendKeyEvent(false, Enum.KeyCode.R, false, game)
    end)
    return false
end

DxZ.autoReload = function()
    if not CFG.AutoReloadBlades then return end
    if os.clock() - (DxZ._lastReload or 0) < 10 then return end
    DxZ._lastReload = os.clock()
    -- chi reload khi dang roi (khong co target) de khong tri hoan farm
    local _, nd = Targeting.nearestInfo()
    if nd and nd < (CFG.FarmRange or 500) then return end
    State.ReloadBusy = true
    local ok = DxZ.reloadBlades()
    task.wait(0.3)
    State.ReloadBusy = nil
end

DxZ.pull = function(model)
    if not CFG.TopSlash then return end
    local parts = DxZ.napeParts(model)
    local p = parts[1]
    if not p then return end
    local ch = LP.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local d = root.Position - p.Position
    local dist = d.Magnitude
    if dist < 6 or dist > (CFG.FarmRange or 500) then return end
    pcall(function()
        p.AssemblyLinearVelocity = d.Unit * (CFG.PullSpeed or 80)
    end)
end

DxZ.halted = function()
    return (Roar and Roar.hold) or State.CrateBusy or State.ReloadBusy or false
end

-- Crate: quet theo dung cau truc Waves.Crates.Crate_<ten>
local Crate = { done = nil, busy = false }
Crate.scan = function()
    local w = workspace:FindFirstChild("Waves")
    local f = w and w:FindFirstChild("Crates")
    local c = f and f:FindFirstChild("Crate_" .. tostring(LP.Name))
    if not c or c == Crate.done then return nil, nil end
    local part = c:FindFirstChild("Hitbox") or c:FindFirstChild("Box")
    if not (part and part:IsA("BasePart")) then
        part = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart", true)
    end
    if not part then return nil, nil end
    local occObj = c:FindFirstChild("Occupied")
    local occ = occObj and occObj.Value or c:GetAttribute("Occupied")
    if occ ~= nil and occ ~= false then return nil, nil end -- nguoi khac dang nhat
    local actObj = c:FindFirstChild("Active")
    local act = actObj and actObj.Value or c:GetAttribute("Active")
    if act == false then return nil, nil end
    return c, part
end

Crate.grab = function(c, part)
    if Crate.busy then return false end
    Crate.busy = true
    State.CrateBusy = true
    local ok = false
    pcall(function()
        local ch = LP.Character
        local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local pos = part.Position
        ch:PivotTo(CFrame.new(pos + Vector3.new(0, 4, 0)))
        task.wait(0.15)
        if Proto.get then ok = Proto.get:InvokeServer("Equipment", "Crate") ~= nil end
    end)
    if ok then
        Crate.done = c
        Hook.outCount = (Hook.outCount or 0) + 1
        RealInput.path = "DXZ-CRATE"
    end
    State.CrateBusy = false
    Crate.busy = false
    return ok
end

Crate.tick = function()
    if not CFG.AutoCrate then return end
    if DxZ.halted() then return end
    if game.PlaceId ~= nil and workspace:FindFirstChild("Waves") == nil then return end
    local c, part = Crate.scan()
    if c and part then Crate.grab(c, part) end
end

-- Planner lobby: chon mission theo quest con thieu (port planFor cua DxZ)
DxZ.planFor = function(cur)
    local function need(tag)
        return ((cur and cur[tag]) or 0) < (DxZ.GOALS[tag] or 0)
    end
    if need("Towers") then
        return { map = "Utgard", obj = "Skirmish" }
    end
    if need("Retrieve Missing Supplies") or need("Defend Missing Supplies") then
        return { map = "Giant Forest", obj = "Skirmish", mods = { Simple = true, Boring = true } }
    end
    if need("Ice Burst Stones") then
        return { map = "Outskirts", obj = "Skirmish", mods = { Simple = true, Boring = true } }
    end
    if need("Escort") then
        return { map = "Outskirts", obj = "Escort", mods = { Simple = true, Boring = true } }
    end
    -- het quest uu tien -> Skirmish Outskirts mac dinh nhu DxZ
    return { map = "Outskirts", obj = "Skirmish", mods = { Simple = true, Boring = true } }
end

-- ============================== FARM ==============================
-- ==================== DxZ SUITE v2.081 (port toan bo logic tu p3, UI Udum giu nguyen) ====================
local Dz = {
    cool = {},
    every = { Waves = 4, Blessing = 20, Towers = 25, Skills = 30, Prestige = 90, Injury = 8, Roll = 4, Missions = 8, Lobby = 30, Select = 20 },
    mRetries = 0, mBusy = false,
}
local DZ_LOBBY_PLACE = 14916516914
local DZ_SKILL_IDS = {
    ["Regen VI"] = { "89", "88", "87", "86", "85", "84", "83", "82", "81", "80", "79", "78", "77", "76", "75", "154", "73", "72", "71", "70" },
    ["Injury III"] = { "98", "97", "96", "95", "94", "93", "92", "91", "90", "80", "79", "78", "77", "76", "75", "154", "73", "72", "71", "70" },
    ["Damage V"] = { "149", "148", "147", "146", "145", "144", "143", "142", "141", "140", "139", "138", "125", "124", "123", "122", "121", "120", "119", "118", "117", "116", "115", "114", "113" },
    ["Crit Damage V"] = { "137", "136", "135", "134", "133", "132", "131", "130", "129", "128", "127", "126", "125", "124", "123", "122", "121", "120", "119", "118", "117", "116", "115", "114", "113" },
    ["Tank VIII"] = { "69", "68", "67", "66", "65", "64", "63", "62", "61", "60", "151", "58", "45", "44", "43", "42", "41", "150", "39", "38" },
    ["Health XI"] = { "57", "56", "55", "54", "53", "52", "51", "50", "49", "48", "47", "46", "45", "44", "43", "42", "41", "150", "39", "38" },
}

local function dzRemotes()
    if Dz._g and Dz._g.Parent then return Dz._g, Dz._p end
    local ok, g, p = pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        local a = rs:FindFirstChild("Assets") or rs:WaitForChild("Assets", 5)
        if not a then return nil, nil end
        local m = a:FindFirstChild("Remotes") or a:WaitForChild("Remotes", 5)
        if not m then return nil, nil end
        return m:FindFirstChild("GET") or m:WaitForChild("GET", 5), m:FindFirstChild("POST") or m:WaitForChild("POST", 5)
    end)
    if ok then Dz._g, Dz._p = g, p end
    return Dz._g, Dz._p
end

local function dzGet(...)
    local g = dzRemotes()
    if not g then return nil end
    local ok, res = pcall(function(a, ...) return a:InvokeServer(...) end, g)
    if ok then return res end
    return nil
end

local function dzPost(...)
    local _, p = dzRemotes()
    if not p then return false end
    return pcall(function(ev, ...) ev:FireServer(...) end, p)
end

local function dzDue(key)
    local t = os.clock()
    if t - (Dz.cool[key] or 0) < (Dz.every[key] or 10) then return false end
    Dz.cool[key] = t
    return true
end

local function dzLobby()
    if DZ_LOBBY_PLACE then return game.PlaceId == DZ_LOBBY_PLACE end
    return not workspace:FindFirstChild("Waves") and not workspace:FindFirstChild("Titans")
end

Dz.waves = function()
    if not CFG.DzAutoWaves or not dzDue("Waves") then return end
    if workspace:FindFirstChild("Waves") then dzPost("Waves", "Update") end
end

Dz.blessing = function()
    if not CFG.DzAutoBlessing or not dzDue("Blessing") then return end
    if not workspace:FindFirstChild("Waves") then return end
    dzGet("Waves", "Blessing", "Spin")
end

Dz.towers = function()
    if not CFG.DzAutoTowers or not dzDue("Towers") then return end
    if not workspace:FindFirstChild("Waves") then return end
    dzPost("Quests", "Update_Spear_Towers", true)
    task.delay(0.4, function() pcall(function() dzPost("Quests", "Update_Spear_Towers") end) end)
end

Dz.skills = function()
    if not CFG.DzAutoSkills or not dzDue("Skills") then return end
    if not dzLobby() then return end
    local ids = DZ_SKILL_IDS[CFG.DzSkillName]
    if not ids then return end
    dzGet("S_Equipment", "Skill_State", 1, ids[1])
end

Dz.prestige = function()
    if not CFG.DzAutoPrestige or not dzDue("Prestige") then return end
    if not dzLobby() then return end
    local boost = ({ Luck = "1", EXP = "2", Gold = "3" })[CFG.DzPresBoost] or "1"
    dzGet("S_Equipment", "Prestige", { Boosts = boost })
end

Dz.injury = function()
    if not CFG.DzAutoInjury or not dzDue("Injury") then return end
    if not dzLobby() then return end
    if not CFG.DzInjuryPart or CFG.DzInjuryPart == "" then return end
    dzGet("S_Equipment", "Injury", CFG.DzInjuryPart)
end

Dz.roll = function()
    if not CFG.DzAutoRoll or not dzDue("Roll") then return end
    if not dzLobby() then return end
    dzGet("Family", "Roll", CFG.DzRollKind)
end

-- ==== DxZ HQ upgrade (port tu p3): tele den hitbox Waves/Zones/Upgrade, giu CFrame + firetouchinterest, sau do GET("Waves","Upgrade",{kind}) ====
Dz.hq = function()
    if not CFG.DzHQUpgrades or Dz.hqBusy then return end
    if not dzDue("HQ") then return end
    if dzLobby() then return end -- chi co nghia trong tran
    local kinds = {}
    for kind in string.gmatch(tostring(CFG.DzHQKinds or ""), "[^,]+") do
        kind = kind:gsub("^%s+", ""):gsub("%s+$", "")
        if kind ~= "" then table.insert(kinds, kind) end
    end
    if #kinds == 0 then return end
    Dz.hqBusy = true
    task.spawn(function()
        pcall(function()
            local zones = workspace:FindFirstChild("Waves")
            zones = zones and zones:FindFirstChild("Zones")
            local zone = zones and zones:FindFirstChild("Upgrade")
            local hb = zone and (zone:FindFirstChild("Hitbox") or zone:FindFirstChildWhichIsA("BasePart"))
            if not hb then return end
            local char = LP.Character
            local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart"))
            if not hrp then return end
            local startCF = hrp.CFrame
            local function inside()
                for _ = 1, 8 do
                    hrp.CFrame = hb.CFrame + Vector3.new(0, 3, 0)
                    if firetouchinterest then pcall(firetouchinterest, hrp, hb, 0) end
                    task.wait(0.05)
                end
            end
            for _, kind in ipairs(kinds) do
                local node = workspace:FindFirstChild("Waves")
                node = node and node:FindFirstChild("Upgrades")
                node = node and node:FindFirstChild(kind)
                local cost = node and tonumber(node:GetAttribute("Cost")) or nil
                local ok, res = pcall(function() return dzGet("Waves", "Upgrade", { kind }) end)
                if ok and res == false then
                    if CFG.WebhookEnabled then pcall(Webhook.send, "HQ Upgrade", kind .. " bi tu choi" .. (cost and (" (cost " .. cost .. ")") or ""), 0xE67E22) end
                end
                task.wait(0.3)
            end
            inside()
            task.wait(tonumber(CFG.DzHQHold) or 2.5)
            hrp.CFrame = startCF
        end)
        Dz.hqBusy = false
    end)
end

-- ==== DxZ upgrade loop (port tu p3): lap mua lien tuc theo plan khi con tien ====
Dz.upgrade = function()
    if not CFG.DzHQUpgrades then return end
    if dzLobby() then return end
    if (Dz.cool.Upgrade or 0) > os.clock() then return end
    Dz.cool.Upgrade = os.clock() + (tonumber(CFG.DzHQEvery) or 45)
    local kinds = {}
    for kind in string.gmatch(tostring(CFG.DzHQKinds or ""), "[^,]+") do
        kind = kind:gsub("^%s+", ""):gsub("%s+$", "")
        if kind ~= "" then table.insert(kinds, kind) end
    end
    task.spawn(function()
        pcall(function()
            for _, kind in ipairs(kinds) do
                local ok, res = pcall(function() return dzGet("Waves", "Upgrade", { kind }) end)
                if ok and res == false then break end -- het tien / tu choi, dung loop
                task.wait(0.25)
            end
        end)
    end)
end

-- ==== DxZ auto equip skill vao hotbar (port tu p3): GET("S_Equipment","Skill_State", slot, id) ====
Dz.equip = function()
    if not CFG.DzAutoEquipSkill or not dzDue("Equip") then return end
    if not dzLobby() then return end
    local id = DZ_SKILL_IDS[CFG.DzSkillPick]
    if not id or #id == 0 then return end
    task.spawn(function()
        pcall(function()
            -- doc hotbar hien tai tu Functions/Settings/Get -> Slots[Current_Slot].Skills
            local hb = nil
            local ok, res = pcall(function() return dzGet("Functions", "Settings", "Get") end)
            if ok and type(res) == "table" then
                local slots = res.Slots or {}
                local cur = slots[res.Current_Slot or LP:GetAttribute("Slot") or 1]
                hb = cur and cur.Skills or nil
            end
            local tried, placed = {}, nil
            local order = { 4, 5, 2, 3, 1 }
            for _, slot in ipairs(order) do
                if hb and hb[slot] == id[1] then placed = slot break end
                if not hb or not hb[slot] then
                    tried[slot] = true
                    local ok, r, r2 = pcall(function() return dzGet("S_Equipment", "Skill_State", slot, id[1]) end)
                    local good = ok and (r == true or type(r) == "table" or type(r2) == "table")
                    if good then placed = slot break end
                    task.wait(0.35)
                end
            end
            if placed and CFG.WebhookEnabled then pcall(Webhook.send, "Skill", "Trang bi " .. (CFG.DzSkillPick or "?") .. " vao slot " .. placed, 0x2ECC71) end
        end)
    end)
end

-- ==== DxZ spear volley (port tu p3): GET("Spears","S_Fire",idx) -> POST("Spears","S_Explode", pos, arg) xN -> POST("Spears","Reset") ====
Dz.spear = function()
    if not CFG.DzSpearVolley or Dz.spearBusy then return end
    if (Dz.cool.Spear or 0) > os.clock() then return end
    if dzLobby() then return end
    if Roar.isRoaring then
        local okR, roar = pcall(Roar.isRoaring)
        if okR and roar then Dz.cool.Spear = os.clock() + 2 return end
    end
    local n = math.max(1, math.min(tonumber(CFG.DzSpearCount) or 4, 8))
    local positions = {}
    local okP = pcall(function()
        local okF, fn = pcall(function() return Targeting.napePos end)
        for _, t in ipairs(Targeting.getTitans and Targeting.getTitans() or {}) do
            local np = Targeting.napePos and Targeting.napePos(t) or nil
            if np then table.insert(positions, np) end
        end
    end)
    if not okP or #positions == 0 then return end
    local myChar = LP.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myHRP then
        local filtered = {}
        local maxD = tonumber(CFG.DzSpearMaxDist) or 250
        for _, pos in ipairs(positions) do
            if (pos - myHRP.Position).Magnitude <= maxD then table.insert(filtered, pos) end
        end
        positions = filtered
    end
    if #positions == 0 then return end
    Dz.spearBusy = true
    task.spawn(function()
        pcall(function()
            local idx = 1
            local ok, res = pcall(function() return dzGet("Spears", "S_Fire", tostring(idx)) end)
            if not (ok and res == true) then
                ok, res = pcall(function() return dzGet("Spears", "S_Fire", tostring(n)) end)
            end
            if ok and res == true then
                task.wait(0.03)
                for i = 1, n do
                    dzPost("Spears", "S_Explode", positions[((i - 1) % #positions) + 1], tostring(n))
                end
                dzPost("Spears", "Reset")
                Dz.cool.Spear = os.clock() + (tonumber(CFG.DzSpearEvery) or 8)
                if CFG.WebhookEnabled then pcall(Webhook.send, "Spear", "Volley " .. n .. " qua " .. #positions .. " nape", 0x3498DB) end
            else
                Dz.cool.Spear = os.clock() + 5
            end
        end)
        Dz.spearBusy = false
    end)
end

-- ==== DxZ Impact grab (port tu p3): KHONG ban remote — hook POST.OnClientEvent("Skills","Impact",obj), tele den obj.Position ====
Dz.impactInit = function()
    if Dz._impactHook then return end
    Dz._impactHook = true
    task.spawn(function()
        pcall(function()
            local _, p = dzRemotes()
            if not p then return end
            p.OnClientEvent:Connect(function(cat, name, obj)
                if cat ~= "Skills" or name ~= "Impact" or not obj then return end
                local pos = nil
                if typeof(obj) == "Vector3" then pos = obj
                elseif typeof(obj) == "Instance" and obj:IsA("BasePart") then pos = obj.Position
                elseif type(obj) == "table" and obj.Position then pos = obj.Position end
                if not pos then return end
                if CFG.DzImpactNotify and CFG.WebhookEnabled then pcall(Webhook.send, "Impact", "Phat hien Impact tai " .. tostring(pos), 0x9B59B6) end
                if not CFG.DzImpactGrab then return end
                local char = LP.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp then hrp.CFrame = CFrame.new(pos + Vector3.new(0, 6, 0)) end
            end)
        end)
    end)
end

Dz.lobby = function()
    if not CFG.DzAutoLobby or not dzDue("Lobby") then return end
    if dzLobby() then return end
    dzGet("Functions", "Teleport", "Lobby")
end

Dz.selectSlot = function()
    if not CFG.DzAutoSelect or not dzDue("Select") then return end
    if LP:GetAttribute("Slot") then return end
    dzGet("Functions", "Select", tonumber(CFG.DzSlot) or 1)
end

Dz.missions = function()
    if not CFG.DzMissions or Dz.mBusy then return end
    if not dzLobby() then Dz.mRetries = 0 return end
    if not dzDue("Missions") then return end
    Dz.mBusy = true
    task.spawn(function()
        pcall(function()
            local res = dzGet("S_Missions", "Create", {
                Difficulty = tostring(CFG.DzMDiff or "Normal"),
                Type = tostring(CFG.DzMType or "Missions"),
                Name = tostring(CFG.DzMName or "Trost"),
                Objective = tostring(CFG.DzMObj or "Colossal Titan"),
            })
            if res == nil then
                Dz.mRetries = math.min(Dz.mRetries + 1, 5)
                return
            end
            Dz.mRetries = 0
            task.wait(1)
            if dzLobby() then dzGet("S_Missions", "Start") end
        end)
        Dz.mBusy = false
        if Dz.mRetries > 0 then
            Dz.cool.Missions = os.clock() + math.min(Dz.mRetries * 2, 20)
        end
    end)
end

Dz.tick = function()
    Dz.impactInit()
    Dz.waves(); Dz.blessing(); Dz.towers(); Dz.skills(); Dz.prestige()
    Dz.injury(); Dz.roll(); Dz.lobby(); Dz.selectSlot(); Dz.missions()
    Dz.hq(); Dz.upgrade(); Dz.equip(); Dz.spear()
end

local Farm = {}

Farm.track = function(model)
    if not model or not model.Parent then return end
    if not State.KillTrack[model] then
        State.KillTrack[model] = { hp = getHP(model), t = os.clock() }
    end
end

local function attackTemplate()
    if State.Learned and State.Learned.name then return State.Learned end
    if State.SwingCandidate then
        local kinds, vals = {}, {}
        local args = State.SwingCandidate.args or {}
        for i = 1, #args do
            kinds[i], vals[i] = classifyArg(args[i])
        end
        State.Learned = { name = State.SwingCandidate.name, path = State.SwingCandidate.name,
            kinds = kinds, vals = vals, argc = #args, at = 0 }
        return State.Learned
    end
    if CFG.LearnedName and CFG.LearnedName ~= "" and CFG.LearnedKinds and CFG.LearnedArgc > 0 then
        State.Learned = { name = CFG.LearnedName, kinds = CFG.LearnedKinds,
            vals = CFG.LearnedVals, argc = CFG.LearnedArgc, at = 0 }
        return State.Learned
    end
    return nil
end

Farm.findAttackRemote = function()
    local tpl = attackTemplate()
    if tpl then
        local r = RemoteCache.byName[tpl.name]
        if r and r.Parent then return r end
        local r2 = RemoteCache.find(tpl.name)
        if r2 then return r2 end
    end
    local pats = CFG.NapeOnly
        and { "attack", "slash", "nape", "hit", "swing", "damage", "cut", "skill", "stab", "strike", "blade" }
        or { "attack", "slash", "hit", "swing", "damage", "cut", "skill", "stab", "strike", "blade" }
    for _, r in ipairs(RemoteCache.all) do
        if r.Parent and matchesAny(r.Name, pats) then return r end
    end
    return nil
end

Farm.m1 = function(target, nape)
    State.Status = "M1 " .. tostring(RealInput.lastUse)
    local cam = workspace.CurrentCamera
    local x, y = 0, 0
    if cam then
        if CFG.M1Aim and nape then
            pcall(function() cam.CFrame = CFrame.lookAt(cam.CFrame.Position, nape) end)
        end
        local vp = cam.ViewportSize
        x, y = vp.X / 2, vp.Y / 2
        if nape then
            local ok2, sp = pcall(function() return cam:WorldToViewportPoint(nape) end)
            if ok2 and sp and sp.Z > 0 then
                x = clamp(sp.X, 40, vp.X - 40)
                y = clamp(sp.Y, 60, vp.Y - 60)
            end
        end
    end
    local order = { "tool", "cas", "vim" }
    if RealInput.path == "cas" then order = { "cas", "tool", "vim" }
    elseif RealInput.path == "vim" then order = { "vim", "tool", "cas" } end
    -- v2.077: mo cua so tuong quan cho MOI duong (truoc day chi Swing.tap mo -> Spy khong bao gio hoc)
    State.SwingAt = os.clock()
    local sent, used = false, "-"
    local before = Hook.outCount
    for _, name in ipairs(order) do
        local fn = RealInput.act[name]
        if fn then
            if pcall(fn, x, y, nape) then
                used = name
                task.wait(0.06) -- packet cua script game roi ra sau 1-2 frame
                if Hook.outCount > before then
                    sent = true
                    break
                end
            end
        end
    end
    if Hook.outCount > before then sent = true end
    -- v2.078: khi M1 that da di (outCount tang), ghi hit ngay qua POST de sat thuong duoc tinh
    if sent then
        local parts = Proto.napeParts(target and target.model)
        if #parts > 0 then
            Proto.attackCycle(parts)
            State.Status = "M1+PROTO"
        end
    end
    if sent then
        RealInput.lastUse = used
        RealInput.path = used
    end
    RealInput.attempts = RealInput.attempts + 1
    Farm.track(target and target.model)
    return sent
end

Farm.fire = function(target, strat)
    if not target or not target.model or not target.model.Parent then return false end
    strat = strat or 1
    -- v2.080: uu tien chuoi DxZ (Slash true -> Register nape -> Slash false) truoc moi duong khac
    if not DxZ.halted() and DxZ.cycle(target.model) > 0 then
        Farm.track(target.model)
        if CFG.TopSlash then DxZ.pull(target.model) end
        return true
    end
    local nape = Targeting.napePos(target.model)
    if CFG.ArgJitter and nape then
        nape = nape + Vector3.new(rand(-0.35, 0.35), rand(-0.25, 0.15), rand(-0.35, 0.35))
    end
    local args
    local tpl = attackTemplate()
    if tpl then
        args = buildReplayArgs(tpl, target, nape, strat)
    else
        if CFG.NapeOnly then
            args = { target.model, nape }
        else
            args = { target.model }
        end
    end
    local r = Farm.findAttackRemote()
    if not r then
        -- v2.078: cong khai GET/POST da biet truoc -> dung protocol truc tiep thay cho M1 moi
        local parts = Proto.napeParts(target.model)
        if #parts > 0 and Proto.attackCycle(parts) > 0 then
            State.Status = "PROTO"
            State.KillTrack[target.model] = { hp = getHP(target.model), t = os.clock() }
            return true
        end
        return Farm.m1(target, nape)
    end
    local ok, err = fireRemote(r, args)
    if not ok then
        State.LastError = tostring(err)
        return false
    end
    State.KillTrack[target.model] = { hp = getHP(target.model), t = os.clock() }
    return true
end

Farm.attack = function(target)
    local myHRP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    if not myHRP or not target then return end
    task.wait(AntiBan.reactionDelay())
    local hits, gap = 1, 0
    if CFG.BurstFire and math.random() < 0.7 then
        hits, gap = math.random(2, 4), rand(0.10, 0.18)
    end
    local strat = State.StratIdx
    local hpBefore = getHP(target.model)
    local fired = 0
    for i = 1, hits do
        local ok = Farm.fire(target, strat)
        if not ok then break end
        fired = fired + 1
        if i < hits then task.wait(gap) end
    end
    if fired == 0 then
        pcall(Farm.m1, target, Targeting.napePos(target.model))
    end
    if fired > 0 then
        State.Status = "FARMING"
        if CFG.Strategy then
            task.wait(0.35)
            local alive = target.model.Parent ~= nil
            local hpAfter = alive and getHP(target.model) or -1
            if alive and hpAfter >= 0 and hpBefore and hpBefore >= 0 and hpAfter < hpBefore then
                State.StratFail = 0
            else
                State.StratFail = State.StratFail + 1
                if State.StratFail >= (CFG.StrategyFailMax or 3) then
                    State.StratFail = 0
                    State.StratIdx = (State.StratIdx % 3) + 1
                    log(2, "Strategy shift ->", State.StratIdx)
                end
            end
        end
    end
end

Farm.confirmKills = function()
    local now = os.clock()
    for m, v in pairs(State.KillTrack) do
        local gone = (m.Parent == nil) or false
        local hp = gone and -1 or getHP(m)
        if gone or (hp >= 0 and hp <= 0) then
            State.RealKills = State.RealKills + 1
            table.insert(State.KillTimes, now)
            if #State.KillTimes > 300 then table.remove(State.KillTimes, 1) end
            State.Status = "KILL"
            if CFG.WebhookOnKill then
                Webhook.send("Kill", string.format("Titan **%s** xua tan | Real kills **%d**",
                    m.Name, State.RealKills), 0x2ECC40)
            end
            State.KillTrack[m] = nil
        elseif now - v.t > 15 then
            State.KillTrack[m] = nil
        end
    end
end

Farm.tick = function()
    -- v2.077: theo doi HP titan trong tam ngan -> kill van duoc dem du farm bang duong nao
    do
        local myHRP0 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if myHRP0 and CFG.FarmEnabled then
            for _, e in ipairs(Targeting.getTitans()) do
                if e.hrp and e.hrp.Parent
                    and (e.hrp.Position - myHRP0.Position).Magnitude <= (CFG.FarmGap or 6) + 40 then
                    Farm.track(e.model)
                end
            end
        end
    end
    Farm.confirmKills()
    if State.Busy then return end
    if not CFG.FarmEnabled then State.Status = "IDLE" return end
    if AntiBan.isIdle() or State.InCooldown then return end
    if CFG.ThreatEnabled and State.ThreatPaused then State.Status = "PAUSED" return end
    if not AntiBan.checkRate() or not AntiBan.checkSession() then return end
    if os.clock() - State.LastFire < AntiBan.humanDelay() then return end
    State.LastFire = os.clock()

    if not (LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")) then
        State.Status = "WAIT CHAR"
        return
    end
    local target = Targeting.pick()
    if not target then
        local _, nearestDist = Targeting.nearestInfo()
        if State.NoTargetSince == 0 then State.NoTargetSince = os.clock() end
        if nearestDist then
            State.Status = string.format("NO TARGET (%.0fm > %dm)", nearestDist, CFG.FarmRange)
        else
            State.Status = "NO TARGET (0 titan)"
        end
        if CFG.AutoHop and os.clock() - State.NoTargetSince > (CFG.HopIdleSec or 25)
            and os.clock() - Resil.lastRejoin > 60 then
            State.NoTargetSince = os.clock()
            Resil.hop()
        end
        return
    end
    State.NoTargetSince = 0

    local myHRP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    local myHum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
    if CFG.AutoRetreat and myHum and myHRP
        and (myHum.Health / math.max(myHum.MaxHealth, 1)) < CFG.RetreatHP then
        State.Status = "RETREAT"
        if os.clock() - State.LastApproach > 1.5 then
            State.LastApproach = os.clock()
            local dir = (myHRP.Position - target.hrp.Position)
            if dir.Magnitude > 0.01 then
                dir = dir.Unit
                pcall(function()
                    myHRP.CFrame = CFrame.lookAt(myHRP.Position + dir * 22, target.hrp.Position)
                end)
            end
        end
        return
    end
    if CFG.TeleNape then
        local stand, napePos = Targeting.standPos(target.model)
        if stand and napePos then
            local dist = (stand - myHRP.Position).Magnitude
            if dist > 3 or os.clock() - (State.LastNapeTele or 0) > 0.6 then
                State.LastNapeTele = os.clock()
                State.Status = "TELE NAPE"
                pcall(function()
                    myHRP.CFrame = CFrame.lookAt(stand, napePos)
                end)
            end
        else
            local d = (target.hrp.Position - myHRP.Position).Magnitude
            if d > (CFG.FarmGap or 6) + 2 and os.clock() - State.LastApproach > 0.45 then
                State.LastApproach = os.clock()
                local dir = (target.hrp.Position - myHRP.Position).Unit
                local step = CFG.SmoothApproach
                    and math.min(d - (CFG.FarmGap or 6), CFG.SmoothStep or 16)
                    or math.max(d - (CFG.FarmGap or 6), 0)
                pcall(function()
                    myHRP.CFrame = CFrame.lookAt(myHRP.Position + dir * step, target.hrp.Position)
                end)
            end
        end
    elseif CFG.AutoApproach and myHRP then
        local d = (target.hrp.Position - myHRP.Position).Magnitude
        if d > (CFG.FarmGap or 6) + 2 and os.clock() - State.LastApproach > 0.45 then
            State.LastApproach = os.clock()
            local dir = (target.hrp.Position - myHRP.Position).Unit
            local step
            if CFG.SmoothApproach then
                step = math.min(d - (CFG.FarmGap or 6), CFG.SmoothStep or 16)
            else
                step = math.max(d - (CFG.FarmGap or 6), 0)
            end
            pcall(function()
                myHRP.CFrame = CFrame.lookAt(myHRP.Position + dir * step, target.hrp.Position)
            end)
        end
    end

    State.Busy = true
    local ok, err = pcall(Farm.attack, target)
    if not ok then State.LastError = tostring(err) end
    State.Busy = false

    if CFG.AoE then
        local myHRP2 = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if myHRP2 then
            local cnt = 0
            for _, e in ipairs(Targeting.getTitans()) do
                if e ~= target and e.hrp and e.hrp.Parent then
                    local d = (e.hrp.Position - myHRP2.Position).Magnitude
                    if d <= (CFG.FarmRange or 90) * 1.3 then
                        pcall(Farm.fire, e)
                        cnt = cnt + 1
                        if cnt >= (CFG.AoECap or 6) then break end
                    end
                end
            end
        end
    end
end

-- ============================== PLAYER MODS ==============================
local Player = {}
Player.tick = function()
    local c = LP.Character
    if not c then return end
    local hum = c:FindFirstChildOfClass("Humanoid")
    if hum then
        if CFG.SpeedHack then hum.WalkSpeed = CFG.WalkSpeed end
        if CFG.JumpHack then hum.JumpPower = CFG.JumpPower end
        if CFG.InfStamina then
            pcall(function()
                c:SetAttribute("Stamina", 100)
                c:SetAttribute("MaxStamina", 100)
            end)
        end
    end
    if CFG.Noclip and os.clock() - (Player._lastNc or 0) > 0.25 then
        Player._lastNc = os.clock()
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end
end

-- ============================== ESP ==============================
local ESP = { objects = {} }
ESP.clear = function()
    for _, o in pairs(ESP.objects) do
        for _, d in pairs(o) do if d.Remove then d:Remove() end end
    end
    ESP.objects = {}
end

ESP.tick = function()
    if not CFG.ESPEnabled or not Drawing then
        if next(ESP.objects) then ESP.clear() end
        return
    end
    Camera = workspace.CurrentCamera or Camera
    if not Camera then return end
    local color = ESPColors[CFG.ESPColor] or ESPColors.Red
    local seen = {}
    local myHRP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
    for _, e in ipairs(Targeting.getTitans()) do
        local pos, on = Camera:WorldToViewportPoint(e.hrp.Position)
        if on then
            seen[e.model] = true
            local o = ESP.objects[e.model]
            if not o then
                o = { box = Drawing.new("Square"), name = Drawing.new("Text"),
                    hp = Drawing.new("Text"), dist = Drawing.new("Text"),
                    dot = Drawing.new("Circle") }
                o.box.Thickness, o.box.Filled = 1.5, false
                o.name.Size, o.name.Center, o.name.Outline = 13, true, true
                o.hp.Size, o.hp.Center, o.hp.Outline = 12, true, true
                o.dist.Size, o.dist.Center, o.dist.Outline = 11, true, true
                o.dot.Thickness, o.dot.Filled, o.dot.Radius = 2, true, 4
                ESP.objects[e.model] = o
            end
            local depth = clamp(pos.Z, 8, 250)
            local h = clamp(4200 / depth, 26, 220)
            local w = h * 0.62
            o.box.Size = Vector2.new(w, h)
            o.box.Position = Vector2.new(pos.X - w / 2, pos.Y - h / 2)
            o.box.Color, o.box.Visible = color, true
            o.name.Text = e.model.Name
            o.name.Position = Vector2.new(pos.X, pos.Y - h / 2 - 16)
            o.name.Color, o.name.Visible = color, true
            o.hp.Text = tostring(math.floor(e.health or 0)) .. " HP"
            o.hp.Position = Vector2.new(pos.X, pos.Y - h / 2 - 32)
            o.hp.Color, o.hp.Visible = Color3.fromRGB(120, 255, 140), CFG.ESPHealth
            if myHRP then
                o.dist.Text = math.floor((e.hrp.Position - myHRP.Position).Magnitude) .. "m"
            else
                o.dist.Text = ""
            end
            o.dist.Position = Vector2.new(pos.X, pos.Y + h / 2 + 14)
            o.dist.Color, o.dist.Visible = Color3.fromRGB(240, 240, 240), CFG.ESPDistance
            if CFG.ESPNape then
                local nape = Targeting.napePos(e.model)
                if nape then
                    local np, onn = Camera:WorldToViewportPoint(nape)
                    o.dot.Position = Vector2.new(np.X, np.Y)
                    o.dot.Color = Color3.fromRGB(255, 230, 70)
                    o.dot.Visible = onn
                else
                    o.dot.Visible = false
                end
            else
                o.dot.Visible = false
            end
        end
    end
    for k, o in pairs(ESP.objects) do
        if not seen[k] then
            for _, d in pairs(o) do if d.Remove then d:Remove() end end
            ESP.objects[k] = nil
        end
    end
end

-- ============================== KAITUN ==============================
local Kaitun = { lastTick = 0, actioned = {}, redeemed = false }

local KP = {
    Roll = { "roll", "spin", "family", "clan", "blood", "reroll" },
    Exchange = { "exchange", "convert", "swap", "trade" },
    Redeem = { "redeem", "code" },
    Claim = { "claim", "reward", "daily", "gift", "present" },
    Quest = { "quest", "mission", "contract", "accept", "start" },
    Spin = { "spin", "roll", "gacha", "summon" },
}

local function kFire(tag, pats, args, fn)
    local now = os.clock()
    if Kaitun.actioned[tag] and now - Kaitun.actioned[tag] < (CFG.KRefreshSec or 8) then return end
    local r
    for _, cand in ipairs(RemoteCache.all) do
        if cand.Parent and matchesAny(cand.Name, pats) then
            r = cand
            break
        end
    end
    if not r then return end
    Kaitun.actioned[tag] = now
    local a = args
    if type(a) == "function" then a = a() end
    local ok = fireRemote(r, a or {})
    if ok then
        log(2, "[Kaitun]", tag, "->", r:GetFullName())
        State.Status = "KAITUN " .. tag
    end
    if fn then fn(ok, r) end
end

Kaitun.tick = function()
    if not CFG.KaitunEnabled then return end
    local now = os.clock()
    if now - Kaitun.lastTick < (CFG.KRefreshSec or 8) then return end
    Kaitun.lastTick = now

    if CFG.KAutoRoll then
        kFire("Roll", KP.Roll, {}, nil)
    end
    if CFG.KAutoExchange then
        kFire("Exchange", KP.Exchange, { CFG.KExchangeCount })
    end
    if CFG.KAutoClaim then
        kFire("Claim", KP.Claim, {})
    end
    if CFG.KAutoQuest then
        kFire("Quest", KP.Quest, {})
    end
    if CFG.KAutoSpin then
        kFire("Spin", KP.Spin, {})
    end
    if CFG.KCustomRemote ~= "" then
        local r = RemoteCache.find(CFG.KCustomRemote)
        if r then
            local args = {}
            for _, v in ipairs(string.split(CFG.KCustomArgs or "", ",")) do
                local num = tonumber(v)
                args[#args + 1] = num or v
            end
            kFire("Custom", { tostring(CFG.KCustomRemote):lower() }, args)
        end
    end
    if CFG.KReplayPackets and State.Learned then
        local r = RemoteCache.byName[State.Learned.name]
        if r and r.Parent then
            local target = Targeting.pick()
            if target then
                local ok = fireRemote(r, buildReplayArgs(State.Learned, target,
                    Targeting.napePos(target.model), State.StratIdx))
                if ok then State.Status = "REPLAY" end
            end
        end
    end
end

Kaitun.redeem = function()
    local r
    for _, cand in ipairs(RemoteCache.all) do
        if cand.Parent and matchesAny(cand.Name, KP.Redeem) then
            r = cand
            break
        end
    end
    if not r then
        notify("Udum K307", "Khong thay remote Redeem - bat Spy roi redeem tay 1 lan", 4)
        return
    end
    local codes = { "AWESOME85K", "AOCEPOCH", "SUBTOTM3", "EXPUPCOMING", "AOTRDEV", "SUB2TOTM" }
    for _, c in ipairs(codes) do
        fireRemote(r, { c })
        task.wait(AntiBan.humanDelay())
    end
    notify("Udum K307", "Da gui " .. #codes .. " code", 4)
    State.Status = "REDEEMED"
end

-- ============================== PERF + RESILIENCE ==============================
local Perf = {}
Perf.apply = function()
    if CFG.LockFPS and CFG.LockFPS > 0 and setfpscap then pcall(setfpscap, CFG.LockFPS) end
    pcall(function()
        Lighting.GlobalShadows = not CFG.LowCPU
        if CFG.LowCPU then
            Lighting.FogEnd = 200
        end
    end)
    if CFG.LowCPU and settings then
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.LevelOne end)
    end
end

local Resil = { lastRejoin = 0 }
Resil.rejoin = function(reason)
    if not CFG.AutoRejoin then return end
    if os.time() - Resil.lastRejoin < 15 then return end
    Resil.lastRejoin = os.time()
    notify("Udum K307", "Reconnect: " .. tostring(reason), 4)
    task.wait(rand(2, 4))
    pcall(function() TPS:Teleport(game.PlaceId, LP) end)
end

Resil.hop = function()
    if os.time() - Resil.lastRejoin < 30 then return end
    Resil.lastRejoin = os.time()
    local ok, list = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(
            "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Desc&limit=10"))
    end)
    if ok and list and list.data then
        for _, s in ipairs(list.data) do
            if s.id ~= game.JobId and (s.playing or 0) > 0 and s.playing < (s.maxPlayers or 50) then
                pcall(function() TPS:TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
                return
            end
        end
    end
    Resil.rejoin("hop")
end

Resil.tick = function()
    if CFG.AutoHop and CFG.FarmEnabled and State.NoTargetSince > 0
        and os.clock() - State.NoTargetSince > CFG.HopIdleSec then
        State.NoTargetSince = 0
        Resil.hop()
    end
end

-- ============================== UI ==============================
local UI = { gui = nil, hudGui = nil, hudLabel = nil, statusLabel = nil, main = nil, visible = true }

local function page(parent)
    local sf = Instance.new("ScrollingFrame")
    sf.Size = UDim2.new(1, 0, 1, 0)
    sf.BackgroundTransparency = 1
    sf.BorderSizePixel = 0
    sf.ScrollBarThickness = 4
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Parent = parent
    return sf
end

local function cols(sf)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -10, 0, 0)
    row.Position = UDim2.new(0, 5, 0, 4)
    row.BackgroundTransparency = 1
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.Parent = sf
    local hl = Instance.new("UIListLayout")
    hl.FillDirection = Enum.FillDirection.Horizontal
    hl.Padding = UDim.new(0, 8)
    hl.Parent = row
    local mk = function(w)
        local f = Instance.new("Frame")
        f.Size = UDim2.new(w, -5, 0, 0)
        f.BackgroundTransparency = 1
        f.AutomaticSize = Enum.AutomaticSize.Y
        f.Parent = row
        local l = Instance.new("UIListLayout")
        l.Padding = UDim.new(0, 8)
        l.Parent = f
        return f
    end
    return mk(0.5), mk(0.5)
end

local function section(col, title, order)
    local box = Instance.new("Frame")
    box.Size = UDim2.new(1, 0, 0, 0)
    box.AutomaticSize = Enum.AutomaticSize.Y
    box.BackgroundColor3 = THEME.Box
    box.BackgroundTransparency = 0.1
    box.LayoutOrder = order or 0
    box.Parent = col
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
    local head = Instance.new("TextLabel")
    head.Size = UDim2.new(1, 0, 0, 26)
    head.BackgroundColor3 = THEME.Head
    head.BorderSizePixel = 0
    head.Text = "  " .. title
    head.TextColor3 = Color3.fromRGB(255, 255, 255)
    head.Font = Enum.Font.GothamBold
    head.TextSize = 13
    head.TextXAlignment = Enum.TextXAlignment.Left
    head.Parent = box
    Instance.new("UICorner", head).CornerRadius = UDim.new(0, 8)
    local inner = Instance.new("Frame")
    inner.Position = UDim2.new(0, 8, 0, 30)
    inner.Size = UDim2.new(1, -16, 0, 0)
    inner.BackgroundTransparency = 1
    inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.Parent = box
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 4)
    l.Parent = inner
    return inner
end

local function btn(sf, text, cb, order)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.BackgroundColor3 = Color3.fromRGB(70, 24, 36)
    b.TextColor3 = Color3.fromRGB(255, 235, 240)
    b.Font, b.TextSize = Enum.Font.Gotham, 13
    b.Text, b.BorderSizePixel, b.LayoutOrder = text, 0, order or 0
    b.Parent = sf
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    b.MouseButton1Click:Connect(function()
        local ok, err = pcall(cb)
        if not ok then log(1, "UI:", err) end
    end)
    return b
end

local function toggle(sf, labelText, key, cb, order)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.TextColor3 = Color3.fromRGB(235, 235, 235)
    b.Font, b.TextSize = Enum.Font.Gotham, 13
    b.BorderSizePixel, b.LayoutOrder = 0, order or 0
    b.Parent = sf
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local function refresh()
        local on = CFG[key]
        b.Text = (on and "[ON]  " or "[OFF]  ") .. labelText
        b.BackgroundColor3 = on and Color3.fromRGB(30, 92, 54) or Color3.fromRGB(46, 26, 34)
    end
    b.MouseButton1Click:Connect(function()
        CFG[key] = not CFG[key]
        refresh()
        saveConfig()
        if cb then pcall(cb) end
    end)
    refresh()
    return b
end

local function slider(sf, labelText, key, mn, mx, dec, order)
    dec = dec or 0
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundTransparency = 1
    row.LayoutOrder = order or 0
    row.Parent = sf
    local lab = Instance.new("TextLabel")
    lab.Size = UDim2.new(0.62, 0, 0, 16)
    lab.BackgroundTransparency = 1
    lab.Text = labelText
    lab.TextColor3 = THEME.Sub
    lab.Font, lab.TextSize = Enum.Font.Gotham, 12
    lab.TextXAlignment = Enum.TextXAlignment.Left
    lab.Parent = row
    local val = Instance.new("TextLabel")
    val.Size = UDim2.new(0.38, 0, 0, 16)
    val.Position = UDim2.new(0.62, 0, 0, 0)
    val.BackgroundTransparency = 1
    val.TextColor3 = Color3.fromRGB(255, 210, 220)
    val.Font, val.TextSize = Enum.Font.GothamBold, 12
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.Parent = row
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 6)
    track.Position = UDim2.new(0, 0, 0, 22)
    track.BackgroundColor3 = Color3.fromRGB(58, 32, 42)
    track.Parent = row
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = THEME.Accent
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    local function apply(x, commit)
        local pct = clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local v = mn + (mx - mn) * pct
        if dec == 0 then
            v = math.floor(v + 0.5)
        else
            v = math.floor(v * 100 + 0.5) / 100
        end
        CFG[key] = v
        fill.Size = UDim2.new(pct, 0, 1, 0)
        val.Text = tostring(dec == 0 and math.floor(v + 0.5) or v)
        if commit then saveConfig() end
    end
    local cur = CFG[key]
    if type(cur) == "number" then
        local pct = clamp((cur - mn) / math.max(mx - mn, 0.001), 0, 1)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        val.Text = tostring(dec == 0 and math.floor(cur + 0.5) or cur)
    end
    local dragging = false
    track.InputBegan:Connect(function(io)
        if io.UserInputType == Enum.UserInputType.MouseButton1
            or io.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            apply(io.Position.X, false)
        end
    end)
    UIS.InputChanged:Connect(function(io)
        if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement
            or io.UserInputType == Enum.UserInputType.Touch) then
            apply(io.Position.X, false)
        end
    end)
    UIS.InputEnded:Connect(function(io)
        if dragging and (io.UserInputType == Enum.UserInputType.MouseButton1
            or io.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            saveConfig()
        end
    end)
    return row
end

local function dropdown(sf, labelText, key, options, order)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.TextColor3 = Color3.fromRGB(235, 235, 235)
    b.Font, b.TextSize = Enum.Font.Gotham, 13
    b.BorderSizePixel, b.LayoutOrder = 0, order or 0
    b.Parent = sf
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    b.BackgroundColor3 = Color3.fromRGB(46, 26, 34)
    local idx = 1
    for i, o in ipairs(options) do
        if o == CFG[key] then idx = i end
    end
    local function refresh()
        b.Text = labelText .. ":  " .. tostring(CFG[key])
    end
    b.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        CFG[key] = options[idx]
        refresh()
        saveConfig()
    end)
    refresh()
    return b
end

local function textbox(sf, labelText, key, ph, order)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44)
    row.BackgroundTransparency = 1
    row.LayoutOrder = order or 0
    row.Parent = sf
    local lab = Instance.new("TextLabel")
    lab.Size = UDim2.new(1, 0, 0, 16)
    lab.BackgroundTransparency = 1
    lab.Text = labelText
    lab.TextColor3 = THEME.Sub
    lab.Font, lab.TextSize = Enum.Font.Gotham, 12
    lab.TextXAlignment = Enum.TextXAlignment.Left
    lab.Parent = row
    local t = Instance.new("TextBox")
    t.Size = UDim2.new(1, 0, 0, 24)
    t.Position = UDim2.new(0, 0, 0, 18)
    t.BackgroundColor3 = Color3.fromRGB(20, 10, 15)
    t.TextColor3 = Color3.fromRGB(235, 235, 235)
    t.PlaceholderText = ph or ""
    t.Font, t.TextSize = Enum.Font.Gotham, 12
    t.ClearTextOnFocus, t.BorderSizePixel = false, 0
    t.Parent = row
    Instance.new("UICorner", t).CornerRadius = UDim.new(0, 8)
    t.Text = tostring(CFG[key] or "")
    t.FocusLost:Connect(function()
        CFG[key] = t.Text
        saveConfig()
    end)
    return t
end

local function label(sf, text, order, h)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, h or 18)
    l.BackgroundTransparency = 1
    l.TextColor3 = Color3.fromRGB(170, 170, 170)
    l.Font, l.TextSize = Enum.Font.Gotham, 12
    l.TextWrapped = true
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.LayoutOrder, l.Text = order or 0, text
    l.Parent = sf
    return l
end

UI.toggle = function()
    UI.visible = not UI.visible
    if UI.main then
        UI.main.Visible = UI.visible
    elseif UI.gui then
        pcall(function() UI.build() end)
        UI.visible = true
    end
end

UI.build = function()
    if UI.gui then UI.gui:Destroy() end
    local sg = Instance.new("ScreenGui")
    sg.Name = "UdumK307"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.DisplayOrder = 999999
    pcall(function() sg.IgnoreGuiInset = true end)
    local okCore = pcall(function() sg.Parent = game:GetService("CoreGui") end)
    if not okCore then
        sg.Parent = LP:WaitForChild("PlayerGui")
    end

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 560, 0, 400)
    main.Position = UDim2.new(0.5, -280, 0.5, -200)
    main.BackgroundColor3 = THEME.BG
    main.BorderSizePixel = 0
    main.Active = true
    main.Parent = sg
    Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(150, 30, 52)
    stroke.Thickness = 1.5
    stroke.Parent = main
    main.Visible = true
    UI.main = main
    UI.gui = sg

    -- top bar
    local top = Instance.new("Frame")
    top.Size = UDim2.new(1, 0, 0, 34)
    top.BackgroundColor3 = Color3.fromRGB(18, 8, 12)
    top.Parent = main
    Instance.new("UICorner", top).CornerRadius = UDim.new(0, 10)
    local brand = Instance.new("TextLabel")
    brand.Size = UDim2.new(0.55, 0, 1, 0)
    brand.Position = UDim2.new(0, 12, 0, 0)
    brand.BackgroundTransparency = 1
    brand.Text = "UDUM - K307"
    brand.TextColor3 = THEME.Accent
    brand.Font = Enum.Font.GothamBold
    brand.TextSize = 17
    brand.TextXAlignment = Enum.TextXAlignment.Left
    brand.Parent = top
    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(0.45, 0, 1, 0)
    sub.Position = UDim2.new(0.55, 0, 0, 0)
    sub.BackgroundTransparency = 1
    sub.Text = "AOTR Kaitun Suite"
    sub.TextColor3 = THEME.Sub
    sub.Font, sub.TextSize = Enum.Font.Gotham, 11
    sub.TextXAlignment = Enum.TextXAlignment.Right
    sub.Parent = top

    local function topBtn(txt, cb, xoff)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 34, 0, 22)
        b.Position = UDim2.new(1, xoff, 0, 6)
        b.BackgroundColor3 = Color3.fromRGB(58, 20, 30)
        b.Text = txt
        b.TextColor3 = Color3.fromRGB(255, 210, 220)
        b.Font, b.TextSize = Enum.Font.GothamBold, 12
        b.BorderSizePixel = 0
        b.Parent = top
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(function()
            pcall(cb)
        end)
        return b
    end
    topBtn("X", function() UI.gui:Destroy() end, -40)
    topBtn("_", function() UI.toggle() end, -78)
    topBtn("S", function() saveConfig() notify("Udum K307", "Da luu config", 3) end, -116)
    topBtn("K", function()
        CFG.FarmEnabled = false
        State.PanicStop = true
        notify("PANIC", "Farm dung khan cap", 4)
    end, -154)
    topBtn("E", function() Resil.hop() end, -192)

    -- drag
    do
        local dragging, ds, dp = false, nil, nil
        top.InputBegan:Connect(function(io)
            if io.UserInputType == Enum.UserInputType.MouseButton1
                or io.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                ds = io.Position
                dp = main.Position
            end
        end)
        UIS.InputChanged:Connect(function(io)
            if dragging and (io.UserInputType == Enum.UserInputType.MouseMovement
                or io.UserInputType == Enum.UserInputType.Touch) then
                local d = io.Position - ds
                main.Position = UDim2.new(dp.X.Scale, dp.X.Offset + d.X, dp.Y.Scale, dp.Y.Offset + d.Y)
            end
        end)
        UIS.InputEnded:Connect(function()
            dragging = false
        end)
    end

    -- tabs
    local tabNames = { "Farm", "Kaitun", "Player", "ESP", "Spy", "Power", "Anti", "Web", "Dz" }
    local tabButtons, tabPages = {}, {}
    local tabRow = Instance.new("Frame")
    tabRow.Size = UDim2.new(1, 0, 0, 30)
    tabRow.Position = UDim2.new(0, 0, 0, 36)
    tabRow.BackgroundTransparency = 1
    tabRow.Parent = main
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(1 / 4, -6, 0, 26)
    grid.CellPadding = UDim2.new(0, 4, 0, 3)
    grid.FillDirectionMaxCells = 4
    grid.Parent = tabRow

    for i, name in ipairs(tabNames) do
        local b = Instance.new("TextButton")
        b.BackgroundColor3 = Color3.fromRGB(30, 20, 26)
        b.TextColor3 = Color3.fromRGB(200, 200, 200)
        b.Font, b.TextSize, b.Text = Enum.Font.Gotham, 13, name
        b.BorderSizePixel = 0
        b.Parent = tabRow
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        tabButtons[name] = b

        local holder = Instance.new("Frame")
        holder.Size = UDim2.new(1, 0, 1, -102)
        holder.Position = UDim2.new(0, 0, 0, 100)
        holder.BackgroundTransparency = 1
        holder.Visible = false
        holder.Parent = main

        local sf = page(holder)
        tabPages[name] = { holder = holder, sf = sf }

        b.MouseButton1Click:Connect(function()
            for n, t in pairs(tabPages) do
                t.holder.Visible = (n == name)
            end
            for n, tb in pairs(tabButtons) do
                tb.BackgroundColor3 = (n == name) and Color3.fromRGB(110, 35, 50) or Color3.fromRGB(30, 20, 26)
                tb.TextColor3 = (n == name) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(200, 200, 200)
            end
        end)
    end

    -- status footer
    local footer = Instance.new("TextLabel")
    footer.Size = UDim2.new(1, 0, 0, 20)
    footer.Position = UDim2.new(0, 0, 1, -20)
    footer.BackgroundColor3 = Color3.fromRGB(18, 8, 12)
    footer.TextColor3 = Color3.fromRGB(190, 170, 178)
    footer.Font, footer.TextSize = Enum.Font.Gotham, 11
    footer.Parent = main
    UI.statusLabel = footer

    -- ============ FARM PAGE ============
    do
        local tp = tabPages["Farm"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Cai dat chung", 1)
        toggle(s1, "Bat farm (Auto Attack)", "FarmEnabled", nil, 1)
        dropdown(s1, "Che do", "FarmMode", { "Nearest", "LowestHP", "Nape", "AbnormalFirst" }, 2)
        slider(s1, "Tam danh (studs)", "FarmRange", 20, 300, 0, 3)
        slider(s1, "Khoang cach dung", "FarmGap", 2, 30, 0, 4)
        toggle(s1, "Tu lai gan", "AutoApproach", nil, 5)
        toggle(s1, "Lai gan tu tung buoc", "SmoothApproach", nil, 6)
        slider(s1, "Buoc di (studs)", "SmoothStep", 4, 40, 0, 7)
        toggle(s1, "Chi danh gay (nape)", "NapeOnly", nil, 8)
        toggle(s1, "Fly dem gay (tele nape)", "TeleNape", nil, 9)
        slider(s1, "Dung sau gay (studs)", "NapeStandGap", 2, 12, 0, 10)

        local s2 = section(R, "Hoa luc", 1)
        toggle(s2, "Burst fire (danh day)", "BurstFire", nil, 1)
        slider(s2, "Delay danh nho nhat", "AttackDelayMin", 0.05, 1, 2, 2)
        slider(s2, "Delay danh lon nhat", "AttackDelayMax", 0.1, 2, 2, 3)
        slider(s2, "Gioi han kill/phut (0=off)", "KillRateCap", 0, 60, 0, 4)
        toggle(s2, "Nghieng vi tri gay (jitter)", "ArgJitter", nil, 5)
        toggle(s2, "AoE - danh nhieu titan", "AoE", nil, 6)
        slider(s2, "AoE so titan moi luot", "AoECap", 1, 12, 0, 7)

        local s3 = section(L, "Sinh ton", 2)
        toggle(s3, "Tu lui khi sap chet", "AutoRetreat", nil, 1)
        slider(s3, "% HP lui lai", "RetreatHP", 0.05, 0.8, 2, 2)

        local s4 = section(R, "Tinh trang", 2)
        toggle(s4, "Force Swing M1 (fallback khi chua hoc remote)", "ForceSwing", nil, 1)
        label(s4, "Chua co remote: script tu giat nut M1 (danh that) -> Spy tu hoc remote. Da hoc: farm dung remote that.", 2, 44)
    end

    -- ============ KAITUN PAGE ============
    do
        local tp = tabPages["Kaitun"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "One-Click", 1)
        toggle(s1, "Bat Kaitun", "KaitunEnabled", nil, 1)
        toggle(s1, "Auto Roll family", "KAutoRoll", nil, 2)
        toggle(s1, "Auto Exchange spins", "KAutoExchange", nil, 3)
        slider(s1, "Spin moi lan exchange", "KExchangeCount", 1, 100, 0, 4)
        toggle(s1, "Auto Claim reward", "KAutoClaim", nil, 5)
        toggle(s1, "Auto Quest", "KAutoQuest", nil, 6)
        toggle(s1, "Auto Spin gacha", "KAutoSpin", nil, 7)
        slider(s1, "Delay moi lenh (s)", "KRefreshSec", 2, 60, 0, 8)

        local s2 = section(R, "Code + Nang cao", 1)
        toggle(s2, "Auto Redeem code", "KAutoRedeem", nil, 1)
        btn(s2, "Redeem tat ca code ngay", function() task.spawn(Kaitun.redeem) end, 2)
        toggle(s2, "Replay packet da hoc", "KReplayPackets", nil, 3)
        textbox(s2, "Custom remote (ten)", "KCustomRemote", "vd: AttackRemote", 4)
        textbox(s2, "Custom args (cach dau phay)", "KCustomArgs", "vd: 1,abc,true", 5)
        btn(s2, "Quet lai Remote (refresh)", function()
            RemoteCache.build(true)
            notify("Udum K307", "Tim thay " .. #RemoteCache.all .. " remote", 4)
        end, 6)
    end

    -- ============ PLAYER PAGE ============
    do
        local tp = tabPages["Player"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Nhan vat", 1)
        toggle(s1, "Tang toc do", "SpeedHack", nil, 1)
        slider(s1, "Toc do di", "WalkSpeed", 16, 120, 0, 2)
        toggle(s1, "Nhay cao", "JumpHack", nil, 3)
        slider(s1, "Luc nhay", "JumpPower", 20, 200, 0, 4)
        toggle(s1, "Xuyen tuong (noclip)", "Noclip", nil, 5)
        toggle(s1, "The luc vo han", "InfStamina", nil, 6)

        local s2 = section(R, "Tien ich", 1)
        toggle(s2, "Anti-AFK (tu ddi chuot ao)", "AntiAFK", nil, 1)
        toggle(s2, "Bat thong bao", "NotifyOn", nil, 2)
        toggle(s2, "Hien HUD man hinh", "HUD", nil, 3)
        toggle(s2, "Tu an UI sau khi tai", "AutoHideUI", nil, 4)
        toggle(s2, "Tu luu config", "AutoSave", nil, 5)
    end

    -- ============ ESP PAGE ============
    do
        local tp = tabPages["ESP"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "ESP Titan", 1)
        toggle(s1, "Bat ESP", "ESPEnabled", nil, 1)
        toggle(s1, "Hien HP", "ESPHealth", nil, 2)
        toggle(s1, "Hien khoang cach", "ESPDistance", nil, 3)
        toggle(s1, "Hien diem gay", "ESPNape", nil, 4)
        local s2 = section(R, "Mau sac", 1)
        dropdown(s2, "Mau", "ESPColor", { "Red", "Green", "Cyan", "Yellow" }, 1)
        label(s2, "ESP can executor ho tro Drawing lib (Synapse, Wave...).", 2, 32)
    end

    -- ============ SPY PAGE ============
    do
        local tp = tabPages["Spy"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Spy + Auto-Learn", 1)
        toggle(s1, "Bat Spy", "SpyEnabled", nil, 1)
        btn(s1, "Dump Spy (console + clipboard + file)", function() Spy.dump() end, 2)
        label(s1, "Bat Spy roi danh tay 1 phat vao titan. Script se tu hoc remote tan cong + args.", 3, 44)
        local s2 = section(R, "Trang thai", 1)
        local learnedLbl = label(s2, "Remote da hoc: (chua co)", 1, 34)
        label(s2, "Dump file: udum_spy_dump.txt (workspace executor)", 2, 32)
        task.spawn(function()
            while UI.gui and UI.gui.Parent do
                if State.Learned then
                    learnedLbl.Text = "Remote da hoc: " .. State.Learned.name
                        .. " (" .. State.Learned.argc .. " args)"
                end
                task.wait(3)
            end
        end)
    end

    -- ============ POWER PAGE ============
    do
        local tp = tabPages["Power"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Hieu nang", 1)
        toggle(s1, "Che do Low CPU", "LowCPU", function() Perf.apply() end, 1)
        slider(s1, "FPS cap (0=off)", "LockFPS", 0, 240, 0, 2)
        slider(s1, "Muc log (0-3)", "LogLevel", 0, 3, 0, 3)
        local s2 = section(R, "Chien luoc tan cong", 1)
        toggle(s2, "Strategy Shift (tu doi args)", "Strategy", nil, 1)
        slider(s2, "So lan fail truoc khi doi", "StrategyFailMax", 2, 10, 0, 2)
        label(s2, "Goi y: bat Strategy + ArgJitter + SmoothApproach de giam risk.", 3, 32)
    end

    -- ============ ANTI PAGE ============
    do
        local tp = tabPages["Anti"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Fingerprint", 1)
        toggle(s1, "Jitter vong lap", "Jitter", nil, 1)
        toggle(s1, "Chan AnalyticsService", "SuppressAnalytics", nil, 2)
        toggle(s1, "Threat Audit", "ThreatEnabled", nil, 3)
        slider(s1, "Risk toi da truoc pause", "ThreatMax", 2, 12, 0, 4)
        slider(s1, "Audit moi (giay)", "ThreatAuditSec", 10, 120, 0, 5)
        local s2 = section(R, "Phan ung + Session", 1)
        slider(s2, "Reaction min (ms)", "ReactionMin", 50, 600, 0, 1)
        slider(s2, "Reaction max (ms)", "ReactionMax", 200, 1500, 0, 2)
        slider(s2, "Gioi han session (phut)", "SessionLimitMin", 5, 180, 0, 3)
        slider(s2, "Cooldown nho (phut)", "CooldownMin", 1, 15, 0, 4)
        slider(s2, "Cooldown lon (phut)", "CooldownMax", 2, 30, 0, 5)
        toggle(s2, "Tu rejoin khi mat ket noi", "AutoRejoin", nil, 6)
        toggle(s2, "Server hop khi khong co titan", "AutoHop", nil, 7)
        slider(s2, "Hop sau khi idle (giay)", "HopIdleSec", 5, 120, 0, 8)
    end

    -- ============ WEB PAGE ============
    do
        local tp = tabPages["Web"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Discord Webhook", 1)
        textbox(s1, "Webhook URL", "WebhookURL", "https://discord.com/api/webhooks/...", 1)
        btn(s1, "Test Webhook", function()
            Webhook.send("Test", "Udum - K307 tu **" .. LP.Name .. "**", 0x3498DB)
            notify("Udum K307", "Da day test webhook", 3)
        end, 2)
        local s2 = section(R, "Log", 1)
        toggle(s2, "Log khi Kill", "WebhookOnKill", nil, 1)
        toggle(s2, "Log Threat", "WebhookOnThreat", nil, 2)
        slider(s2, "Rate limit (giay)", "WebhookRateMin", 0, 10, 0, 3)
        slider(s2, "Heartbeat (phut, 0=off)", "WebhookHeartbeat", 0, 60, 0, 4)
    end

    -- ============ DZ PAGE ============
    do
        local tp = tabPages["Dz"]
        local L, R = cols(tp.sf)
        local s1 = section(L, "Mission auto", 1)
        toggle(s1, "Auto tao + start mission", "DzMissions", nil, 1)
        textbox(s1, "Map (Name)", "DzMName", "vd: Trost", 2)
        dropdown(s1, "Loai (Type)", "DzMType", { "Raids", "Waves" }, 3)
        dropdown(s1, "Do kho", "DzMDiff", { "Easy", "Normal", "Hard", "Severe", "Aberrant", "Hardest", "Freedom" }, 4)
        textbox(s1, "Objective", "DzMObj", "vd: Colossal Titan", 5)
        toggle(s1, "Auto chon slot", "DzAutoSelect", nil, 6)
        slider(s1, "Slot", "DzSlot", 1, 6, 0, 7)
        toggle(s1, "Auto ve lobby", "DzAutoLobby", nil, 8)

        local s2 = section(R, "Trong mission + Lobby", 1)
        toggle(s2, "Waves Update ping", "DzAutoWaves", nil, 1)
        toggle(s2, "Auto Blessing", "DzAutoBlessing", nil, 2)
        toggle(s2, "Auto Spear Towers quest", "DzAutoTowers", nil, 3)
        toggle(s2, "Auto trang bi skill (lobby)", "DzAutoSkills", nil, 4)
        dropdown(s2, "Skill trang bi", "DzSkillName", { "Red Flare", "Black Flare", "Order Rage", "SkillEquipPick", "SkillFamily", "Family", "Ackerman", "Yeager", "Helos" }, 5)
        toggle(s2, "Auto Prestige (lobby)", "DzAutoPrestige", nil, 6)
        dropdown(s2, "Prestige boost", "DzPresBoost", { "Luck", "EXP", "Gold" }, 7)
        toggle(s2, "Auto heal Injury (lobby)", "DzAutoInjury", nil, 8)
        dropdown(s2, "Injury part", "DzInjuryPart", { "Head" }, 9)
        toggle(s2, "Auto Roll family (lobby)", "DzAutoRoll", nil, 10)
        dropdown(s2, "Roll kind", "DzRollKind", { "table", "Normal", "string" }, 11)
    end

    -- HUD
    do
        local hg = Instance.new("ScreenGui")
        hg.Name = "UdumHUD"
        hg.ResetOnSpawn = false
        hg.DisplayOrder = 999999
        local okc = pcall(function() hg.Parent = game:GetService("CoreGui") end)
        if not okc then hg.Parent = LP:WaitForChild("PlayerGui") end
        local hl = Instance.new("TextLabel")
        hl.Size = UDim2.new(0, 460, 0, 26)
        hl.Position = UDim2.new(0.5, -230, 0, 8)
        hl.BackgroundColor3 = Color3.fromRGB(20, 8, 12)
        hl.BackgroundTransparency = 0.25
        hl.TextColor3 = Color3.fromRGB(255, 130, 160)
        hl.Font = Enum.Font.GothamBold
        hl.TextSize = 13
        hl.Text = "UDUM - K307"
        hl.Parent = hg
        Instance.new("UICorner", hl).CornerRadius = UDim.new(0, 8)
        UI.hudGui = hg
        UI.hudLabel = hl
    end

    tabButtons["Farm"].BackgroundColor3 = Color3.fromRGB(110, 35, 50)
    tabButtons["Farm"].TextColor3 = Color3.fromRGB(255, 255, 255)
    tabPages["Farm"].holder.Visible = true
    saveConfig()
    notify("Udum K307", "Tele nape dang bat: bay len gay titan roi chem. Bat Spy + danh tay 1 phat de hoc remote.", 6)
end

-- ============================== ANTI-AFK ==============================
do
    LP.Idled:Connect(function()
        if not CFG.AntiAFK then return end
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
end

-- ============================== BOOT ==============================
RemoteCache.build()
RemoteCache.watch()
connectSpy()
installHook()
RemoteCache.onNew = hookRemoteFn
Hook.rehook()
Perf.apply()

local lastSaveAt = 0
task.spawn(function()
    while true do
        local ok, err = pcall(Player.tick)
        if not ok then State.LastError = tostring(err) end
        pcall(ESP.tick)
        pcall(Farm.tick)
        pcall(Kaitun.tick)
        pcall(Crate.tick)
        if CFG.FarmEnabled and not State.CrateBusy then pcall(DxZ.autoReload) end
        pcall(Webhook.pump)
        pcall(function()
            if UI.hudLabel then
                if CFG.HUD then
                    local mins = math.floor((os.time() - State.BootAt) / 60)
                    UI.hudLabel.Visible = true
                    local extra = ""
                    if State.Status == "NO TARGET" then
                        local _, nd = Targeting.nearestInfo()
                        extra = nd and (" (gian nhat " .. math.floor(nd) .. "m)") or " (khong thay titan)"
                    elseif State.Status == "NO REMOTE" then
                        extra = " (cache=" .. #RemoteCache.all .. ", learned=" .. (State.Learned and State.Learned.name or "khong") .. ")"
                    elseif State.Status == "M1 MODE" then
                        extra = " (OUT " .. Hook.outCount .. " | cache " .. #RemoteCache.all .. ")"
                    end
                    UI.hudLabel.Text = string.format(
                        "UDUM K307 | %s%s | Kills %d | KPM %.1f | Pk %d | Uptime %d phut",
                        State.Status, extra, State.RealKills, kpm(), Hook.outCount, mins)
                else
                    UI.hudLabel.Visible = false
                end
            end
            if UI.statusLabel then
                UI.statusLabel.Text = os.date("%H:%M:%S") .. " | " .. State.Status
                    .. " | Kills " .. State.RealKills .. " | Remote " .. #RemoteCache.all
            end
        end)
        task.wait(CFG.Jitter and rand(0.04, 0.12) or 0.06)
    end
end)

task.spawn(function()
    while true do
        pcall(AntiBan.audit)
        pcall(AntiBan.tick)
        pcall(Resil.tick)
        pcall(Webhook.heartbeat)
        pcall(function()
            if CFG.AutoSave and os.time() - lastSaveAt > 60 then
                lastSaveAt = os.time()
                saveConfig()
            end
            if os.time() - (RemoteCache._lastBuild or 0) > 60 then
                RemoteCache._lastBuild = os.time()
                pcall(function() RemoteCache.build(true) end)
                pcall(connectSpy)
                if Hook.installed then Hook.rehook() end
            end
        end)
        task.wait(1)
    end
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.K and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
        CFG.FarmEnabled = false
        State.PanicStop = true
        notify("PANIC", "Farm dung khan cap", 4)
        return
    end
    local key = tostring(CFG.MenuKey)
    if tostring(input.KeyCode):find(key, 1, true) then UI.toggle() end
end)

local okBuild, buildErr = pcall(function() UI.build() end)
if not okBuild then
    warn("[UDUM] UI build loi lan 1: " .. tostring(buildErr))
    task.delay(1, function()
        local ok2, err2 = pcall(function() UI.build() end)
        if ok2 then
            warn("[UDUM] UI build OK lan 2")
        else
            warn("[UDUM] UI build that bai lan 2: " .. tostring(err2) .. " | Farm/ESP/Spy van chay binh thuong")
        end
    end)
end

do
    if UI.gui then
    local bub = Instance.new("TextButton")
    bub.Size, bub.Position = UDim2.new(0, 46, 0, 46), UDim2.new(0, 10, 0, 200)
    bub.Text, bub.TextSize = "UK", 15
    bub.BackgroundColor3 = Color3.fromRGB(30, 10, 16)
    bub.TextColor3 = Color3.fromRGB(255, 70, 105)
    bub.Font, bub.Draggable = Enum.Font.GothamBold, true
    bub.Parent = UI.gui
    Instance.new("UICorner", bub).CornerRadius = UDim.new(1, 0)
        bub.MouseButton1Click:Connect(function() UI.toggle() end)
    end
end

if CFG.AutoHideUI then
    task.delay(6, function()
        if UI.main then UI.main.Visible = false end
    end)
end

Webhook.send("Udum K307 Started", string.format("User **%s** | Place %s", tostring(LP and LP.Name or "?"), tostring(game.PlaceId)), 0x9B59B6)
print("[UDUM] K307 loaded | Menu: " .. tostring(CFG.MenuKey))

-- DxZ Suite loop doc lap
task.spawn(function()
    while true do
        pcall(Dz.tick)
        task.wait(1)
    end
end)
