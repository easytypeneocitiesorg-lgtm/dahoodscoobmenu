--// Da Hood Scoobis Menu - tabbed UI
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
    BG      = Color3.fromRGB(18, 18, 24),
    SIDE    = Color3.fromRGB(23, 23, 31),
    PANEL   = Color3.fromRGB(32, 32, 43),
    HOVER   = Color3.fromRGB(42, 42, 56),
    ACCENT  = Color3.fromRGB(88, 120, 255),
    TEXT    = Color3.fromRGB(235, 235, 242),
    MUTED   = Color3.fromRGB(150, 152, 170),
    OFF     = Color3.fromRGB(60, 60, 78),
    GREEN   = Color3.fromRGB(80, 220, 120),
    RED     = Color3.fromRGB(235, 85, 85),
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

--// Feature / slider registries
local features, featureOrder = {}, {}
local sliders = {}
local function registerFeature(name, toggleFn, getFn, setFn)
    if not features[name] then table.insert(featureOrder, name) end
    features[name] = {Toggle = toggleFn, Get = getFn, Set = setFn}
end
local waitingForKey = false

--// Overlay (HUD + toasts) - stays visible even when the menu is hidden
local overlay = new("ScreenGui", {
    Name = "UtilMenuHUD", ResetOnSpawn = false, DisplayOrder
