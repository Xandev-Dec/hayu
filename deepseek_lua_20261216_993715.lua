--[[
    MM2 Mobile Auto Aim + Role ESP (Interactive GUI, FIXED) — by PANN for LO ⚡
    Tap tombol bulat "P" buat buka/tutup panel.
--]]

local CONFIG = {
    AutoAim       = true,
    AutoFire      = false,
    ESPEnabled    = true,
    ShowMurderer  = true,
    ShowSheriff   = true,
    Smoothness    = 0.28,
    AimPart       = "Head",
    AimRange      = 500,
}

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera
local UIS         = game:GetService("UserInputService")

local PlayerGui = LocalPlayer:FindFirstChild("PlayerGui")
local CoreGui   = game:GetService("CoreGui")
local guiParent = PlayerGui or CoreGui

local state = {
    murderer = nil,
    sheriff  = nil,
    roleCache = {},
    esp = {},
    panelOpen = false,
}

-- ================= ROLE DETECT =================
local function detectRole(plr)
    local char = plr.Character
    if not char then return nil end
    local name = string.lower(char.Name)
    if string.find(name, "murderer", 1, true) or string.find(name, "killer", 1, true) then return "Murderer" end
    if string.find(name, "sheriff", 1, true) then return "Sheriff" end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            local tn = string.lower(tool.Name)
            if string.find(tn, "knife", 1, true) or string.find(tn, "sword", 1, true) then return "Murderer" end
            if string.find(tn, "gun", 1, true) or string.find(tn, "revolver", 1, true) then return "Sheriff" end
        end
    end
    local attr = char:GetAttribute("Role") or plr:GetAttribute("Role")
        or char:GetAttribute("Team") or plr:GetAttribute("Team")
    if attr then
        local s = string.lower(tostring(attr))
        if string.find(s, "murder", 1, true) then return "Murderer" end
        if string.find(s, "sheriff", 1, true) then return "Sheriff" end
    end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("BasePart") then
            local dn = string.lower(d.Name)
            if string.find(dn, "knife", 1, true) then return "Murderer" end
            if string.find(dn, "gun", 1, true) then return "Sheriff" end
        end
    end
    return nil
end

-- ================= ESP =================
local function clearESP(plr)
    local b = state.esp[plr]
    if b and b.Parent then b:Destroy() end
    state.esp[plr] = nil
    if plr.Character then
        local hl = plr.Character:FindFirstChild("PannHighlight")
        if hl then hl:Destroy() end
    end
end

local function makeESP(plr, role)
    if not CONFIG.ESPEnabled then return end
    local char = plr.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if not head then return end
    clearESP(plr)

    local bb = Instance.new("BillboardGui")
    bb.Name = "PannESP"
    bb.Adornee = head
    bb.Size = UDim2.new(0, 160, 0, 44)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = string.upper(role) .. "\n" .. plr.Name
    label.TextColor3 = role == "Murderer" and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(60, 160, 255)
    label.TextStrokeTransparency = 0
    label.TextStrokeColor3 = Color3.new(0, 0, 0)
    label.TextScaled = true
    label.Font = Enum.Font.GothamBold
    label.Parent = bb
    state.esp[plr] = bb

    local ok = pcall(function()
        local hl = Instance.new("Highlight")
        hl.Name = "PannHighlight"
        hl.Adornee = char
        hl.FillColor = role == "Murderer" and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 150, 255)
        hl.FillTransparency = 0.65
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
        hl.OutlineTransparency = 0
        hl.Parent = char
    end)
    if not ok then
        local sb = Instance.new("SelectionBox")
        sb.Name = "PannHighlight"
        sb.Adornee = char
        sb.Color3 = role == "Murderer" and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(0, 150, 255)
        sb.LineThickness = 0.05
        sb.Parent = char
    end
end

local function rescanRoles()
    state.murderer = nil; state.sheriff = nil
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local role = detectRole(plr)
            state.roleCache[plr] = role
            if role == "Murderer" then
                state.murderer = plr
                if CONFIG.ShowMurderer and CONFIG.ESPEnabled then makeESP(plr, role) else clearESP(plr) end
            elseif role == "Sheriff" then
                state.sheriff = plr
                if CONFIG.ShowSheriff and CONFIG.ESPEnabled then makeESP(plr, role) else clearESP(plr) end
            else
                clearESP(plr)
            end
        end
    end
end

-- ================= AIM =================
local function getTarget()
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHRP then return nil end
    local best, bestDist = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local role = state.roleCache[plr] or detectRole(plr)
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            local hrp = plr.Character:FindFirstChild("HumanoidRootPart")
            if role and hum and hrp and hum.Health > 0 then
                local d = (hrp.Position - myHRP.Position).Magnitude
                if d < CONFIG.AimRange and d < bestDist then best, bestDist = plr, d end
            end
        end
    end
    return best
end

local function aimAt(plr)
    local char = plr.Character
    if not char then return end
    local part = char:FindFirstChild(CONFIG.AimPart) or char:FindFirstChild("HumanoidRootPart")
    if not part then return end
    local camPos = Camera.CFrame.Position
    local dir = part.Position - camPos
    if dir.Magnitude < 1 then return end
    local goal = CFrame.lookAt(camPos, part.Position)
    Camera.CFrame = Camera.CFrame:Lerp(goal, CONFIG.Smoothness)
