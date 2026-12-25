--// Da Hood Scoobis Menu
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer
local Mouse = LP:GetMouse()

local MENU_NAME = "Da Hood Scoobis Menu"
local TOGGLE_KEYS = {
    [Enum.KeyCode.Insert] = true,
    [Enum.KeyCode.RightShift] = true,
}
local genv = (getgenv and getgenv()) or _G

local function getParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end
local parent = getParent()
if parent:FindFirstChild("UtilMenu") then parent.UtilMenu:Destroy() end
if parent:FindFirstChild("UtilMenuHUD") then parent.UtilMenuHUD:Destroy() end
if _G.__ExtraCleanup then pcall(_G.__ExtraCleanup) end

local function cam() return workspace.CurrentCamera end
local function myHum()
    local c = LP.Character
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function myRoot()
    local c = LP.Character
    return c and c:FindFirstChild("HumanoidRootPart")
end

--// Theme
local C = {
    BG = Color3.fromRGB(18, 18, 24), SIDE = Color3.fromRGB(23, 23, 31),
    PANEL = Color3.fromRGB(32, 32, 43), HOVER = Color3.fromRGB(42, 42, 56),
    ACCENT = Color3.fromRGB(88, 120, 255), TEXT = Color3.fromRGB(235, 235, 242),
    MUTED = Color3.fromRGB(150, 152, 170), OFF = Color3.fromRGB(60, 60, 78),
    GREEN = Color3.fromRGB(80, 220, 120), RED = Color3.fromRGB(235, 85, 85),
}
local TI = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
local function tween(o, props) TweenService:Create(o, TI, props):Play() end

local function new(class, props, par)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = par
    return o
end
local function round(o, r) new("UICorner", {CornerRadius = UDim.new(0, r or 6)}, o) return o end

local function makeDraggable(handle, target)
    local dragging, startPos, startInput
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startInput = true, target.Position, i.Position
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - startInput
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

--// Registries
local features, featureOrder = {}, {}
local sliders = {}
local function registerFeature(name, toggleFn, getFn, setFn)
    if not features[name] then table.insert(featureOrder, name) end
    features[name] = {Toggle = toggleFn, Get = getFn, Set = setFn}
end
local waitingForKey = false

--// Overlay: HUD + on-screen toasts (visible even when the menu is hidden)
local overlay = new("ScreenGui", {
    Name = "UtilMenuHUD", ResetOnSpawn = false, DisplayOrder = 999998,
    IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)

local toastBox = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70),
    Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
}, overlay)
new("UIListLayout", {
    Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, toastBox)

local toastN = 0
local function notify(text, kind)
    local color = (kind == "on" and C.GREEN) or (kind == "off" and C.RED) or C.ACCENT
    toastN += 1
    local t = new("Frame", {
        Size = UDim2.fromOffset(250, 26), BackgroundColor3 = C.BG, BackgroundTransparency = 1,
        BorderSizePixel = 0, LayoutOrder = toastN,
    }, toastBox)
    round(t, 6)
    local stripe = new("Frame", {
        Size = UDim2.new(0, 3, 1, -8), Position = UDim2.fromOffset(5, 4), BackgroundColor3 = color,
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, t)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = C.TEXT, TextTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, t)
    tween(t, {BackgroundTransparency = 0.15})
    tween(stripe, {BackgroundTransparency = 0})
    tween(lbl, {TextTransparency = 0})

    local frames = {}
    for _, c in ipairs(toastBox:GetChildren()) do
        if c:IsA("Frame") then table.insert(frames, c) end
    end
    if #frames > 4 then
        table.sort(frames, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
        frames[1]:Destroy()
    end

    task.delay(2, function()
        if t and t.Parent then
            tween(t, {BackgroundTransparency = 1})
            tween(stripe, {BackgroundTransparency = 1})
            tween(lbl, {TextTransparency = 1})
            task.delay(0.25, function() if t then t:Destroy() end end)
        end
    end)
end

-- HUD (draggable, shows toggle states)
local hudOnlyEnabled = false
local hud = new("Frame", {
    Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(160, 0), AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = C.BG, BackgroundTransparency = 0.45, BorderSizePixel = 0,
}, overlay)
round(hud, 8)
new("UIListLayout", {Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder}, hud)
new("UIPadding", {
    PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
    PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
}, hud)
local hudHeader = new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "FEATURES", TextColor3 = C.MUTED,
    Font = Enum.Font.GothamBold, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 0,
}, hud)
makeDraggable(hudHeader, hud)

local hudRows, hudCount = {}, 0
local function hudAdd(name)
    hudCount += 1
    local row = new("Frame", {Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, LayoutOrder = hudCount}, hud)
    local nameLbl = new("TextLabel", {
        Size = UDim2.new(1, -30, 1, 0), BackgroundTransparency = 1, Text = name, TextColor3 = C.MUTED,
        Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    local stLbl = new("TextLabel", {
        Size = UDim2.fromOffset(28, 15), Position = UDim2.new(1, -28, 0, 0), BackgroundTransparency = 1,
        Text = "OFF", TextColor3 = C.RED, Font = Enum.Font.GothamBold, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    hudRows[name] = {row = row, name = nameLbl, state = stLbl, on = false}
    row.Visible = not hudOnlyEnabled
end
local function hudSet(name, on)
    local r = hudRows[name]
    if not r then return end
    r.on = on
    r.state.Text = on and "ON" or "OFF"
    r.state.TextColor3 = on and C.GREEN or C.RED
    r.name.TextColor3 = on and C.TEXT or C.MUTED
    r.row.Visible = on or not hudOnlyEnabled
end
local function hudRefresh()
    for _, r in pairs(hudRows) do r.row.Visible = r.on or not hudOnlyEnabled end
end

--// Window
local WIN_W, WIN_H = 540, 400
local gui = new("ScreenGui", {
    Name = "UtilMenu", ResetOnSpawn = false, DisplayOrder = 999999,
    IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, parent)
registerFeature("Show / hide menu", function() gui.Enabled = not gui.Enabled end, function() return gui.Enabled end)

local main = new("Frame", {
    Size = UDim2.fromOffset(WIN_W, WIN_H), Position = UDim2.new(0.5, -WIN_W/2, 0.5, -WIN_H/2),
    BackgroundColor3 = C.BG, BorderSizePixel = 0, ClipsDescendants = true,
}, gui)
round(main, 10)
new("UIStroke", {Color = C.ACCENT, Thickness = 1, Transparency = 0.6}, main)

local titleBar = new("Frame", {Size = UDim2.new(1,0,0,34), BackgroundColor3 = C.SIDE, BorderSizePixel = 0}, main)
round(titleBar, 10)
new("Frame", {Size = UDim2.new(1,0,0,10), Position = UDim2.new(0,0,1,-10), BackgroundColor3 = C.SIDE, BorderSizePixel = 0}, titleBar)
new("Frame", {Size = UDim2.fromOffset(3,16), Position = UDim2.fromOffset(12,9), BackgroundColor3 = C.ACCENT, BorderSizePixel = 0}, titleBar)
new("TextLabel", {
    Size = UDim2.new(1,-100,1,0), Position = UDim2.fromOffset(22,0), BackgroundTransparency = 1,
    Text = MENU_NAME, TextColor3 = C.TEXT, Font = Enum.Font.GothamBold, TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local function titleButton(text, x)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(24,24), Position = UDim2.new(1,x,0,5), BackgroundColor3 = C.PANEL,
        Text = text, TextColor3 = C.TEXT, Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = false,
    }, titleBar)
    round(b, 6)
    b.MouseEnter:Connect(function() tween(b, {BackgroundColor3 = C.HOVER}) end)
    b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = C.PANEL}) end)
    return b
end
local closeBtn = titleButton("x", -32)
local minBtn = titleButton("-", -62)

local body = new("Frame", {Size = UDim2.new(1,0,1,-34), Position = UDim2.fromOffset(0,34), BackgroundTransparency = 1}, main)

local sidebar = new("ScrollingFrame", {
    Size = UDim2.new(0,130,1,0), BackgroundColor3 = C.SIDE, BorderSizePixel = 0,
    ScrollBarThickness = 2, ScrollBarImageColor3 = C.ACCENT, CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, body)
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)
new("UIPadding", {
    PaddingTop = UDim.new(0,8), PaddingLeft = UDim.new(0,8), PaddingRight = UDim.new(0,8),
    PaddingBottom = UDim.new(0,28),
}, sidebar)

local pageHolder = new("Frame", {
    Size = UDim2.new(1,-138,1,-10), Position = UDim2.fromOffset(134,5), BackgroundTransparency = 1,
}, body)

new("TextLabel", {
    Size = UDim2.new(0,130,0,18), Position = UDim2.new(0,0,1,-22), BackgroundTransparency = 1,
    Text = "Insert / RShift: hide", TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 10,
}, body)

makeDraggable(titleBar, main)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    body.Visible = not minimized
    tween(main, {Size = minimized and UDim2.fromOffset(WIN_W, 34) or UDim2.fromOffset(WIN_W, WIN_H)})
    minBtn.Text = minimized and "+" or "-"
end)
UIS.InputBegan:Connect(function(i, gp)
    if gp or waitingForKey then return end
    if TOGGLE_KEYS[i.KeyCode] then gui.Enabled = not gui.Enabled end
end)

--// Tabs
local content
local tabs = {}
local order = 0
local function nextOrder() order += 1 return order end

local function selectTab(name)
    for n, t in pairs(tabs) do
        local on = (n == name)
        t.page.Visible = on
        t.bar.Visible = on
        tween(t.btn, {BackgroundColor3 = on and C.PANEL or C.SIDE, TextColor3 = on and C.TEXT or C.MUTED})
    end
end

local function newTab(name)
    local btn = new("TextButton", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.SIDE, Text = "   " .. name, TextColor3 = C.MUTED,
        Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false, LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, sidebar)
    round(btn, 6)
    local bar = new("Frame", {
        Size = UDim2.fromOffset(3,16), Position = UDim2.new(0,0,0.5,-8), BackgroundColor3 = C.ACCENT,
        BorderSizePixel = 0, Visible = false,
    }, btn)
    round(bar, 2)
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.ACCENT, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
    }, pageHolder)
    new("UIListLayout", {Padding = UDim.new(0,6), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    new("UIPadding", {PaddingRight = UDim.new(0,6), PaddingBottom = UDim.new(0,8)}, page)
    tabs[name] = {btn = btn, bar = bar, page = page}
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    content = page
    return page
end

--// Components
local function section(text)
    return new("TextLabel", {
        Size = UDim2.new(1,0,0,20), BackgroundTransparency = 1, Text = string.upper(text),
        TextColor3 = C.ACCENT, Font = Enum.Font.GothamBold, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(),
    }, content)
end

local function note(text, height)
    return new("TextLabel", {
        Size = UDim2.new(1,0,0,height or 30), BackgroundTransparency = 1, Text = text, TextWrapped = true,
        TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = nextOrder(),
    }, content)
end

local function button(text, cb)
    local b = new("TextButton", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, Text = text, TextColor3 = C.TEXT,
        Font = Enum.Font.GothamMedium, TextSize = 12, AutoButtonColor = false,
        LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, content)
    round(b)
    b.MouseEnter:Connect(function() tween(b, {BackgroundColor3 = C.HOVER}) end)
    b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = C.PANEL}) end)
    b.MouseButton1Click:Connect(function() cb(b) end)
    return b
end

local function textInput(placeholder, default)
    local t = new("TextBox", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, Text = default or "",
        PlaceholderText = placeholder, PlaceholderColor3 = C.MUTED, TextColor3 = C.TEXT,
        Font = Enum.Font.GothamMedium, TextSize = 12, ClearTextOnFocus = false,
        LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, content)
    round(t)
    return t
end

