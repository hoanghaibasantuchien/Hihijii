--==================================================================
--  ZAKA FARM  ·  Blox Fruits Auto Farm Menu
--  Chế độ:  TRÁI (Fruit)  |  VÕ (Melee)  |  CẢ HAI (Hybrid)
--  Executor: Delta / Fluxus / Solara / Wave / KRNL / AWP ...
--  Anti-AFK + Auto nhặt đồ + TP / Đi bộ + tự chọn Tool
--==================================================================

if getgenv().ZakaFarm then pcall(function() getgenv().ZakaFarm:Destroy() end) end

local Players = game:GetService("Players")
local LP = Players.LocalPlayer

local okVIM, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
if not okVIM then VIM = nil end

local CFG = {
    On          = false,
    Mode        = "Fruit",   -- Fruit | Melee | Hybrid
    Range       = 220,
    Move        = "TP",      -- TP | Walk
    SkillDelay  = 0.25,
    Skills      = true,
    AutoCollect = true,
    AntiAFK     = true,
    Tool        = nil,       -- nil = tự lấy tool đầu tiên trong Backpack
}

--==================================================================
--  CORE
--==================================================================
local playerChars = {}
local function refreshPlayerChars()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then t[p.Character] = true end
    end
    playerChars = t
end
refreshPlayerChars()

local function getChar()
    local c = LP.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    local r = c:FindFirstChild("HumanoidRootPart")
    if h and r and h.Health > 0 then return c, h, r end
end

local function pressKey(k)
    if VIM then
        pcall(function()
            VIM:SendKeyEvent(true, Enum.KeyCode[k], false, game)
            task.wait(0.03)
            VIM:SendKeyEvent(false, Enum.KeyCode[k], false, game)
        end)
    elseif keypress then
        pcall(keypress, 0.05, k)
    end
end

local function mouseClick()
    if VIM then
        pcall(function()
            local cam = workspace.CurrentCamera
            local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
            local cx, cy = math.floor(vp.X / 2), math.floor(vp.Y / 2)
            VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
            task.wait(0.03)
            VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
        end)
    elseif mouse1click then
        pcall(mouse1click)
    end
end

local function scanMobs(root, depth, out, hrp)
    for _, c in ipairs(root:GetChildren()) do
        if c:IsA("Model") and not playerChars[c] then
            local hum = c:FindFirstChildOfClass("Humanoid")
            local rp  = c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart
            if hum and rp and hum.Health > 0 then
                local d = (rp.Position - hrp.Position).Magnitude
                if d <= CFG.Range then
                    out[#out + 1] = {m = c, r = rp, h = hum, d = d}
                end
            end
        end
        if depth > 0 and (c:IsA("Folder") or c:IsA("Model")) then
            scanMobs(c, depth - 1, out, hrp)
        end
    end
end

local function nearestMob(hrp)
    local out = {}
    scanMobs(workspace, 2, out, hrp)
    table.sort(out, function(a, b) return a.d < b.d end)
    return out[1]
end

local function findTool(name)
    local char, hum = getChar()
    if not char then return end
    local cur = char:FindFirstChildOfClass("Tool")
    if cur and (not name or cur.Name == name) then return cur end
    local bp = LP:FindFirstChild("Backpack")
    if not bp then return end
    if name then
        local t = bp:FindFirstChild(name)
        if t and t:IsA("Tool") then
            hum:EquipTool(t); task.wait(0.08); return t
        end
    else
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                hum:EquipTool(t); task.wait(0.08); return t
            end
        end
    end
end

local function attack()
    local char, hum = getChar()
    if not char then return end
    local m = CFG.Mode

    if m == "Fruit" or m == "Hybrid" then
        local tool = findTool(CFG.Tool)
        if tool then
            if CFG.Skills then
                for _, k in ipairs({"Z", "X", "C", "V"}) do pressKey(k) end
            else
                pcall(function() tool:Activate() end)
            end
        end
    end

    if m == "Melee" or m == "Hybrid" then
        if m == "Melee" and char:FindFirstChildOfClass("Tool") then
            pcall(function() hum:UnequipTools() end)
        end
        if CFG.Skills then
            for _, k in ipairs({"Z", "X", "C"}) do pressKey(k) end
        end
        mouseClick()
    end
end

--==================================================================
--  VÒNG LẶP FARM
--==================================================================
local statusTarget = "—"
local lastAtk = 0

task.spawn(function()
    while true do
        task.wait(0.1)
        if CFG.On then
            local char, hum, hrp = getChar()
            if char and hrp then
                local t = nearestMob(hrp)
                if t then
                    statusTarget = string.format("%s  [%d]", t.m.Name, math.floor(t.d))
                    local p = t.r.Position
                    local d = (p - hrp.Position).Magnitude
                    if d > 12 then
                        if CFG.Move == "TP" then
                            hrp.CFrame = CFrame.new(p + Vector3.new(0, 3, 0))
                        else
                            hum:MoveTo(p)
                        end
                    else
                        hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(p.X, hrp.Position.Y, p.Z))
                    end
                    if os.clock() - lastAtk >= CFG.SkillDelay then
                        lastAtk = os.clock()
                        attack()
                    end
                else
                    statusTarget = "không có quái trong tầm"
                end
            end
        end
    end
end)