end

local function autoFire()
    if not CONFIG.AutoFire then return end
    local char = LocalPlayer.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then pcall(function() tool:Activate() end) end
end

RunService.RenderStepped:Connect(function()
    if CONFIG.AutoAim then
        local t = getTarget()
        if t then aimAt(t); autoFire() end
    end
end)

task.spawn(function()
    while true do
        pcall(rescanRoles)
        task.wait(1)
    end
end)

Players.PlayerRemoving:Connect(function(plr)
    clearESP(plr); state.roleCache[plr] = nil
end)
Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        task.wait(0.5); pcall(rescanRoles)
    end)
end)

-- ================= GUI =================
local gui = Instance.new("ScreenGui")
gui.Name = "PannMM2Gui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = guiParent

-- Tombol bulat
local float = Instance.new("TextButton")
float.Size = UDim2.new(0, 54, 0, 54)
float.Position = UDim2.new(0, 20, 0, 120)
float.BackgroundColor3 = Color3.fromRGB(0, 140, 90)
float.TextColor3 = Color3.new(1, 1, 1)
float.Text = "P"
float.Font = Enum.Font.GothamBold
float.TextSize = 22
float.BorderSizePixel = 0
float.ZIndex = 10
float.Parent = gui
Instance.new("UICorner", float).CornerRadius = UDim.new(0.5, 0)

-- Panel
local panel = Instance.new("Frame")
panel.Size = UDim2.new(0, 230, 0, 270)
panel.Position = UDim2.new(0, 84, 0, 120)
panel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 5
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, 0, 0, 30)
header.BackgroundTransparency = 1
header.Text = "♟ PANN MM2"
header.TextColor3 = Color3.fromRGB(0, 255, 136)
header.Font = Enum.Font.GothamBold
header.TextSize = 16
header.ZIndex = 6
header.Parent = panel

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -34, 0, 3)
closeBtn.BackgroundColor3 = Color3.fromRGB(90, 40, 40)
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Text = "×"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.BorderSizePixel = 0
closeBtn.ZIndex = 7
closeBtn.Parent = panel
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

-- tap yang aman buat HP (gak ketelan drag)
local function bindTap(btn, callback)
    local downPos, moved = nil, false
    local lastFire = 0
    local function fire()
        local now = os.clock()
        if now - lastFire < 0.15 then return end
        lastFire = now
        callback()
    end
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            downPos = input.Position
            moved = false
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.Change and downPos then
                    if (input.Position - downPos).Magnitude > 8 then moved = true end
                end
            end)
        end
    end)
    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            if downPos and not moved then fire() end
            downPos = nil
        end
    end)
    btn.Activated:Connect(function()
        if not downPos then fire() end
    end)
end

-- Toggle
local function makeToggle(y, text, getter, setter, colorOn)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 34)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = getter() and (colorOn or Color3.fromRGB(0, 140, 90)) or Color3.fromRGB(90, 40, 40)
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Text = text .. ": " .. (getter() and "ON" or "OFF")
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.BorderSizePixel = 0
    btn.ZIndex = 6
    btn.Parent = panel
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    bindTap(btn, function()
        setter(not getter())
        btn.Text = text .. ": " .. (getter() and "ON" or "OFF")
        btn.BackgroundColor3 = getter() and (colorOn or Color3.fromRGB(0, 140, 90)) or Color3.fromRGB(90, 40, 40)
        if text == "ESP" then
            if not CONFIG.ESPEnabled then
                for plr in pairs(state.esp) do clearESP(plr) end
            else
                pcall(rescanRoles)
            end
        end
    end)
    return btn
end

makeToggle(36, "Auto Aim", function() return CONFIG.AutoAim end, function(v) CONFIG.AutoAim = v end, Color3.fromRGB(0, 140, 90))
makeToggle(76, "ESP", function() return CONFIG.ESPEnabled end, function(v) CONFIG.ESPEnabled = v end, Color3.fromRGB(0, 140, 90))
makeToggle(116, "Murderer ESP", function() return CONFIG.ShowMurderer end, function(v) CONFIG.ShowMurderer = v; pcall(rescanRoles) end, Color3.fromRGB(160, 40, 40))
makeToggle(156, "Sheriff ESP", function() return CONFIG.ShowSheriff end, function(v) CONFIG.ShowSheriff = v; pcall(rescanRoles) end, Color3.fromRGB(40, 100, 180))
makeToggle(196, "Auto Fire", function() return CONFIG.AutoFire end, function(v) CONFIG.AutoFire = v end, Color3.fromRGB(0, 140, 90))

local function setPanelVisible(v)
    state.panelOpen = v
    panel.Visible = v
end

bindTap(float, function()
    setPanelVisible(not state.panelOpen)
end)

bindTap(closeBtn, function()
    setPanelVisible(false)
end)

-- drag
local function makeDraggable(obj)
    local dragging, dragStart, startPos
    obj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = obj.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch
            or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

makeDraggable(float)
makeDraggable(panel)

print("[PANN] MM2 GUI loaded — tap P buat buka panel. ⚡")