local function toggle(text, cb, opts)
    local noHud = opts and opts.noHud
    local row = new("Frame", {Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, LayoutOrder = nextOrder(), BorderSizePixel = 0}, content)
    round(row)
    new("TextLabel", {
        Size = UDim2.new(1,-60,1,0), Position = UDim2.fromOffset(10,0), BackgroundTransparency = 1,
        Text = text, TextColor3 = C.TEXT, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local sw = new("Frame", {Size = UDim2.fromOffset(34,16), Position = UDim2.new(1,-44,0.5,-8), BackgroundColor3 = C.OFF, BorderSizePixel = 0}, row)
    round(sw, 8)
    local knob = new("Frame", {Size = UDim2.fromOffset(12,12), Position = UDim2.fromOffset(2,2), BackgroundColor3 = C.TEXT, BorderSizePixel = 0}, sw)
    round(knob, 6)
    local hit = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = ""}, row)

    local state = false
    local obj = {}
    function obj.Set(s, silent)
        state = s and true or false
        tween(sw, {BackgroundColor3 = state and C.ACCENT or C.OFF})
        tween(knob, {Position = state and UDim2.fromOffset(20,2) or UDim2.fromOffset(2,2)})
        if not noHud then hudSet(text, state) end
        if not silent then cb(state) end
    end
    function obj.Get() return state end
    function obj.Toggle() obj.Set(not state) end
    hit.MouseButton1Click:Connect(obj.Toggle)
    if not noHud then hudAdd(text) end
    registerFeature(text, obj.Toggle, obj.Get, obj.Set)
    return obj
end