--==================================================================
--  AUTO NHẶT ĐỒ
--==================================================================
task.spawn(function()
    while true do
        task.wait(0.6)
        if CFG.On and CFG.AutoCollect then
            local char, hum, hrp = getChar()
            if hrp then
                for _, c in ipairs(workspace:GetChildren()) do
                    local n = c.Name:lower()
                    local pos
                    if c:IsA("BasePart") and (n:find("fruit") or n:find("chest")) then
                        pos = c.Position
                    elseif c:IsA("Model") and (n:find("fruit") or n:find("chest")) then
                        local pp = c:FindFirstChild("Handle") or c.PrimaryPart
                        if pp then pos = pp.Position end
                    end
                    if pos and (pos - hrp.Position).Magnitude < 350 then
                        hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
                        task.wait(0.18)
                        break
                    end
                end
            end
        end
    end
end)

--==================================================================
--  ANTI-AFK + refresh danh sách người chơi
--==================================================================
pcall(function()
    local vu = game:GetService("VirtualUser")
    LP.Idled:Connect(function()
        if CFG.AntiAFK then
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end
    end)
end)

task.spawn(function()
    while true do
        task.wait(1)
        refreshPlayerChars()
    end
end)

--==================================================================
--  GUI
--==================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ZakaFarm"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = LP:WaitForChild("PlayerGui")
getgenv().ZakaFarm = gui

local function mk(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end

local win = mk("Frame", {
    Size = UDim2.fromOffset(288, 436),
    Position = UDim2.new(0.5, -144, 0.5, -218),
    BackgroundColor3 = Color3.fromRGB(17, 17, 21),
    BorderSizePixel = 0,
    Active = true,
    Draggable = true,
}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 12)}, win)
mk("UIStroke", {Color = Color3.fromRGB(48, 48, 60), Thickness = 1}, win)

mk("TextLabel", {
    Size = UDim2.new(1, -60, 0, 40),
    Position = UDim2.fromOffset(14, 0),
    BackgroundTransparency = 1,
    Text = "ZAKA FARM  ·  BLOX FRUITS",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = Color3.fromRGB(240, 240, 245),
    TextXAlignment = Enum.TextXAlignment.Left,
}, win)

local closeBtn = mk("TextButton", {
    Size = UDim2.fromOffset(26, 26),
    Position = UDim2.new(1, -36, 0, 8),
    BackgroundColor3 = Color3.fromRGB(40, 40, 48),
    Text = "×",
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextColor3 = Color3.fromRGB(230, 230, 235),
    BorderSizePixel = 0,
}, win)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, closeBtn)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

local function mkBtn(txt, x, y, w, h)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(w, h),
        Position = UDim2.fromOffset(x, y),
        BackgroundColor3 = Color3.fromRGB(34, 34, 42),
        Text = txt,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = Color3.fromRGB(235, 235, 240),
        BorderSizePixel = 0,
        AutoButtonColor = true,
    }, win)
    mk("UICorner", {CornerRadius = UDim.new(0, 7)}, b)
    return b
end

-- ---------------- chọn chế độ ----------------
local modeBtns = {}
local function setMode(m)
    CFG.Mode = m
    for k, b in pairs(modeBtns) do
        b.BackgroundColor3 = (k == m) and Color3.fromRGB(88, 101, 242) or Color3.fromRGB(34, 34, 42)
    end
end

modeBtns.Fruit  = mkBtn("TRÁI",   14, 48, 82, 32)
modeBtns.Melee  = mkBtn("VÕ",    103, 48, 82, 32)
modeBtns.Hybrid = mkBtn("CẢ HAI", 192, 48, 82, 32)
for k, b in pairs(modeBtns) do
    b.MouseButton1Click:Connect(function() setMode(k) end)
end
setMode("Fruit")