local function slider(text, min, max, default, step, cb)
    local row = new("Frame", {Size = UDim2.new(1,0,0,44), BackgroundColor3 = C.PANEL, LayoutOrder = nextOrder(), BorderSizePixel = 0}, content)
    round(row)
    new("TextLabel", {
        Size = UDim2.new(1,-70,0,20), Position = UDim2.fromOffset(10,4), BackgroundTransparency = 1,
        Text = text, TextColor3 = C.TEXT, Font = Enum.Font.GothamMedium, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local valLbl = new("TextLabel", {
        Size = UDim2.fromOffset(60,20), Position = UDim2.new(1,-70,0,4), BackgroundTransparency = 1,
        TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local bar = new("Frame", {Size = UDim2.new(1,-20,0,6), Position = UDim2.new(0,10,1,-14), BackgroundColor3 = C.OFF, BorderSizePixel = 0}, row)
    round(bar, 3)
    local fill = new("Frame", {Size = UDim2.fromScale(0,1), BackgroundColor3 = C.ACCENT, BorderSizePixel = 0}, bar)
    round(fill, 3)
    local hit = new("TextButton", {Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = ""}, row)

    local value = default
    local function fmt(v) return step < 1 and string.format("%.3f", v) or tostring(math.floor(v + 0.5)) end
    local function setValue(v, silent)
        v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        value = v
        fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
        valLbl.Text = fmt(v)
        if not silent then cb(v) end
    end
    setValue(default, true)
    sliders[text] = {Get = function() return value end, Set = function(v) setValue(v) end}

    local dragging = false
    local function fromX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        setValue(min + (max - min) * rel)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            fromX(i.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            fromX(i.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local function buildDropdown(prompt)
    local btn = new("TextButton", {
        Size = UDim2.new(1,0,0,30), BackgroundColor3 = C.PANEL, Text = "  " .. prompt, TextColor3 = C.TEXT,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false, LayoutOrder = nextOrder(), BorderSizePixel = 0,
    }, content)
    round(btn)
    local arrow = new("TextLabel", {
        Size = UDim2.fromOffset(24,30), Position = UDim2.new(1,-26,0,0), BackgroundTransparency = 1,
        Text = "v", TextColor3 = C.MUTED, Font = Enum.Font.GothamBold, TextSize = 12,
    }, btn)
    btn.MouseEnter:Connect(function() tween(btn, {BackgroundColor3 = C.HOVER}) end)
    btn.MouseLeave:Connect(function() tween(btn, {BackgroundColor3 = C.PANEL}) end)

    local list = new("ScrollingFrame", {
        Size = UDim2.new(1,0,0,110), BackgroundColor3 = C.SIDE, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = C.ACCENT, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, LayoutOrder = nextOrder(),
    }, content)
    round(list)
    new("UIListLayout", {Padding = UDim.new(0,2)}, list)
    new("UIPadding", {PaddingTop = UDim.new(0,3), PaddingLeft = UDim.new(0,3), PaddingRight = UDim.new(0,3), PaddingBottom = UDim.new(0,3)}, list)

    local api = {}
    function api.setText(t) btn.Text = "  " .. (t or prompt) end
    function api.clear()
        for _, c in ipairs(list:GetChildren()) do
            if c:IsA("TextButton") or c.Name == "Empty" then c:Destroy() end
        end
    end
    function api.addItem(text, onClick)
        local b = new("TextButton", {
            Size = UDim2.new(1,-4,0,24), BackgroundColor3 = C.PANEL, BorderSizePixel = 0, AutoButtonColor = false,
            Text = "  " .. text, TextColor3 = C.TEXT, Font = Enum.Font.Gotham, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, list)
        round(b, 4)
        b.MouseEnter:Connect(function() tween(b, {BackgroundColor3 = C.HOVER}) end)
        b.MouseLeave:Connect(function() tween(b, {BackgroundColor3 = C.PANEL}) end)
        b.MouseButton1Click:Connect(function()
            list.Visible = false
            arrow.Text = "v"
            onClick()
        end)
    end
    function api.empty(text)
        new("TextLabel", {
            Name = "Empty", Size = UDim2.new(1,0,0,24), BackgroundTransparency = 1, Text = text,
            TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 11,
        }, list)
    end
    api._btn, api._list, api._arrow = btn, list, arrow
    return api
end

local dropdowns = {}
local function playerDropdown(prompt, filter, onPick)
    local api = buildDropdown(prompt)
    function api.refresh()
        api.clear()
        local count = 0
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and filter(p) then
                count += 1
                api.addItem(p.DisplayName .. "  (@" .. p.Name .. ")", function() onPick(p, api) end)
            end
        end
        if count == 0 then api.empty("No players") end
    end
    api._btn.MouseButton1Click:Connect(function()
        api._list.Visible = not api._list.Visible
        api._arrow.Text = api._list.Visible and "^" or "v"
    end)
    table.insert(dropdowns, api)
    return api
end

local function listDropdown(prompt, getItems, onPick)
    local api = buildDropdown(prompt)
    function api.refresh()
        api.clear()
        local items = getItems()
        if #items == 0 then api.empty("Nothing here") end
        for _, name in ipairs(items) do
            api.addItem(name, function() onPick(name, api) end)
        end
    end
    api._btn.MouseButton1Click:Connect(function()
        api._list.Visible = not api._list.Visible
        api._arrow.Text = api._list.Visible and "^" or "v"
        if api._list.Visible then api.refresh() end
    end)
    return api
end

local function refreshDropdowns()
    for _, d in ipairs(dropdowns) do d.refresh() end
end

--// Shared state
local allies = {}
local selected, specCharConn
local bringTarget

local function stopSpectate()
    if specCharConn then specCharConn:Disconnect() specCharConn = nil end
    local h = myHum()
    if h then cam().CameraSubject = h end
end
local function applySpectate(plr)
    local ch = plr.Character
    local h = ch and ch:FindFirstChildOfClass("Humanoid")
    if h then cam().CameraSubject = h end
end

--// TAB: PLAYERS
newTab("Players")
section("Spectate")
local specDrop = playerDropdown("Select player to spectate",
    function() return true end,
    function(p, api)
        stopSpectate()
        selected = p
        api.setText("Spectating: " .. p.DisplayName)
        applySpectate(p)
        specCharConn = p.CharacterAdded:Connect(function()
            task.wait(0.3)
            if selected == p then applySpectate(p) end
        end)
    end)

local function doStopSpectating()
    selected = nil
    stopSpectate()
    specDrop.setText("Select player to spectate")
end
button("Stop spectating", doStopSpectating)
registerFeature("Stop spectating", doStopSpectating)

local function doTpToSpectated()
    local plr = selected
    if not plr then return notify("Spectate someone first") end
    local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    local myR = myRoot()
    if not (theirRoot and myR) then return notify("Player has no character") end
    myR.CFrame = theirRoot.CFrame * CFrame.new(0, 0, 3)
    doStopSpectating()
    notify("Teleported")
end
button("Teleport to spectated player", doTpToSpectated)
registerFeature("Teleport to spectated player", doTpToSpectated)

LP.CharacterAdded:Connect(function()
    if selected then task.wait(0.3) applySpectate(selected) end
end)

section("Bring player")
local bringDrop = playerDropdown("Select player to bring",
    function() return true end,
    function(p, api)
        bringTarget = p
        api.setText("Bring: " .. p.DisplayName)
    end)

local bringing = false
button("Attempt to bring", function()
    local plr = bringTarget
    if not plr then return notify("Select a player first") end
    if bringing then return end
    bringing = true
    local t0 = os.clock()
    local conn
    conn = RunService.Heartbeat:Connect(function()
        local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local myR = myRoot()
        if not theirRoot or not myR or os.clock() - t0 > 1.5 then
            conn:Disconnect()
            bringing = false
            return
        end
        pcall(function()
            theirRoot.AssemblyLinearVelocity = Vector3.zero
            theirRoot.CFrame = myR.CFrame * CFrame.new(0, 0, -4)
        end)
    end)
end)
note("Often only moves them on your screen; the server usually ignores it.", 28)

section("Allies")
playerDropdown("Add ally",
    function(p) return not allies[p.UserId] end,
    function(p) allies[p.UserId] = true refreshDropdowns() notify("Added " .. p.DisplayName) end)
playerDropdown("Remove ally",
    function(p) return allies[p.UserId] end,
    function(p) allies[p.UserId] = nil refreshDropdowns() notify("Removed " .. p.DisplayName) end)

Players.PlayerAdded:Connect(function() task.defer(refreshDropdowns) end)
Players.PlayerRemoving:Connect(function(p)
    if p == selected then doStopSpectating() end
    if p == bringTarget then
        bringTarget = nil
        bringDrop.setText("Select player to bring")
    end
    task.defer(refreshDropdowns)
end)
refreshDropdowns()

--// TAB: DA HOOD
newTab("Da Hood")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local function mainEvent() return ReplicatedStorage:FindFirstChild("MainEvent") end

local function isKO(char)
    local be = char and char:FindFirstChild("BodyEffects")
    local ko = be and be:FindFirstChild("K.O")
    return ko ~= nil and ko.Value == true
end


section("Teleports")
local function partOf(inst)
    if inst:IsA("BasePart") then return inst end
    return inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Head")
        or inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
end

local function teleportNear(part)
    local root = myRoot()
    if not root then return false end
    local pos = part.Position + part.CFrame.LookVector * 4 + Vector3.new(0, 2, 0)
    root.CFrame = CFrame.new(pos)
    return true
end

local function findDealer()
    for _, inst in ipairs(workspace:GetDescendants()) do
        if (inst:IsA("Model") or inst:IsA("BasePart")) and inst.Name:lower():find("dealer")
            and not Players:GetPlayerFromCharacter(inst) then
            local part = partOf(inst)
            if part then return part, inst.Name end
        end
    end
end

local function doTpDealer()
    local part, name = findDealer()
    if not part then return notify("No dealer found in this server") end
    if teleportNear(part) then notify("Teleported to " .. name) end
end
button("Teleport to dealer", doTpDealer)
registerFeature("Teleport to dealer", doTpDealer)

local selectedShop
listDropdown("Select shop item",
    function()
        local out = {}
        local ig = workspace:FindFirstChild("Ignored")
        local shop = ig and ig:FindFirstChild("Shop")
        if shop then
            for _, c in ipairs(shop:GetChildren()) do table.insert(out, c.Name) end
        end
        table.sort(out)
        return out
    end,
    function(name, api)
        selectedShop = name
        api.setText(name)
    end)
button("Teleport to shop item", function()
    if not selectedShop then return notify("Select a shop item first") end
    local ig = workspace:FindFirstChild("Ignored")
    local shop = ig and ig:FindFirstChild("Shop")
    local item = shop and shop:FindFirstChild(selectedShop)
    local part = item and partOf(item)
    if not part then return notify("Item not found") end
    if teleportNear(part) then notify("Teleported to " .. selectedShop) end
end)
note("The dealer is found by name in the workspace when you click, so it only works if the game has an object named 'dealer' loaded. Shop items come from workspace.Ignored.Shop.", 66)

section("Grab protection")
local function breakGrab()
    local ch = LP.Character
    local gc = ch and ch:FindFirstChild("GRABBING_CONSTRAINT")
    if gc then
        gc:Destroy()
        return true
    end
    return false
end
local antiGrabConn
toggle("Anti-grab", function(on)
    if antiGrabConn then antiGrabConn:Disconnect() antiGrabConn = nil end
    if on then
        antiGrabConn = RunService.Heartbeat:Connect(function() breakGrab() end)
    end
end)
local function doBreakGrab()
    notify(breakGrab() and "Grab broken" or "You're not being grabbed")
end
button("Break grab now", doBreakGrab)
registerFeature("Break grab now", doBreakGrab)
note("Da Hood puts a GRABBING_CONSTRAINT on your character while you're grabbed. Anti-grab deletes it every frame, which frees you on your side. A client script can't reset the grabber's own state.", 66)

section("TP walk")
local tpwalkConn
local tpwalkSpeed = 1
toggle("TP walk", function(on)
    if tpwalkConn then tpwalkConn:Disconnect() tpwalkConn = nil end
    if on then
        tpwalkConn = RunService.Heartbeat:Connect(function(dt)
            local hum, root = myHum(), myRoot()
            if hum and root and hum.MoveDirection.Magnitude > 0 then
                root.CFrame = root.CFrame + hum.MoveDirection * tpwalkSpeed * dt * 60
            end
        end)
    end
end)
slider("TP walk speed", 0.1, 5, tpwalkSpeed, 0.1, function(v) tpwalkSpeed = v end)

section("Actions")
local stompOn = false
local stompRange = 12
local stompDelay = 0.05
toggle("Auto stomp", function(on)
    stompOn = on
    if on then
        task.spawn(function()
            while stompOn do
                local root = myRoot()
                local ev = mainEvent()
                if root and ev then
                    local nearest, nearestD
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LP then
                            local ch = p.Character
                            local r = ch and (ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
                                or ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("HumanoidRootPart"))
                            if r and isKO(ch) then
                                local d = (r.Position - root.Position).Magnitude
                                if d <= stompRange and (not nearestD or d < nearestD) then
                                    nearest, nearestD = p, d
                                end
                            end
                        end
                    end
                    if nearest and not allies[nearest.UserId] then
                        pcall(function() ev:FireServer("Stomp") end)
                    end
                end
                task.wait(stompDelay)
            end
        end)
    end
end)
slider("Auto stomp range", 5, 30, stompRange, 1, function(v) stompRange = v end)
slider("Auto stomp delay (s)", 0, 0.5, stompDelay, 0.01, function(v) stompDelay = v end)
note("Only stomps when a KO'd player is within range, and never when the nearest KO'd player is an ally.", 30)

section("Anti-stomp")
local antiStompConn
local stompDistance = 30
local lastReset = 0

toggle("Anti-stomp", function(on)
    if antiStompConn then antiStompConn:Disconnect() antiStompConn = nil end
    if on then
        antiStompConn = RunService.Heartbeat:Connect(function()
            local ch, root = LP.Character, myRoot()
            if not ch or not root or not isKO(ch) then return end
            if os.clock() - lastReset < 2 then return end
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP then
                    local pch = p.Character
                    local r = pch and pch:FindFirstChild("HumanoidRootPart")
                    if r and not isKO(pch) and (r.Position - root.Position).Magnitude <= stompDistance then
                        lastReset = os.clock()
                        notify("Anti-stomp: resetting")
                        ch:Destroy()
                        return
                    end
                end
            end
        end)
    end
end)
slider("Anti-stomp distance", 5, 60, stompDistance, 1, function(v) stompDistance = v end)
note("While you're KO'd, if a player who isn't KO'd gets within this distance, your character is destroyed so you respawn instead of being stomped.", 54)

section("Exclusive")
local canClick = type(fireclickdetector) == "function"
local shopBusy = false
local function shopFolder()
    local ig = workspace:FindFirstChild("Ignored")
    return ig and ig:FindFirstChild("Shop")
end
local function dropFolder()
    local ig = workspace:FindFirstChild("Ignored")
    return ig and ig:FindFirstChild("Drop")
end
local function cashValue()
    local df = LP:FindFirstChild("DataFolder")
    local cur = df and df:FindFirstChild("Currency")
    return cur and cur.Value or 0
end

-- No slowdown
local noSlowConn
toggle("No slowdown", function(on)
    if noSlowConn then noSlowConn:Disconnect() noSlowConn = nil end
    if on then
        noSlowConn = RunService.Heartbeat:Connect(function()
            local ch = LP.Character
            local be = ch and ch:FindFirstChild("BodyEffects")
            local mv = be and be:FindFirstChild("Movement")
            if not mv then return end
            for _, n in ipairs({"NoJumping", "ReduceWalk", "NoWalkSpeed"}) do
                local o = mv:FindFirstChild(n)
                if o then o:Destroy() end
            end
        end)
    end
end)

-- Auto reload
local reloadOn = false
toggle("Auto reload", function(on)
    reloadOn = on
    if on then
        task.spawn(function()
            while reloadOn do
                local ch = LP.Character
                local tool = ch and ch:FindFirstChildOfClass("Tool")
                local ammo = tool and tool:FindFirstChild("Ammo")
                local ev = mainEvent()
                if ev and ammo and ammo.Value <= 0 then
                    pcall(function() ev:FireServer("Reload", tool) end)
                    task.wait(1.5)
                end
                task.wait(0.2)
            end
        end)
    end
end)

-- Auto armor
local armorOn = false
toggle("Auto armor", function(on)
    armorOn = on
    if on then
        task.spawn(function()
            while armorOn do
                local ch, root = LP.Character, myRoot()
                local be = ch and ch:FindFirstChild("BodyEffects")
                local armor = be and be:FindFirstChild("Armor")
                local shop = shopFolder()
                if canClick and armor and shop and root and not isKO(ch) and armor.Value <= 0 then
                    local item
                    for _, c in ipairs(shop:GetChildren()) do
                        if c.Name:lower():find("armor") and c:FindFirstChild("ClickDetector") and c:FindFirstChild("Head") then
                            local priceStr = c.Name:match("%$([%d,]+)") or "0"
                            priceStr = priceStr:gsub(",", "")
                            if cashValue() >= (tonumber(priceStr) or 0) then
                                item = c
                                break
                            end
                        end
                    end
                    if item and not shopBusy then
                        shopBusy = true
                        local home = root.CFrame
                        root.CFrame = item.Head.CFrame
                        task.wait(0.3)
                        for _ = 1, 2 do
                            pcall(fireclickdetector, item.ClickDetector)
                            task.wait(0.15)
                        end
                        root.CFrame = home
                        shopBusy = false
                        task.wait(2)
                    end
                end
                task.wait(0.5)
            end
        end)
    end
end)

-- Auto collect cash drops
local cashOn, cashTp = false, false
toggle("Auto collect cash drops", function(on)
    cashOn = on
    if on then
        task.spawn(function()
            while cashOn do
                local drop, root, ch = dropFolder(), myRoot(), LP.Character
                if canClick and drop and root and ch and not isKO(ch) and not _G.__DroppingCash then
                    for _, d in ipairs(drop:GetChildren()) do
                        if not cashOn then break end
                        if d.Name == "MoneyDrop" and d:IsA("BasePart") and d.Position.Y > -50 then
                            local cd = d:FindFirstChildOfClass("ClickDetector")
                            if cd then
                                local dist = (d.Position - root.Position).Magnitude
                                if dist <= 18 then
                                    pcall(fireclickdetector, cd)
                                elseif cashTp and dist <= 300 and not shopBusy then
                                    shopBusy = true
                                    local home = root.CFrame
                                    root.CFrame = d.CFrame
                                    task.wait(0.15)
                                    pcall(fireclickdetector, cd)
                                    task.wait(0.1)
                                    root.CFrame = home
                                    shopBusy = false
                                end
                            end
                        end
                    end
                end
                task.wait(0.25)
            end
        end)
    end
end)
toggle("Cash collect: teleport to drops", function(on) cashTp = on end)
note("No slowdown removes the game's slow effects. Auto reload fires the Reload remote when your gun's Ammo hits 0. Auto armor buys armor from the shop when yours is 0 and you can afford it, then returns you. Cash collect picks up MoneyDrops within 18 studs; teleport mode flies to drops up to 300 studs away and back.", 110)

section("Auto buy")
local trackedGuns = {}
local gunHolder

local function priceOf(item)
    local s = item.Name:match("%$([%d,]+)") or "0"
    s = s:gsub(",", "")
    return tonumber(s) or 0
end

local function findShopItem(gun, wantAmmo)
    local shop = shopFolder()
    if not shop then return nil end
    local g = gun:lower()
    for _, c in ipairs(shop:GetChildren()) do
        local n = c.Name:lower()
        local isAmmo = n:find("ammo", 1, true) ~= nil
        local matches
        if wantAmmo then
            matches = isAmmo and n:find(g, 1, true) ~= nil
        else
            matches = (not isAmmo) and n:find("[" .. g .. "]", 1, true) ~= nil
        end
        if matches and c:FindFirstChild("ClickDetector") and c:FindFirstChild("Head") then
            return c
        end
    end
end

local function buyAt(item, clicks)
    local root = myRoot()
    if not root then return false end
    shopBusy = true
    local home = root.CFrame
    root.CFrame = item.Head.CFrame
    task.wait(0.3)
    for _ = 1, clicks do
        pcall(fireclickdetector, item.ClickDetector)
        task.wait(0.2)
    end
    local r2 = myRoot()
    if r2 then r2.CFrame = home end
    shopBusy = false
    return true
end

local function hasTool(name)
    local ch = LP.Character
    local bp = LP:FindFirstChild("Backpack")
    return (bp and bp:FindFirstChild(name)) or (ch and ch:FindFirstChild(name))
end

local function refreshGunRows()
    for _, c in ipairs(gunHolder:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    if #trackedGuns == 0 then
        local e = new("Frame", {Size = UDim2.new(1,0,0,22), BackgroundTransparency = 1}, gunHolder)
        new("TextLabel", {
            Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "No guns tracked yet",
            TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        }, e)
        return
    end
    for i, g in ipairs(trackedGuns) do
        local row = new("Frame", {Size = UDim2.new(1,0,0,26), BackgroundColor3 = C.PANEL, BorderSizePixel = 0}, gunHolder)
        round(row, 5)
        new("TextLabel", {
            Size = UDim2.new(1,-40,1,0), Position = UDim2.fromOffset(8,0), BackgroundTransparency = 1,
            Text = "[" .. g .. "]", TextColor3 = C.TEXT, Font = Enum.Font.Gotham, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        local x = new("TextButton", {
            Size = UDim2.fromOffset(22,18), Position = UDim2.new(1,-28,0.5,-9), BackgroundColor3 = C.OFF,
            Text = "x", TextColor3 = C.TEXT, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false,
        }, row)
        round(x, 4)
        x.MouseButton1Click:Connect(function()
            local idx = table.find(trackedGuns, g)
            if idx then table.remove(trackedGuns, idx) end
            refreshGunRows()
        end)
    end
end

listDropdown("Add gun to keep stocked",
    function()
        local seen, out = {}, {}
        local shop = shopFolder()
        if shop then
            for _, c in ipairs(shop:GetChildren()) do
                local b = c.Name:match("%[(.-)%]")
                if b and not c.Name:lower():find("ammo", 1, true) and not seen[b] then
                    seen[b] = true
                    table.insert(out, b)
                end
            end
        end
        table.sort(out)
        return out
    end,
    function(name, api)
        api.setText("Add gun to keep stocked")
        if not table.find(trackedGuns, name) then
            table.insert(trackedGuns, name)
            refreshGunRows()
            notify("Tracking [" .. name .. "]")
        end
    end)

gunHolder = new("Frame", {
    Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
    LayoutOrder = nextOrder(),
}, content)
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, gunHolder)
refreshGunRows()

local gunBuyOn, ammoBuyOn = false, false
local ammoThreshold, ammoClicks = 100, 5
local lastGunBuy, lastAmmoBuy = {}, {}

toggle("Auto buy guns", function(on)
    gunBuyOn = on
    if on then
        task.spawn(function()
            while gunBuyOn do
                local ch, root = LP.Character, myRoot()
                if canClick and root and ch and not shopBusy and not isKO(ch) then
                    for _, g in ipairs(trackedGuns) do
                        if not hasTool("[" .. g .. "]") and os.clock() - (lastGunBuy[g] or 0) > 6 then
                            local item = findShopItem(g, false)
                            if item and cashValue() >= priceOf(item) then
                                lastGunBuy[g] = os.clock()
                                buyAt(item, 2)
                                notify("Bought [" .. g .. "]")
                                break
                            end
                        end
                    end
                end
                task.wait(1)
            end
        end)
    end
end)

local ammoSource = "MaxAmmo"
local ammoLock = {}

local function ammoValueOf(tool)
    local v = tool:FindFirstChild(ammoSource)
    if v and typeof(v.Value) == "number" then return v.Value end
    return nil
end

toggle("Auto buy ammo", function(on)
    ammoBuyOn = on
    ammoLock = {}
    if on then
        task.spawn(function()
            while ammoBuyOn do
                local ch, root = LP.Character, myRoot()
                if canClick and root and ch and not shopBusy and not isKO(ch) then
                    local tools = {}
                    local bp = LP:FindFirstChild("Backpack")
                    if bp then for _, t in ipairs(bp:GetChildren()) do table.insert(tools, t) end end
                    for _, t in ipairs(ch:GetChildren()) do table.insert(tools, t) end
                    for _, t in ipairs(tools) do
                        local val = t:IsA("Tool") and ammoValueOf(t)
                        if val then
                            local st = ammoLock[t.Name]
                            if st and st.waiting then
                                if val ~= st.base then
                                    st.waiting = false
                                    st.fails = 0
                                elseif os.clock() - st.t > 20 then
                                    st.waiting = false
                                    st.fails += 1
                                    if st.fails >= 2 then
                                        st.disabled = true
                                        notify("Ammo value never changed - try the other ammo source")
                                    end
                                end
                            end
                            local fails = st and st.fails or 0
                            local cooldown = math.min(10 * (2 ^ fails), 120)
                            local ready = not st or (not st.waiting and not st.disabled and os.clock() - st.t > cooldown)
                            if val < ammoThreshold and ready then
                                local gun = t.Name:match("%[(.-)%]") or t.Name
                                local item = findShopItem(gun, true)
                                if item and cashValue() >= priceOf(item) then
                                    ammoLock[t.Name] = {base = val, t = os.clock(), fails = fails, waiting = true}
                                    buyAt(item, ammoClicks)
                                    notify("Bought ammo: " .. gun)
                                    break
                                end
                            end
                        end
                    end
                end
                task.wait(1)
            end
        end)
    end
end)
button("Ammo source: MaxAmmo", function(b)
    ammoSource = (ammoSource == "MaxAmmo") and "Ammo" or "MaxAmmo"
    ammoLock = {}
    b.Text = "Ammo source: " .. ammoSource
end)
slider("Ammo threshold", 0, 300, ammoThreshold, 5, function(v) ammoThreshold = v end)
slider("Ammo buy clicks", 1, 10, ammoClicks, 1, function(v) ammoClicks = v end)
local ammoReadout = note("Ammo reading: (hold a gun)", 30)
task.spawn(function()
    while gui.Parent do
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if not (tool and tool:FindFirstChild("Ammo")) then
            local bp = LP:FindFirstChild("Backpack")
            tool = nil
            if bp then
                for _, t in ipairs(bp:GetChildren()) do
                    if t:IsA("Tool") and t:FindFirstChild("Ammo") then tool = t break end
                end
            end
        end
        if tool then
            local a, m = tool:FindFirstChild("Ammo"), tool:FindFirstChild("MaxAmmo")
            ammoReadout.Text = string.format("%s  Ammo = %s  MaxAmmo = %s  (checking %s)",
                tool.Name, a and tostring(a.Value) or "n/a", m and tostring(m.Value) or "n/a", ammoSource)
        else
            ammoReadout.Text = "Ammo reading: no gun with an Ammo value found"
        end
        task.wait(0.5)
    end
end)
note("Auto buy guns: if a tracked gun's tool isn't in your inventory, it teleports to that gun's shop pad, clicks it, and returns you. Auto buy ammo: when the checked ammo value of any gun is below the threshold, it goes to that gun's ammo pad, clicks it the set number of times, and returns you. It then waits for the value to actually change before buying again, and gives up on a gun if the value never moves. Use the live reading above to pick the right ammo source.", 150)

section("Survival")
local adConn, adAway, adChar, adHome, adSafe, adPlat = nil, false, nil, nil, nil, nil
local adThreshold, adHeight = 35, 1500

local function adReturn(goHome)
    if adPlat then adPlat:Destroy() adPlat = nil end
    local wasAway = adAway
    adAway = false
    if wasAway and goHome and adHome and adChar and adChar.Parent and LP.Character == adChar then
        adChar:PivotTo(adHome)
        local r = adChar:FindFirstChild("HumanoidRootPart")
        if r then r.AssemblyLinearVelocity = Vector3.zero end
    end
end

toggle("Anti-death", function(on)
    if adConn then adConn:Disconnect() adConn = nil end
    adReturn(true)
    if not on then return end
    adConn = RunService.Heartbeat:Connect(function()
        local ch, hum, root = LP.Character, myHum(), myRoot()
        if not ch or not hum or not root then
            adAway = false
            if adPlat then adPlat:Destroy() adPlat = nil end
            return
        end
        if adAway and adChar ~= ch then
            adReturn(false)
            return
        end
        if hum.Health <= 0 then return end

        local pct = hum.Health / math.max(hum.MaxHealth, 1) * 100
        if not adAway then
            if pct < adThreshold then
                adChar = ch
                adHome = ch:GetPivot()
                local base = adHome.Position
                adSafe = CFrame.new(base.X, base.Y + adHeight, base.Z)
                adPlat = Instance.new("Part")
                adPlat.Name = "ScoobisSafePlatform"
                adPlat.Anchored = true
                adPlat.CanCollide = true
                adPlat.Transparency = 0.6
                adPlat.Size = Vector3.new(80, 2, 80)
                adPlat.CFrame = CFrame.new(adSafe.Position - Vector3.new(0, 3.5, 0))
                adPlat.Parent = workspace
                ch:PivotTo(adSafe)
                root.AssemblyLinearVelocity = Vector3.zero
                adAway = true
                notify("Anti-death: moved away", "on")
            end
        else
            if pct > adThreshold then
                adReturn(true)
                notify("Anti-death: back", "off")
            else
                local off = root.Position - adSafe.Position
                if off.Y < -6 or Vector3.new(off.X, 0, off.Z).Magnitude > 30 then
                    ch:PivotTo(adSafe)
                    root.AssemblyLinearVelocity = Vector3.zero
                end
            end
        end
    end)
end)
slider("Anti-death health %", 5, 90, adThreshold, 1, function(v) adThreshold = v end)
slider("Anti-death height (studs)", 200, 5000, adHeight, 100, function(v) adHeight = v end)
note("When your health drops below the set percentage, you're teleported straight up above the map onto a platform only you can see, and held there until your health is back above it. Then you return to where you were.", 80)

section("Auto kill")
do
    local akOn = false
    local akRadius, akTpDelay, akSkip = 8, 0.03, 10
    local akTarget, akChar, akPhase, akSince, akCash0
    local akTool, akAmmo, akAmmoT = nil, 0, 0
    local akHold = {}
    local akSeatHum
    local akMaxSpeed, akKOFirst = 45, true
    local speeds = setmetatable({}, {__mode = "k"})
    local akVel, akLastPos, akLastT, akAim = Vector3.zero, nil, 0, nil
    local akReloadT, akReloads, akPause = 0, 0, 0
    local weaponBan = {}
    local stomped = setmetatable({}, {__mode = "k"})
    local firstSeen = setmetatable({}, {__mode = "k"})
    local akWeapons = {}
    local weaponHolder
    local blacklist = {}
    local lastShot, lastStomp, lastTp = 0, 0, 0
    local heldTool
    local conn
    local STEP = "ScoobisAutoKill"
    _G.__AutoKillWeapons = akWeapons
    _G.__AutoKillHold = akHold

    local function silent() return genv.__ScoobisSilentV2 end

    local function release()
        local st = silent()
        if st then st.Force = nil end
        if heldTool then
            local t = heldTool
            heldTool = nil
            pcall(function() t:Deactivate() end)
        end
    end

    local function modeOf(tool)
        if table.find(akHold, tool.Name) or tool.Name:lower():find("lmg", 1, true) then return "hold" end
        return "pulse"
    end

    local function fire(tool)
        if modeOf(tool) == "hold" then
            if heldTool ~= tool then
                heldTool = tool
                pcall(function() tool:Activate() end)
            end
            return
        end
        if os.clock() - lastShot < 0.1 then return end
        lastShot = os.clock()
        heldTool = tool
        pcall(function() tool:Activate() end)
        task.delay(0.04, function()
            if heldTool == tool and modeOf(tool) == "pulse" then
                heldTool = nil
                pcall(function() tool:Deactivate() end)
            end
        end)
    end

    local function repress(tool)
        pcall(function() tool:Deactivate() end)
        heldTool = tool
        pcall(function() tool:Activate() end)
    end

    local function listed(t)
        if not t:IsA("Tool") then return false end
        if #akWeapons == 0 then return t:FindFirstChild("Ammo") ~= nil end
        return table.find(akWeapons, t.Name) ~= nil
    end

    local function allowed(t)
        return listed(t) and not (weaponBan[t.Name] and weaponBan[t.Name] > os.clock())
    end

    local function protected(ch)
        local now = os.clock()
        if not firstSeen[ch] then firstSeen[ch] = now end
        if now - firstSeen[ch] < 2.5 then return true end
        if ch:FindFirstChildOfClass("ForceField") then return true end
        for _, c in ipairs(ch:GetChildren()) do
            if c.Name:lower() == "forcefield" then return true end
        end
        return false
    end

    local function bodyParts(ch)
        local out = {}
        for _, n in ipairs({"UpperTorso", "LowerTorso", "Torso", "Head", "HumanoidRootPart"}) do
            local part = ch:FindFirstChild(n)
            if part and part:IsA("BasePart") then table.insert(out, part) end
        end
        return out
    end

    local function updateSpeeds()
        local now = os.clock()
        for _, p in ipairs(Players:GetPlayers()) do
            local r = p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local s = speeds[p.Character]
                if s then
                    local dt = now - s.t
                    if dt > 0 then
                        s.v = s.v * 0.6 + ((r.Position - s.pos).Magnitude / dt) * 0.4
                    end
                    s.pos, s.t = r.Position, now
                else
                    speeds[p.Character] = {pos = r.Position, t = now, v = 0}
                end
            end
        end
    end

    local function tooFast(ch)
        local s = speeds[ch]
        return s ~= nil and s.v > akMaxSpeed
    end

    local function pickTarget()
        local me = myRoot()
        if not me then return nil end
        local best, bestD, bestKO, bestKOD
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not allies[p.UserId] and (blacklist[p.UserId] or 0) < os.clock() then
                local ch = p.Character
                local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                if hum and r and hum.Health > 0 and not protected(ch)
                    and not (stomped[ch] and os.clock() - stomped[ch] < 60) then
                    local ko = isKO(ch)
                    if ko or not tooFast(ch) then
                        local d = (r.Position - me.Position).Magnitude
                        if not bestD or d < bestD then best, bestD = p, d end
                        if ko and (not bestKOD or d < bestKOD) then bestKO, bestKOD = p, d end
                    end
                end
            end
        end
        if akKOFirst and bestKO then return bestKO end
        return best
    end

    local function drop(blockSeconds)
        if akTarget and blockSeconds then blacklist[akTarget.UserId] = os.clock() + blockSeconds end
        akTarget, akChar, akPhase = nil, nil, nil
        akLastPos, akVel, akAim = nil, Vector3.zero, nil
        release()
    end

    local function step()
        if not akOn then return end
        local ch, me, hum = LP.Character, myRoot(), myHum()
        if hum then
            if akSeatHum ~= hum then
                akSeatHum = hum
                pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)
            end
            if hum.Sit or hum.SeatPart then
                hum.Sit = false
                if hum.SeatPart then
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                end
            end
        end
        updateSpeeds()
        if not (ch and me and hum) or hum.Health <= 0 or shopBusy or adAway or isKO(ch) then
            release()
            return
        end

        if not ch:FindFirstChildOfClass("Tool") and os.clock() > akPause then
            local bp = LP:FindFirstChild("Backpack")
            if bp then
                for _, t in ipairs(bp:GetChildren()) do
                    if allowed(t) then
                        pcall(function() hum:EquipTool(t) end)
                        akPause = os.clock() + 0.3
                        break
                    end
                end
            end
        end

        if not akTarget then
            akTarget = pickTarget()
            if not akTarget then return end
            akChar, akSince = akTarget.Character, os.clock()
            if isKO(akChar) then
                akPhase, akCash0 = "stomp", cashValue()
            else
                akPhase = "shoot"
            end
            notify("Auto kill: " .. akTarget.DisplayName)
        end

        local tch = akTarget.Character
        local thum = tch and tch:FindFirstChildOfClass("Humanoid")
        local troot = tch and tch:FindFirstChild("HumanoidRootPart")
        if tch ~= akChar or not (thum and troot) or thum.Health <= 0 then
            drop(nil)
            return
        end

        if akPhase == "shoot" and protected(tch) then
            notify("Auto kill: target has spawn protection, skipping")
            drop(nil)
            return
        end

        if akPhase == "shoot" and tooFast(tch) then
            notify("Auto kill: target moving too fast, skipping")
            drop(nil)
            return
        end

        if akPhase == "stomp" and cashValue() > akCash0 then
            notify("Stomp confirmed (+$" .. tostring(cashValue() - akCash0) .. ")")
            stomped[tch] = os.clock()
            drop(nil)
            return
        end

        local ko = isKO(tch)
        if akPhase == "shoot" and ko then
            akPhase, akSince, akCash0 = "stomp", os.clock(), cashValue()
            release()
        elseif akPhase == "stomp" and not ko then
            akPhase, akSince = "shoot", os.clock()
        end

        if akPhase == "shoot" then
            if os.clock() - akSince > akSkip then
                notify("Auto kill: skipped (took too long)")
                drop(10)
                return
            end
            local head = tch:FindFirstChild("Head") or troot
            local now = os.clock()

            local hp = head.Position
            if akLastPos then
                local dt = now - akLastT
                if dt > 0 then
                    local v = (hp - akLastPos) / dt
                    if v.Magnitude > 300 then v = v.Unit * 300 end
                    akVel = akVel:Lerp(v, 0.5)
                end
            end
            akLastPos, akLastT = hp, now
            local lead = math.min(LP:GetNetworkPing(), 0.4) + 0.03
            local offset = akVel * lead
            if offset.Magnitude > 30 then offset = offset.Unit * 30 end
            local aimPos = hp + offset
            akAim = aimPos
            local speed = akVel.Magnitude

            local tool = ch:FindFirstChildOfClass("Tool")
            if tool and not listed(tool) then
                pcall(function() hum:UnequipTools() end)
                tool = nil
            elseif tool and not allowed(tool) then
                local bp = LP:FindFirstChild("Backpack")
                if bp then
                    for _, t in ipairs(bp:GetChildren()) do
                        if allowed(t) then
                            release()
                            pcall(function() hum:EquipTool(t) end)
                            akPause = now + 0.3
                            return
                        end
                    end
                end
            end
            if not tool then
                local bp = LP:FindFirstChild("Backpack")
                if bp then
                    for _, t in ipairs(bp:GetChildren()) do
                        if allowed(t) then
                            pcall(function() hum:EquipTool(t) end)
                            akPause = now + 0.3
                            break
                        end
                    end
                end
                return
            end

            if now - lastTp >= akTpDelay then
                lastTp = now
                local radius = (speed > 25) and math.min(akRadius, 4) or akRadius
                local ang = math.random() * math.pi * 2
                local rad = radius * (0.4 + 0.6 * math.random())
                local h = math.random() * 7 - 2
                local pos = aimPos + Vector3.new(math.cos(ang) * rad, h, math.sin(ang) * rad)
                me.CFrame = CFrame.new(pos, aimPos)
                me.AssemblyLinearVelocity = Vector3.zero
            end
            local st = silent()
            if st then st.Force = {Part = head, Pos = aimPos} end

            if now < akPause then return end
            local ammo = tool:FindFirstChild("Ammo")
            if ammo then
                if tool ~= akTool then
                    akTool, akAmmo, akAmmoT = tool, ammo.Value, now
                elseif ammo.Value ~= akAmmo then
                    akAmmo, akAmmoT = ammo.Value, now
                end
                if ammo.Value <= 0 then
                    release()
                    if now - akReloadT > 3 then
                        akReloadT = now
                        akReloads += 1
                        local ev = mainEvent()
                        if ev then pcall(function() ev:FireServer("Reload", tool) end) end
                        if akReloads >= 3 then
                            akReloads = 0
                            weaponBan[tool.Name] = now + 30
                            notify(tool.Name .. " is out of ammo")
                        end
                    end
                    return
                end
                akReloads = 0
                if now - akAmmoT > 0.7 then
                    akAmmoT = now
                    repress(tool)
                    return
                end
            end
            fire(tool)
        else
            local st = silent()
            if st then st.Force = nil end
            if os.clock() - akSince > akSkip then
                notify("Auto kill: no cash gain from stomp, skipping")
                drop(10)
                return
            end
            local parts = bodyParts(tch)
            local part = parts[(math.floor((os.clock() - akSince) / 1) % #parts) + 1] or troot
            me.CFrame = CFrame.new(part.Position + Vector3.new(0, 3, 0))
            me.AssemblyLinearVelocity = Vector3.zero
            if os.clock() - lastStomp > 0.02 then
                lastStomp = os.clock()
                local ev = mainEvent()
                if ev then pcall(function() ev:FireServer("Stomp") end) end
            end
        end
    end

    local function stop()
        akOn = false
        if conn then conn:Disconnect() conn = nil end
        pcall(function() RunService:UnbindFromRenderStep(STEP) end)
        if akSeatHum then
            local h = akSeatHum
            akSeatHum = nil
            pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end)
        end
        drop(nil)
    end
    _G.__AutoKillStop = stop
    _G.__AutoKillIsOn = function() return akOn end

    toggle("Auto kill", function(on)
        stop()
        if not on then return end
        akOn = true
        blacklist = {}
        weaponBan = {}
        conn = RunService.Heartbeat:Connect(step)
        RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function()
            if not (akOn and akTarget and akPhase == "shoot") then return end
            local c = workspace.CurrentCamera
            if c and akAim then c.CFrame = CFrame.new(c.CFrame.Position, akAim) end
        end)
    end)
    slider("Auto kill teleport radius", 3, 20, akRadius, 1, function(v) akRadius = v end)
    slider("Auto kill teleport delay (s)", 0, 0.5, akTpDelay, 0.01, function(v) akTpDelay = v end)
    slider("Auto kill skip after (s)", 5, 30, akSkip, 1, function(v) akSkip = v end)
    slider("Auto kill max target speed", 20, 300, akMaxSpeed, 5, function(v) akMaxSpeed = v end)
    toggle("Stomp KO'd players first", function(on) akKOFirst = on end).Set(true)

    local function weaponList(addLabel, list, emptyText, notifyText)
        local holder
        local function refresh()
            for _, c in ipairs(holder:GetChildren()) do
                if c:IsA("Frame") then c:Destroy() end
            end
            if #list == 0 then
                local e = new("Frame", {Size = UDim2.new(1,0,0,22), BackgroundTransparency = 1}, holder)
                new("TextLabel", {
                    Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = emptyText,
                    TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
                }, e)
                return
            end
            for _, g in ipairs(list) do
                local row = new("Frame", {Size = UDim2.new(1,0,0,26), BackgroundColor3 = C.PANEL, BorderSizePixel = 0}, holder)
                round(row, 5)
                new("TextLabel", {
                    Size = UDim2.new(1,-40,1,0), Position = UDim2.fromOffset(8,0), BackgroundTransparency = 1,
                    Text = g, TextColor3 = C.TEXT, Font = Enum.Font.Gotham, TextSize = 11,
                    TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
                }, row)
                local x = new("TextButton", {
                    Size = UDim2.fromOffset(22,18), Position = UDim2.new(1,-28,0.5,-9), BackgroundColor3 = C.OFF,
                    Text = "x", TextColor3 = C.TEXT, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false,
                }, row)
                round(x, 4)
                x.MouseButton1Click:Connect(function()
                    local idx = table.find(list, g)
                    if idx then table.remove(list, idx) end
                    refresh()
                end)
            end
        end

        listDropdown(addLabel,
            function()
                local seen, out = {}, {}
                local function scan(container)
                    if not container then return end
                    for _, t in ipairs(container:GetChildren()) do
                        if t:IsA("Tool") and not seen[t.Name] then
                            seen[t.Name] = true
                            table.insert(out, t.Name)
                        end
                    end
                end
                scan(LP:FindFirstChild("Backpack"))
                scan(LP.Character)
                table.sort(out)
                return out
            end,
            function(name, api)
                api.setText(addLabel)
                if not table.find(list, name) then
                    table.insert(list, name)
                    refresh()
                    notify(notifyText .. name)
                end
            end)
        holder = new("Frame", {
            Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
            LayoutOrder = nextOrder(),
        }, content)
        new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, holder)
        refresh()
        return refresh
    end

    local refreshAllowed = weaponList("Add allowed weapon", akWeapons, "No weapons set (uses any gun with Ammo)", "Auto kill may use ")
    local refreshHold = weaponList("Add hold-fire (automatic) weapon", akHold, "None set (anything named LMG is always held)", "Holding fire for ")
    _G.__AutoKillRefresh = function() refreshAllowed() refreshHold() end

    note("Works best in first person. Skips standing players moving faster than the max speed setting until they slow down. With 'Stomp KO'd players first' on, any KO'd, un-stomped player is picked before standing ones (the fastest cash). Your allowed weapon is equipped while idle so the next shot is instant, stomps fire every 0.02 s, and the next target is picked the same frame your cash goes up. Standing targets are shot while you teleport around them with a speed-led aim; automatic guns on the hold-fire list (and anything named LMG) are held down. It never unequips your weapon for missing shots.", 170)
end

section("Stomp hunter")
do
    local on = false
    local speed, idleH, skipT = 6000, 2000, 6
    local conn, nocConn
    local home, idlePos
    local target, tchar, since, cash0, settleUntil = nil, nil, 0, 0, 0
    local blacklist = {}
    local doneStomp = setmetatable({}, {__mode = "k"})
    local hum0

    local function flag(ch, name)
        local be = ch:FindFirstChild("BodyEffects")
        local v = be and be:FindFirstChild(name)
        return v ~= nil and v.Value == true
    end

    local function stompable(ch)
        local hum = ch:FindFirstChildOfClass("Humanoid")
        return hum ~= nil and hum.Health > 0
            and isKO(ch) and not flag(ch, "Dead")
            and not ch:FindFirstChild("GRABBING_CONSTRAINT")
    end

    local function pick(from)
        local best, bestD
        local now = os.clock()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not allies[p.UserId] and (blacklist[p.UserId] or 0) < now then
                local ch = p.Character
                local r = ch and ch:FindFirstChild("HumanoidRootPart")
                if r and stompable(ch) and not (doneStomp[ch] and now - doneStomp[ch] < 90) then
                    local d = (r.Position - from).Magnitude
                    if not bestD or d < bestD then best, bestD = p, d end
                end
            end
        end
        return best
    end

    local function flyTo(root, pos, dt)
        local delta = pos - root.Position
        if delta.Magnitude < 0.05 then
            root.AssemblyLinearVelocity = Vector3.zero
        else
            local v = delta / math.max(dt, 1 / 240)
            if v.Magnitude > speed then v = v.Unit * speed end
            root.AssemblyLinearVelocity = v
        end
        root.AssemblyAngularVelocity = Vector3.zero
    end

    local function bodyParts(ch)
        local out = {}
        for _, n in ipairs({"UpperTorso", "LowerTorso", "Torso", "Head", "HumanoidRootPart"}) do
            local part = ch:FindFirstChild(n)
            if part and part:IsA("BasePart") then table.insert(out, part) end
        end
        return out
    end

    local function step(dt)
        if not on then return end
        local ch, root, hum = LP.Character, myRoot(), myHum()
        if not (ch and root and hum) or hum.Health <= 0 then
            target = nil
            return
        end
        if hum0 ~= hum then
            if hum0 and hum0.Parent then pcall(function() hum0.PlatformStand = false end) end
            hum0 = hum
            home = root.Position
            idlePos = home + Vector3.new(0, idleH, 0)
        end
        if shopBusy or adAway or isKO(ch) or (_G.__AutoKillIsOn and _G.__AutoKillIsOn()) then
            hum.PlatformStand = false
            return
        end
        hum.PlatformStand = true
        local now = os.clock()

        if now < settleUntil then
            cash0 = cashValue()
            root.AssemblyLinearVelocity = Vector3.zero
            return
        end

        if target then
            local tc = target.Character
            if tc ~= tchar or not tc or not stompable(tc) then
                if tc == tchar and tc and (flag(tc, "Dead") or (tc:FindFirstChildOfClass("Humanoid") and tc:FindFirstChildOfClass("Humanoid").Health <= 0)) then
                    doneStomp[tc] = now
                    settleUntil = now + 0.25
                end
                target = nil
            elseif cashValue() > cash0 then
                notify("Stomp confirmed (+$" .. tostring(cashValue() - cash0) .. ")")
                doneStomp[tc] = now
                target = nil
            elseif now - since > skipT then
                notify("Stomp hunter: no cash gain, skipping")
                blacklist[target.UserId] = now + 10
                target = nil
            end
        end
        if now < settleUntil then return end

        if not target then
            target = pick(root.Position)
            if target then
                tchar, since, cash0 = target.Character, now, cashValue()
            end
        end

        if target then
            local parts = bodyParts(tchar)
            local part = parts[(math.floor((now - since) / 0.5) % #parts) + 1]
            if part then
                flyTo(root, part.Position + Vector3.new(0, 3, 0), dt)
            end
            local ev = mainEvent()
            if ev then pcall(function() ev:FireServer("Stomp") end) end
        else
            flyTo(root, idlePos, dt)
        end
    end

    local function stop()
        on = false
        if conn then conn:Disconnect() conn = nil end
        if nocConn then nocConn:Disconnect() nocConn = nil end
        target = nil
        local root, hum = myRoot(), myHum()
        if hum then pcall(function() hum.PlatformStand = false end) end
        if hum0 and hum0.Parent then pcall(function() hum0.PlatformStand = false end) end
        hum0 = nil
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
            if home and (root.Position - home).Magnitude > 50 then
                root.CFrame = CFrame.new(home)
            end
        end
        home = nil
    end
    _G.__StompHunterStop = stop

    toggle("Stomp hunter", function(state)
        stop()
        if not state then return end
        on = true
        blacklist = {}
        conn = RunService.Heartbeat:Connect(step)
        nocConn = RunService.Stepped:Connect(function()
            local ch = LP.Character
            if not ch then return end
            for _, part in ipairs(ch:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = false end
            end
        end)
    end)
    slider("Hunter speed (studs/s)", 500, 20000, speed, 100, function(v) speed = v end)
    slider("Hunter idle height", 500, 5000, idleH, 100, function(v)
        idleH = v
        if home then idlePos = home + Vector3.new(0, idleH, 0) end
    end)
    slider("Hunter skip after (s)", 3, 15, skipT, 1, function(v) skipT = v end)
    note("Waits high above the map. When a KO'd player appears who hasn't been stomped (alive, BodyEffects.Dead not set, not being carried, not an ally, not already stomped by you), it flies onto their ragdoll by setting your velocity each frame (no CFrame teleporting) and fires Stomp every frame until your cash rises. Then it goes straight to the next unstomped KO'd player, or back up to the waiting spot. Pauses while Auto kill, shop trips or Anti-death are active. Turning it off returns you to where you started.", 150)
end

section("Cash dropper")
do
    local on = false
    local amount, delay, burst = 10000, 0, 1
    local dropped, startT = 0, 0
    local readout = note("Dropped: $0", 30)

    local function stop()
        on = false
        _G.__DroppingCash = false
    end
    _G.__CashDropStop = stop

    toggle("Drop all cash", function(state)
        stop()
        if not state then return end
        on = true
        _G.__DroppingCash = true
        dropped, startT = 0, os.clock()
        task.spawn(function()
            local last = cashValue()
            while on do
                local ev = mainEvent()
                local cash = cashValue()
                if cash < last then dropped += last - cash end
                last = cash
                local elapsed = math.max(os.clock() - startT, 0.001)
                readout.Text = string.format("Dropped $%d in %.1fs (about $%d/s). Cash left: $%d",
                    dropped, elapsed, dropped / elapsed, cash)
                if not ev or cash < 100 then
                    notify("Cash dropper: done")
                    stop()
                    break
                end
                for _ = 1, burst do
                    local amt = math.min(amount, cash)
                    if amt < 100 then break end
                    pcall(function() ev:FireServer("DropMoney", tostring(amt)) end)
                end
                task.wait(delay)
            end
        end)
    end)
    slider("Drop amount", 100, 15000, amount, 100, function(v) amount = v end)
    slider("Delay between drops (s)", 0, 3, delay, 0.05, function(v) delay = v end)
    slider("Drops per tick", 1, 10, burst, 1, function(v) burst = v end)
    note("Fires the DropMoney remote repeatedly. Public Da Hood scripts wait about 2.5 s between drops, which looks like a server limit, so I can't promise a shorter delay works: the counter above shows how much cash actually left your wallet. Anyone can pick up what you drop, and Auto collect cash pauses while this runs.", 90)
end

section("Info")
local cashLbl = note("Cash: ...", 18)
task.spawn(function()
    while gui.Parent do
        local df = LP:FindFirstChild("DataFolder")
        local cur = df and df:FindFirstChild("Currency")
        cashLbl.Text = cur and ("Cash: " .. tostring(cur.Value)) or "Cash: n/a"
        task.wait(1)
    end
end)

--// TAB: MOVEMENT
newTab("Movement")
section("Flight")
local flying, flySpeed, bv, bgyro, flyConn = false, 60, nil, nil, nil
local flyToggle
local function stopFly()
    flying = false
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if bv then bv:Destroy() bv = nil end
    if bgyro then bgyro:Destroy() bgyro = nil end
    local h = myHum()
    if h then h.PlatformStand = false end
end
local function startFly()
    local root, hum = myRoot(), myHum()
    if not root or not hum then return end
    flying = true
    hum.PlatformStand = true
    bv = new("BodyVelocity", {MaxForce = Vector3.new(1e9,1e9,1e9), Velocity = Vector3.zero}, root)
    bgyro = new("BodyGyro", {MaxTorque = Vector3.new(1e9,1e9,1e9), P = 9e4, CFrame = root.CFrame}, root)
    flyConn = RunService.RenderStepped:Connect(function()
        local r = myRoot()
        if not r or not bv or not bgyro then return stopFly() end
        local cf = cam().CFrame
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then dir += Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.yAxis end
        bv.Velocity = dir.Magnitude > 0 and dir.Unit * flySpeed or Vector3.zero
        bgyro.CFrame = cf
    end)
end
flyToggle = toggle("Fly", function(on) if on then startFly() else stopFly() end end)
slider("Fly speed", 10, 300, flySpeed, 5, function(v) flySpeed = v end)
note("WASD to move, Space/E up, Shift/Q down.", 18)
LP.CharacterAdded:Connect(function()
    if flying then stopFly() flyToggle.Set(false, true) end
end)

section("Movement")
local noclipConn
toggle("Noclip", function(on)
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if on then
        noclipConn = RunService.Stepped:Connect(function()
            local ch = LP.Character
            if ch then
                for _, p in ipairs(ch:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end
            end
        end)
    end
end)

local ijOn = false
toggle("Infinite jump", function(on) ijOn = on end)
UIS.JumpRequest:Connect(function()
    local h = myHum()
    if ijOn and h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
end)

section("Character")
slider("Walk speed", 0, 200, 16, 1, function(v)
    local h = myHum()
    if h then h.WalkSpeed = v end
end)
slider("Jump power", 0, 300, 50, 5, function(v)
    local h = myHum()
    if h then h.UseJumpPower = true h.JumpPower = v end
end)

--// TAB: COMBAT
newTab("Combat")
local Settings = {
    Aim = false, ShowFOV = false, FOV = 150, Smooth = 0.35,
    Part = "Head", TeamCheck = false, WallCheck = false, SkipDowned = true,
    Silent = false, ShowSilentFOV = false, SilentFOV = 120, Prediction = 0.135,
    AutoPred = true, PingScale = 1, DistMs = 20,
    Box = false, Skeleton = false,
    Trigger = false, TrigDelay = 0.05, TrigClick = false,
}
local hasDrawing = pcall(function() Drawing.new("Line"):Remove() end)

local fovCircle, silentCircle
if hasDrawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1
    fovCircle.NumSides = 64
    fovCircle.Filled = false
    fovCircle.Color = C.ACCENT
    fovCircle.Visible = false

    silentCircle = Drawing.new("Circle")
    silentCircle.Thickness = 1
    silentCircle.NumSides = 64
    silentCircle.Filled = false
    silentCircle.Color = Color3.fromRGB(255, 90, 90)
    silentCircle.Visible = false
end

-- Silent aim state (shared so re-executing doesn't stack hooks)
local state = genv.__ScoobisSilentV2 or {}
genv.__ScoobisSilentV2 = state
state.Enabled = false
state.Target = nil
state.AimPos = nil
state.Prediction = Settings.Prediction
state.Mouse = Mouse

local hookOK = false
if not state.Hooked then
    hookOK = pcall(function()
        local old
        old = hookmetamethod(game, "__index", newcclosure(function(self, key)
            if state.Enabled and state.Target and self == state.Mouse
                and (key == "Hit" or key == "Target")
                and not (checkcaller and checkcaller()) then
                local t = state.Target
                if key == "Target" then return t end
                return CFrame.new(state.AimPos or t.Position)
            end
            return old(self, key)
        end))
        state.Hooked = true
    end)
else
    hookOK = true
end

section("Aimlock")
toggle("Aimlock (hold RMB)", function(on) Settings.Aim = on end)
toggle("Show aimlock FOV", function(on) Settings.ShowFOV = on end)
toggle("Team check", function(on) Settings.TeamCheck = on end)
toggle("Wall check", function(on) Settings.WallCheck = on end)
local skipToggle = toggle("Skip KO'd / grabbed", function(on) Settings.SkipDowned = on end)
skipToggle.Set(true)
local partBtn = button("Target part: Head", function(b)
    Settings.Part = (Settings.Part == "Head") and "HumanoidRootPart" or "Head"
    b.Text = "Target part: " .. (Settings.Part == "Head" and "Head" or "Body")
end)
slider("FOV radius", 20, 800, Settings.FOV, 5, function(v) Settings.FOV = v end)
slider("Smoothness", 0.05, 1, Settings.Smooth, 0.05, function(v) Settings.Smooth = v end)

section("Triggerbot")
toggle("Triggerbot (hold RMB)", function(on) Settings.Trigger = on end)
slider("Trigger delay (s)", 0, 0.5, Settings.TrigDelay, 0.01, function(v) Settings.TrigDelay = v end)
local trigBtn
trigBtn = button("Fire method: mouse click", function(b)
    Settings.TrigClick = not Settings.TrigClick
    b.Text = "Fire method: " .. (Settings.TrigClick and "mouse click" or "tool activate")
end)
note("Fires only while RMB is held and your crosshair is on a living enemy. Allies, KO'd players (if 'Skip KO'd' is on), team mates (if team check is on) and anything behind a wall are ignored.", 56)

section("Silent aim")
local silentToggle
silentToggle = toggle("Silent aim", function(on)
    if on and not hookOK then
        silentToggle.Set(false, true)
        return notify("Executor lacks hookmetamethod")
    end
    Settings.Silent = on
    state.Enabled = on
end)
toggle("Show silent FOV", function(on) Settings.ShowSilentFOV = on end)
slider("Silent FOV radius", 20, 800, Settings.SilentFOV, 5, function(v) Settings.SilentFOV = v end)
note("Shots go to the closest enemy inside the circle. Uses the target part, team and wall checks above. Allies are skipped.", 42)

section("Auto prediction")
toggle("Auto prediction", function(on) Settings.AutoPred = on end).Set(true)
slider("Ping scale", 0, 2, Settings.PingScale, 0.05, function(v) Settings.PingScale = v end)
slider("Distance (ms per 100 studs)", 0, 100, Settings.DistMs, 1, function(v) Settings.DistMs = v end)
slider("Manual prediction (auto off)", 0, 0.3, Settings.Prediction, 0.005, function(v)
    Settings.Prediction = v
    state.Prediction = v
end)
local pingLbl = note("Ping: ...", 18)
note("Predicts where the target will be: lead time = your ping x ping scale + extra time for distance, applied to the target's measured velocity. Applies to both aimlock and silent aim. When this is off, both use the manual prediction slider (seconds of lead) instead.", 80)

--// TAB: VISUALS
newTab("Visuals")
section("ESP")
if not hasDrawing then
    local n = note("Your executor doesn't support the Drawing library, so ESP is unavailable.", 30)
    n.TextColor3 = Color3.fromRGB(255,120,120)
end
toggle("Box ESP", function(on) Settings.Box = on end)
toggle("Skeleton ESP", function(on) Settings.Skeleton = on end)
section("Color legend")
note("Green: enemy visible\nRed: enemy behind wall\nWhite: ally visible\nBlue: ally behind wall", 64)

--// TAB: KEYBINDS
newTab("Keybinds")
local binds = {}
local pickedFeature, pickedKey

local function keyName(k)
    if k == Enum.UserInputType.MouseButton3 then return "Middle Mouse" end
    return k.Name
end

section("Add keybind")
listDropdown("Select feature",
    function()
        local t = {}
        for _, n in ipairs(featureOrder) do table.insert(t, n) end
        return t
    end,
    function(name, api)
        pickedFeature = name
        api.setText(name)
    end)

local keyBtn
keyBtn = button("Key: click to set", function(b)
    waitingForKey = true
    b.Text = "Press a key... (Esc cancels)"
end)

local bindsHolder
local function refreshBinds()
    for _, c in ipairs(bindsHolder:GetChildren()) do
        if c:IsA("Frame") then c:Destroy() end
    end
    local names = {}
    for n in pairs(binds) do table.insert(names, n) end
    table.sort(names)
    if #names == 0 then
        local e = new("Frame", {Size = UDim2.new(1,0,0,22), BackgroundTransparency = 1}, bindsHolder)
        new("TextLabel", {
            Size = UDim2.fromScale(1,1), BackgroundTransparency = 1, Text = "No keybinds yet",
            TextColor3 = C.MUTED, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        }, e)
        return
    end
    for _, n in ipairs(names) do
        local row = new("Frame", {Size = UDim2.new(1,0,0,26), BackgroundColor3 = C.PANEL, BorderSizePixel = 0}, bindsHolder)
        round(row, 5)
        new("TextLabel", {
            Size = UDim2.new(1,-40,1,0), Position = UDim2.fromOffset(8,0), BackgroundTransparency = 1,
            Text = n .. "   [" .. keyName(binds[n]) .. "]", TextColor3 = C.TEXT, Font = Enum.Font.Gotham,
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        local x = new("TextButton", {
            Size = UDim2.fromOffset(22,18), Position = UDim2.new(1,-28,0.5,-9), BackgroundColor3 = C.OFF,
            Text = "x", TextColor3 = C.TEXT, Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false,
        }, row)
        round(x, 4)
        x.MouseButton1Click:Connect(function()
            binds[n] = nil
            refreshBinds()
            notify("Removed keybind")
        end)
    end
end

button("Bind key", function()
    if not pickedFeature then return notify("Select a feature first") end
    if not pickedKey then return notify("Set a key first") end
    binds[pickedFeature] = pickedKey
    refreshBinds()
    notify(pickedFeature .. " -> " .. keyName(pickedKey))
end)

section("Active keybinds")
bindsHolder = new("Frame", {
    Size = UDim2.new(1,0,0,0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
    LayoutOrder = nextOrder(),
}, content)
new("UIListLayout", {Padding = UDim.new(0,4), SortOrder = Enum.SortOrder.LayoutOrder}, bindsHolder)
refreshBinds()

UIS.InputBegan:Connect(function(i, gp)
    if waitingForKey then
        if i.UserInputType == Enum.UserInputType.Keyboard then
            waitingForKey = false
            if i.KeyCode == Enum.KeyCode.Escape then
                keyBtn.Text = pickedKey and ("Key: " .. keyName(pickedKey)) or "Key: click to set"
            else
                pickedKey = i.KeyCode
                keyBtn.Text = "Key: " .. keyName(pickedKey)
            end
        elseif i.UserInputType == Enum.UserInputType.MouseButton3 then
            waitingForKey = false
            pickedKey = Enum.UserInputType.MouseButton3
            keyBtn.Text = "Key: " .. keyName(pickedKey)
        end
        return
    end
    if gp then return end
    for name, key in pairs(binds) do
        if i.KeyCode == key or i.UserInputType == key then
            local f = features[name]
            if f then
                f.Toggle()
                if f.Get then
                    local on = f.Get()
                    notify(name .. ": " .. (on and "ON" or "OFF"), on and "on" or "off")
                else
                    notify(name)
                end
            end
        end
    end
end)

--// TAB: CONFIGS
newTab("Configs")
local CONFIG_DIR = "ScoobisMenu"
local AUTOLOAD_FILE = CONFIG_DIR .. "/autoload.txt"

local function fsOK()
    return type(writefile) == "function" and type(readfile) == "function"
        and type(isfolder) == "function" and type(makefolder) == "function"
        and type(listfiles) == "function"
end
local function ensureDir()
    if not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
end
local function cleanName(s)
    s = tostring(s or "")
    s = s:gsub("[^%w_%- ]", "")
    s = s:gsub("^%s+", "")
    s = s:gsub("%s+$", "")
    return s
end
local function listConfigs()
    local out = {}
    if not fsOK() then return out end
    pcall(function()
        ensureDir()
        for _, path in ipairs(listfiles(CONFIG_DIR)) do
            local n = path:match("([^/\\]+)%.json$")
            if n then table.insert(out, n) end
        end
    end)
    table.sort(out)
    return out
end
local function encodeKey(k)
    return (k.EnumType == Enum.KeyCode and "KeyCode:" or "UserInputType:") .. k.Name
end
local function decodeKey(str)
    local kind, name = tostring(str):match("^(%w+):(.+)$")
    if kind ~= "KeyCode" and kind ~= "UserInputType" then return nil end
    local ok, v = pcall(function() return Enum[kind][name] end)
    return ok and v or nil
end

local function collectConfig()
    local data = {version = 1, toggles = {}, sliders = {}, binds = {}, part = Settings.Part}
    for name, f in pairs(features) do
        if f.Set and f.Get then data.toggles[name] = f.Get() end
    end
    for name, s in pairs(sliders) do data.sliders[name] = s.Get() end
    for name, key in pairs(binds) do data.binds[name] = encodeKey(key) end
    data.guns = {}
    for _, g in ipairs(trackedGuns) do table.insert(data.guns, g) end
    data.akWeapons = {}
    for _, g in ipairs(_G.__AutoKillWeapons or {}) do table.insert(data.akWeapons, g) end
    data.akHold = {}
    for _, g in ipairs(_G.__AutoKillHold or {}) do table.insert(data.akHold, g) end
    return data
end

local function applyConfig(data)
    if type(data.sliders) == "table" then
        for name, v in pairs(data.sliders) do
            local s = sliders[name]
            if s and type(v) == "number" then pcall(s.Set, v) end
        end
    end
    if type(data.toggles) == "table" then
        for name, v in pairs(data.toggles) do
            local f = features[name]
            if f and f.Set then pcall(f.Set, v == true) end
        end
    end
    if data.part == "Head" or data.part == "HumanoidRootPart" then
        Settings.Part = data.part
        partBtn.Text = "Target part: " .. (Settings.Part == "Head" and "Head" or "Body")
    end
    if type(data.guns) == "table" then
        for i = #trackedGuns, 1, -1 do table.remove(trackedGuns, i) end
        for _, g in ipairs(data.guns) do
            if type(g) == "string" then table.insert(trackedGuns, g) end
        end
        refreshGunRows()
    end
    if type(data.akWeapons) == "table" and _G.__AutoKillWeapons then
        local w = _G.__AutoKillWeapons
        for i = #w, 1, -1 do table.remove(w, i) end
        for _, g in ipairs(data.akWeapons) do
            if type(g) == "string" then table.insert(w, g) end
        end
        if _G.__AutoKillRefresh then _G.__AutoKillRefresh() end
    end
    if type(data.akHold) == "table" and _G.__AutoKillHold then
        local w = _G.__AutoKillHold
        for i = #w, 1, -1 do table.remove(w, i) end
        for _, g in ipairs(data.akHold) do
            if type(g) == "string" then table.insert(w, g) end
        end
        if _G.__AutoKillRefresh then _G.__AutoKillRefresh() end
    end
    if type(data.binds) == "table" then
        for k in pairs(binds) do binds[k] = nil end
        for name, str in pairs(data.binds) do
            local key = decodeKey(str)
            if key and features[name] then binds[name] = key end
        end
        refreshBinds()
    end
end

local selectedCfg
local cfgDrop

local function saveConfig(name)
    if not fsOK() then return notify("Executor has no file support") end
    local ok, err = pcall(function()
        ensureDir()
        writefile(CONFIG_DIR .. "/" .. name .. ".json", HttpService:JSONEncode(collectConfig()))
    end)
    if ok then
        selectedCfg = name
        cfgDrop.setText(name)
        notify("Saved config: " .. name)
    else
        notify("Save failed")
    end
end

local function loadConfig(name, quiet)
    if not fsOK() then return notify("Executor has no file support") end
    local ok, raw = pcall(readfile, CONFIG_DIR .. "/" .. name .. ".json")
    if not ok or not raw then return notify("Config not found") end
    local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok2 or type(data) ~= "table" then return notify("Bad config file") end
    applyConfig(data)
    if not quiet then notify("Loaded config: " .. name) end
end

section("Save")
if not fsOK() then
    local n = note("Your executor doesn't expose file functions, so configs can't be saved.", 30)
    n.TextColor3 = Color3.fromRGB(255,120,120)
end
local nameBox = textInput("Config name", "default")
button("Save config", function()
    local name = cleanName(nameBox.Text)
    if name == "" then return notify("Enter a config name") end
    saveConfig(name)
end)

section("Load")
cfgDrop = listDropdown("Select config", listConfigs, function(name, api)
    selectedCfg = name
    api.setText(name)
end)
button("Load selected config", function()
    if not selectedCfg then return notify("Select a config first") end
    loadConfig(selectedCfg)
end)
button("Delete selected config", function()
    if not selectedCfg then return notify("Select a config first") end
    if type(delfile) ~= "function" then return notify("Executor can't delete files") end
    pcall(delfile, CONFIG_DIR .. "/" .. selectedCfg .. ".json")
    notify("Deleted: " .. selectedCfg)
    selectedCfg = nil
    cfgDrop.setText("Select config")
end)

section("Autoload")
button("Autoload selected on execute", function()
    if not selectedCfg then return notify("Select a config first") end
    if not fsOK() then return notify("Executor has no file support") end
    pcall(function() ensureDir() writefile(AUTOLOAD_FILE, selectedCfg) end)
    notify("Autoload: " .. selectedCfg)
end)
button("Clear autoload", function()
    if type(delfile) == "function" then pcall(delfile, AUTOLOAD_FILE) end
    notify("Autoload cleared")
end)

--// TAB: MISC
newTab("Misc")
local unloadMenu
section("Utility")
local afkConn
toggle("Anti-AFK", function(on)
    if afkConn then afkConn:Disconnect() afkConn = nil end
    if on then
        afkConn = LP.Idled:Connect(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.zero)
        end)
    end
end)
button("Rejoin server", function()
    game:GetService("TeleportService"):Teleport(game.PlaceId, LP)
end)

section("HUD")
local hudToggle = toggle("Show HUD", function(on) hud.Visible = on end, {noHud = true})
hudToggle.Set(true)
toggle("HUD: only show enabled", function(on)
    hudOnlyEnabled = on
    hudRefresh()
end, {noHud = true})

section("Menu")
button("Unload menu", function() unloadMenu() end)

--// Targeting / ESP logic
local function isEnemy(p)
    if allies[p.UserId] then return false end
    if not Settings.TeamCheck then return true end
    if p.Team == nil or LP.Team == nil then return true end
    return p.Team ~= LP.Team
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function visible(part, char)
    rayParams.FilterDescendantsInstances = {LP.Character}
    local origin = cam().CFrame.Position
    local res = workspace:Raycast(origin, part.Position - origin, rayParams)
    return (not res) or res.Instance:IsDescendantOf(char)
end

--// Auto prediction
local Stats = game:GetService("Stats")
local pingMs, lastPing = 50, 0
local velData = {}

local function updatePing()
    if os.clock() - lastPing < 0.5 then return end
    lastPing = os.clock()
    pcall(function() pingMs = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    pingLbl.Text = string.format("Ping: %d ms", pingMs)
end

local function trackVelocity()
    updatePing()
    local now = os.clock()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if r then
                local d = velData[p]
                if d and d.root == r then
                    local dt = now - d.t
                    if dt > 0 then
                        local raw = (r.Position - d.pos) / dt
                        if raw.Magnitude > 120 then
                            d.vel = Vector3.zero
                        else
                            d.vel = d.vel:Lerp(raw, 1 - math.exp(-dt * 25))
                        end
                        d.pos, d.t = r.Position, now
                    end
                else
                    velData[p] = {root = r, pos = r.Position, t = now, vel = Vector3.zero}
                end
            else
                velData[p] = nil
            end
        end
    end
end
local velConn = RunService.Heartbeat:Connect(trackVelocity)
Players.PlayerRemoving:Connect(function(p) velData[p] = nil end)

local function predictedPos(part)
    local pos = part.Position
    local char = part.Parent
    local plr = char and Players:GetPlayerFromCharacter(char)
    local d = plr and velData[plr]
    if not d then return pos end

    local vel = d.vel
    local hum = char:FindFirstChildOfClass("Humanoid")
    local airborne = hum and hum.FloorMaterial == Enum.Material.Air
    if not airborne then vel = Vector3.new(vel.X, 0, vel.Z) end

    local dist = (pos - cam().CFrame.Position).Magnitude
    local t = (pingMs / 1000) * Settings.PingScale + (Settings.DistMs / 1000) * (dist / 100)
    t = math.clamp(t, 0, 0.5)

    local out = pos + vel * t
    if airborne then
        out = out - Vector3.new(0, 0.5 * workspace.Gravity * t * t, 0)
    end
    return out
end

local function aimPoint(part)
    if Settings.AutoPred then return predictedPos(part) end
    local plr = part.Parent and Players:GetPlayerFromCharacter(part.Parent)
    local d = plr and velData[plr]
    local vel = d and d.vel or Vector3.zero
    return part.Position + vel * Settings.Prediction
end

local function isDowned(char)
    local be = char:FindFirstChild("BodyEffects")
    local ko = be and be:FindFirstChild("K.O")
    if ko and ko.Value then return true end
    return char:FindFirstChild("GRABBING_CONSTRAINT") ~= nil
end

local function getTarget(fov)
    local mouse = UIS:GetMouseLocation()
    local best, bestDist = nil, fov
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and isEnemy(p) then
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local part = char and char:FindFirstChild(Settings.Part)
            if hum and hum.Health > 0 and part and not (Settings.SkipDowned and isDowned(char)) then
                local pos, onScreen = cam():WorldToViewportPoint(part.Position)
                if onScreen then
                    local d = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
                    if d < bestDist and (not Settings.WallCheck or visible(part, char)) then
                        best, bestDist = part, d
                    end
                end
            end
        end
    end
    return best
end

local R15 = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
local R6 = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}

local C_ENEMY_VIS  = Color3.fromRGB(0, 255, 70)
local C_ENEMY_WALL = Color3.fromRGB(255, 40, 40)
local C_ALLY_VIS   = Color3.fromRGB(255, 255, 255)
local C_ALLY_WALL  = Color3.fromRGB(60, 120, 255)

local esp = {}

local function makeESP(p)
    local o = {box = Drawing.new("Square"), lines = {}}
    o.box.Thickness = 1
    o.box.Filled = false
    o.box.Visible = false
    for i = 1, #R15 do
        local l = Drawing.new("Line")
        l.Thickness = 1
        l.Visible = false
        o.lines[i] = l
    end
    esp[p] = o
    return o
end

local function removeESP(p)
    local o = esp[p]
    if not o then return end
    pcall(function() o.box:Remove() end)
    for _, l in ipairs(o.lines) do pcall(function() l:Remove() end) end
    esp[p] = nil
end

local function hideESP(o)
    o.box.Visible = false
    for _, l in ipairs(o.lines) do l.Visible = false end
end

Players.PlayerRemoving:Connect(removeESP)

local function w2s(pos)
    local v, on = cam():WorldToViewportPoint(pos)
    return Vector2.new(v.X, v.Y), on, v.Z
end

--// Triggerbot
do
    local lastShot = 0
    local heldTool
    local pressed = false
    local m1p = mouse1press or mouse1down
    local m1r = mouse1release or mouse1up
    Settings.TrigClick = m1p ~= nil and m1r ~= nil
    local tparams = RaycastParams.new()
    tparams.FilterType = Enum.RaycastFilterType.Exclude

    local function release()
        if pressed then
            pressed = false
            if m1r then pcall(m1r) end
        end
        if heldTool then
            local t = heldTool
            heldTool = nil
            pcall(function() t:Deactivate() end)
        end
    end

    local function aimedTool()
        if not Settings.Trigger then return nil end
        if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then return nil end
        if UIS:GetFocusedTextBox() then return nil end
        local c = workspace.CurrentCamera
        local ch = LP.Character
        local tool = ch and ch:FindFirstChildOfClass("Tool")
        if not (c and tool) then return nil end
        local m = UIS:GetMouseLocation()
        local ray = c:ViewportPointToRay(m.X, m.Y)
        tparams.FilterDescendantsInstances = {ch}
        local res = workspace:Raycast(ray.Origin, ray.Direction * 1000, tparams)
        if not res then return nil end
        local model = res.Instance:FindFirstAncestorOfClass("Model")
        local p = model and Players:GetPlayerFromCharacter(model)
        if not p or p == LP or not isEnemy(p) then return nil end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then return nil end
        if Settings.SkipDowned then
            local be = model:FindFirstChild("BodyEffects")
            local ko = be and be:FindFirstChild("K.O")
            if ko and ko.Value == true then return nil end
        end
        return tool
    end

    Settings.TrigRelease = release
    Settings.TrigConn = RunService.Heartbeat:Connect(function()
        local tool = aimedTool()
        if not tool then
            release()
            return
        end
        if os.clock() - lastShot < Settings.TrigDelay then return end
        lastShot = os.clock()
        if Settings.TrigClick and m1p and m1r then
            pcall(m1p)
            pressed = true
            task.delay(0.03, function()
                if pressed then release() end
            end)
        else
            heldTool = tool
            pcall(function() tool:Activate() end)
            task.defer(release)
        end
    end)
end

--// Aimlock: runs right after the camera script so it keeps the mouse lock
local AIM_STEP = "ScoobisAimlock"
pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
local lastBehavior = UIS.MouseBehavior
RunService:BindToRenderStep(AIM_STEP, Enum.RenderPriority.Camera.Value + 1, function()
    local c = cam()
    if not c then return end
    local rmb = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    if not (Settings.Aim and rmb) then
        lastBehavior = UIS.MouseBehavior
        return
    end
    if lastBehavior == Enum.MouseBehavior.LockCenter then
        UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
    end
    local t = getTarget(Settings.FOV)
    if t then
        local aimAt = aimPoint(t)
        local goal = CFrame.new(c.CFrame.Position, aimAt)
        c.CFrame = c.CFrame:Lerp(goal, Settings.Smooth)
    end
end)

--// Main render loop (circles, silent aim target, ESP)
local loop = RunService.RenderStepped:Connect(function()
    local c = cam()
    if not c then return end
    local mousePos = UIS:GetMouseLocation()

    if fovCircle then
        fovCircle.Visible = Settings.Aim and Settings.ShowFOV
        fovCircle.Radius = Settings.FOV
        fovCircle.Position = mousePos
    end
    if silentCircle then
        silentCircle.Visible = Settings.Silent and Settings.ShowSilentFOV
        silentCircle.Radius = Settings.SilentFOV
        silentCircle.Position = mousePos
    end

    local force = state.Force
    state.Enabled = Settings.Silent or force ~= nil
    if force then
        state.Target = force.Part
        state.AimPos = force.Pos
    elseif Settings.Silent then
        local t = getTarget(Settings.SilentFOV)
        state.Target = t
        if t then state.AimPos = aimPoint(t) end
    else
        state.Target = nil
    end

    if not hasDrawing then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local o = esp[p] or makeESP(p)
            local char = p.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if (Settings.Box or Settings.Skeleton) and hum and hum.Health > 0 and root then
                local _, onScreen, depth = w2s(root.Position)
                if onScreen and depth > 0 then
                    local isAlly = allies[p.UserId] == true
                    local vis = visible(root, char)
                    local color
                    if isAlly then
                        color = vis and C_ALLY_VIS or C_ALLY_WALL
                    else
                        color = vis and C_ENEMY_VIS or C_ENEMY_WALL
                    end

                    if Settings.Box then
                        local top = w2s(root.Position + Vector3.new(0, 2.8, 0))
                        local bot = w2s(root.Position - Vector3.new(0, 3.2, 0))
                        local h = math.abs(bot.Y - top.Y)
                        local w = h / 1.8
                        o.box.Size = Vector2.new(w, h)
                        o.box.Position = Vector2.new(top.X - w/2, top.Y)
                        o.box.Color = color
                        o.box.Visible = true
                    else
                        o.box.Visible = false
                    end

                    if Settings.Skeleton then
                        local joints = char:FindFirstChild("UpperTorso") and R15 or R6
                        for i, l in ipairs(o.lines) do
                            local pair = joints[i]
                            if pair then
                                local a, b = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
                                if a and b then
                                    local pa, onA = w2s(a.Position)
                                    local pb, onB = w2s(b.Position)
                                    l.From, l.To = pa, pb
                                    l.Color = color
                                    l.Visible = onA and onB
                                else
                                    l.Visible = false
                                end
                            else
                                l.Visible = false
                            end
                        end
                    else
                        for _, l in ipairs(o.lines) do l.Visible = false end
                    end
                else
                    hideESP(o)
                end
            else
                hideESP(o)
            end
        end
    end
end)

_G.__ExtraCleanup = function()
    loop:Disconnect()
    if Settings.TrigConn then Settings.TrigConn:Disconnect() end
    if Settings.TrigRelease then Settings.TrigRelease() end
    if velConn then velConn:Disconnect() end
    pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
    state.Enabled = false
    state.Target = nil
    state.Force = nil
    if fovCircle then pcall(function() fovCircle:Remove() end) end
    if silentCircle then pcall(function() silentCircle:Remove() end) end
    for p in pairs(esp) do removeESP(p) end
end

--// Unload
unloadMenu = function()
    if _G.__ExtraCleanup then _G.__ExtraCleanup() end
    stopFly() stopSpectate()
    stompOn = false
    reloadOn = false
    armorOn = false
    cashOn = false
    gunBuyOn = false
    ammoBuyOn = false
    if _G.__AutoKillStop then _G.__AutoKillStop() end
    if _G.__StompHunterStop then _G.__StompHunterStop() end
    if _G.__CashDropStop then _G.__CashDropStop() end
    if adConn then adConn:Disconnect() end
    adReturn(true)
    if noSlowConn then noSlowConn:Disconnect() end
    if antiGrabConn then antiGrabConn:Disconnect() end
    if antiStompConn then antiStompConn:Disconnect() end
    if tpwalkConn then tpwalkConn:Disconnect() end
    if noclipConn then noclipConn:Disconnect() end
    if afkConn then afkConn:Disconnect() end
    gui:Destroy()
    overlay:Destroy()
end
closeBtn.MouseButton1Click:Connect(unloadMenu)

selectTab("Players")
notify("Loaded - Insert to hide/show")
if not mainEvent() then notify("Da Hood remotes not found - some features may not work") end

-- Autoload config (if one is set)
task.defer(function()
    if type(isfile) == "function" and type(readfile) == "function" and fsOK() then
        local ok, has = pcall(isfile, AUTOLOAD_FILE)
        if ok and has then
            local ok2, name = pcall(readfile, AUTOLOAD_FILE)
            if ok2 and name and name ~= "" then
                selectedCfg = name
                cfgDrop.setText(name)
                loadConfig(name, true)
                notify("Autoloaded: " .. name)
            end
        end
    end
end)