-- ---------------- kiểu di chuyển ----------------
local moveBtn = mkBtn("DI CHUYỂN: TP", 14, 88, 172, 30)
moveBtn.MouseButton1Click:Connect(function()
    CFG.Move = (CFG.Move == "TP") and "Walk" or "TP"
    moveBtn.Text = (CFG.Move == "TP") and "DI CHUYỂN: TP" or "DI CHUYỂN: ĐI BỘ"
end)

-- ---------------- chọn tool ----------------
local toolBtn = mkBtn("TOOL: AUTO", 14, 124, 172, 30)
local toolList, toolIdx = {}, 0
toolBtn.MouseButton1Click:Connect(function()
    toolList = {}
    local bp = LP:FindFirstChild("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then toolList[#toolList + 1] = t.Name end
        end
    end
    if #toolList == 0 then
        CFG.Tool = nil; toolBtn.Text = "TOOL: TRỐNG"; return
    end
    toolIdx = toolIdx + 1
    if toolIdx > #toolList then
        toolIdx = 0; CFG.Tool = nil; toolBtn.Text = "TOOL: AUTO"
    else
        CFG.Tool = toolList[toolIdx]; toolBtn.Text = "TOOL: " .. toolList[toolIdx]
    end
end)

-- ---------------- tầm quét ----------------
local rangeLbl = mk("TextLabel", {
    Size = UDim2.fromOffset(150, 32),
    Position = UDim2.fromOffset(14, 160),
    BackgroundTransparency = 1,
    Text = "TẦM: 220",
    Font = Enum.Font.GothamMedium,
    TextSize = 13,
    TextColor3 = Color3.fromRGB(205, 205, 215),
    TextXAlignment = Enum.TextXAlignment.Left,
}, win)

local function setRange(v)
    CFG.Range = math.clamp(v, 50, 900)
    rangeLbl.Text = "TẦM: " .. CFG.Range
end

local rMinus = mkBtn("−", 200, 160, 34, 30)
local rPlus  = mkBtn("+", 240, 160, 34, 30)
rMinus.MouseButton1Click:Connect(function() setRange(CFG.Range - 50) end)
rPlus.MouseButton1Click:Connect(function() setRange(CFG.Range + 50) end)
setRange(CFG.Range)

-- ---------------- toggle ----------------
local function mkToggle(label, y, key)
    local b = mkBtn(label, 14, y, 260, 30)
    local function paint()
        b.BackgroundColor3 = CFG[key] and Color3.fromRGB(38, 110, 78) or Color3.fromRGB(34, 34, 42)
        b.Text = label .. ": " .. (CFG[key] and "BẬT" or "TẮT")
    end
    paint()
    b.MouseButton1Click:Connect(function()
        CFG[key] = not CFG[key]
        paint()
    end)
    return b
end

mkToggle("AUTO NHẶT ĐỒ", 196, "AutoCollect")
mkToggle("DÙNG SKILL", 230, "Skills")
mkToggle("ANTI-AFK", 264, "AntiAFK")

-- ---------------- start ----------------
local startBtn = mkBtn("▶  BẮT ĐẦU FARM", 14, 304, 260, 42)
startBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 90)
startBtn.MouseButton1Click:Connect(function()
    CFG.On = not CFG.On
    startBtn.Text = CFG.On and "■  DỪNG FARM" or "▶  BẮT ĐẦU FARM"
    startBtn.BackgroundColor3 = CFG.On and Color3.fromRGB(200, 60, 60) or Color3.fromRGB(46, 160, 90)
end)

-- ---------------- status ----------------
local statusLbl = mk("TextLabel", {
    Size = UDim2.new(1, -28, 0, 22),
    Position = UDim2.fromOffset(14, 356),
    BackgroundTransparency = 1,
    Text = "Mục tiêu: —",
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(150, 150, 165),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, win)

mk("TextLabel", {
    Size = UDim2.new(1, -28, 0, 22),
    Position = UDim2.fromOffset(14, 380),
    BackgroundTransparency = 1,
    Text = "Kéo thanh tiêu đề để di chuyển · × để đóng",
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = Color3.fromRGB(105, 105, 120),
    TextXAlignment = Enum.TextXAlignment.Left,
}, win)

task.spawn(function()
    while true do
        task.wait(0.2)
        if statusLbl and statusLbl.Parent then
            statusLbl.Text = (CFG.On and "Mục tiêu: " or "Đang tắt · ") .. statusTarget
        end
    end
end)

--==================================================================
print("[ZAKA FARM] Loaded ✔  — chọn chế độ TRÁI / VÕ / CẢ HAI rồi bấm BẮT ĐẦU")
