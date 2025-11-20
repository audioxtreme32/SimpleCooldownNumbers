-- ================================
-- SimpleCooldownNumbers 
-- Turtle WoW / Vanilla 1.12
-- ================================

local SCN = {}

-- Configuración por defecto
SCNConfig = SCNConfig or {}
SCNConfig.fontSize = SCNConfig.fontSize or 18
SCNConfig.minDuration = SCNConfig.minDuration or 0
SCNConfig.useScale = SCNConfig.useScale or true
SCNConfig.pulseEnabled = SCNConfig.pulseEnabled or true
SCNConfig.colors = SCNConfig.colors or {
    long     = {1,1,1},
    medium   = {1,0.82,0},
    short    = {1,0.5,0},
    critical = {1,0.1,0.1}
}

-- Función de colores
local function GetColor(remain)
    if remain > 60 then
        return unpack(SCNConfig.colors.long)
    elseif remain > 10 then
        return unpack(SCNConfig.colors.medium)
    elseif remain > 5 then
        return unpack(SCNConfig.colors.short)
    else
        return unpack(SCNConfig.colors.critical)
    end
end

-- Crear texto sobre cooldown
local function CreateCooldownText(cooldown)
    if cooldown.textFrame then return cooldown.textFrame end

    local parent = cooldown:GetParent()
    if not parent or not parent.GetName or not parent:GetName() then
    	return -- evita concatenar nil
    end

    local name = parent:GetName()
    local icon = _G[name.."Icon"] or _G[name.."IconTexture"]

    -- algunos frames no tienen icono (buffs, GCD, etc.)
    if not icon or not icon.GetTexture then
    	return
    end

    local textFrame = CreateFrame("Frame", nil, parent)
    textFrame:SetAllPoints(parent)
    textFrame:SetFrameLevel(parent:GetFrameLevel() + 2)

    textFrame.text = textFrame:CreateFontString(nil, "OVERLAY")
    textFrame.text:SetPoint("CENTER", textFrame, "CENTER", 0, 1)
    textFrame.text:SetFont("Fonts\\FRIZQT__.TTF", SCNConfig.fontSize, "OUTLINE")

    textFrame.icon = icon
    textFrame.start = 0
    textFrame.duration = 0
    textFrame.timeToNextUpdate = 0
    textFrame.pulseEnabled = SCNConfig.pulseEnabled
    textFrame:Hide()

    -- OnUpdate seguro
    textFrame:SetScript("OnUpdate", function()
        local elapsed = arg1 or 0
        local startTime = tonumber(this.start) or 0
        local duration  = tonumber(this.duration) or 0

        if duration <= SCNConfig.minDuration then
            this:Hide()
            return
        end

        if not this.icon or not this.text then return end

        this.timeToNextUpdate = (this.timeToNextUpdate or 0) - elapsed
        if this.timeToNextUpdate > 0 then return end

        local remain = duration - (GetTime() - startTime)
        if remain <= 0 or not this.icon:IsVisible() then
            this:Hide()
            return
        end

        local time = math.floor(remain + 0.5)
        this.text:SetText(tostring(time))

        local r,g,b = GetColor(remain)
        this.text:SetTextColor(r,g,b)

        local scale = 1
        if this.pulseEnabled and remain <= 5 then
            scale = 1 + 0.2 * math.sin(GetTime()*10)
        end
        if this.text.SetScale then
            this.text:SetScale(scale)
        end

        this.timeToNextUpdate = 0.1
    end)

    -- Escala inicial protegida
    if textFrame.SetScale then
        if SCNConfig.useScale and parent and parent.GetEffectiveScale then
            local success, scale = pcall(parent.GetEffectiveScale, parent)
            textFrame:SetScale(success and scale or 1)
        else
            textFrame:SetScale(1)
        end
    end

    cooldown.textFrame = textFrame
    return textFrame
end

-- Hook CooldownFrame_SetTimer
local oCooldownFrame_SetTimer = CooldownFrame_SetTimer
CooldownFrame_SetTimer = function(cooldown, start, duration, enable)
    oCooldownFrame_SetTimer(cooldown, start, duration, enable)
    if start and duration and start > 0 and duration >= SCNConfig.minDuration and enable > 0 then
        local textFrame = CreateCooldownText(cooldown)
        if textFrame then
            textFrame.start = start
            textFrame.duration = duration
            textFrame.timeToNextUpdate = 0
            textFrame:Show()
        end
    elseif cooldown.textFrame then
        cooldown.textFrame:Hide()
    end
end

-- Registrar cooldowns ActionButtons 1-36
local function RegisterActionButtonCooldowns()
    for i=1,36 do
        local btn = _G["ActionButton"..i]
        if btn and btn.cooldown and not btn.cooldown.registered then
            btn.cooldown.registered = true
        end
    end
end

-- Evento inicial
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
    RegisterActionButtonCooldowns()
end)

-- ================================
-- SimpleCooldownNumbers – PANEL GUI COMPLETO
-- ================================

-- Crear panel estilo Blizzard
local panel = CreateFrame("Frame", "SCNOptions", UIParent)
panel:Hide()

panel:SetWidth(400)
panel:SetHeight(500)
panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)

panel:SetMovable(true)
panel:EnableMouse(true)
panel:SetFrameStrata("DIALOG")

panel:SetBackdrop({
    bgFile = "Interface/DialogFrame/UI-DialogBox-Background",
    edgeFile = "Interface/DialogFrame/UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 }
})

-- Permitir cerrar con ESC
table.insert(UISpecialFrames, "SCNOptions")

-------------------------------------------------------
-- BARRA DE TÍTULO ESTILO BLIZZARD (movible)
-------------------------------------------------------
local titleBar = CreateFrame("Frame", nil, panel)
titleBar:SetHeight(32)
titleBar:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -8)
titleBar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -8)

local titleTexture = titleBar:CreateTexture(nil, "ARTWORK")
titleTexture:SetAllPoints()
titleTexture:SetTexture("Interface/DialogFrame/UI-DialogBox-Header")

local headerText = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
headerText:SetPoint("TOP", titleBar, "TOP", 0, -7)
headerText:SetText("SimpleCooldownNumbers - Opciones")

titleBar:EnableMouse(true)
titleBar:SetScript("OnMouseDown", function()
    panel:StartMoving()
end)
titleBar:SetScript("OnMouseUp", function()
    panel:StopMovingOrSizing()
end)

-------------------------------------------------------
-- BOTÓN DE CERRAR ESTILO BLIZZARD
-------------------------------------------------------
local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -5, -5)

-------------------------------------------------------
-- ESPACIO DE OPCIONES
-------------------------------------------------------
local subTitle = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
subTitle:SetPoint("TOPLEFT", 25, -60)
subTitle:SetText("Opciones del AddOn:")

-- =======================
-- SLIDERS
-- =======================
-- Tamaño de fuente
local fontSizeSlider = CreateFrame("Slider", "SCN_FontSizeSlider", panel, "OptionsSliderTemplate")
fontSizeSlider:SetWidth(220)
fontSizeSlider:SetHeight(17)
fontSizeSlider:SetPoint("TOPLEFT", subTitle, "BOTTOMLEFT", 0, -25)
fontSizeSlider:SetMinMaxValues(8, 40)
fontSizeSlider:SetValueStep(1)
-- fontSizeSlider:SetObeyStepOnDrag(true)

SCN_FontSizeSliderLow:SetText("8")
SCN_FontSizeSliderHigh:SetText("40")
SCN_FontSizeSliderText:SetText("Tamaño de fuente")
fontSizeSlider:SetValue(SCNConfig.fontSize)

fontSizeSlider:SetScript("OnValueChanged", function(self, value)
    SCNConfig.fontSize = value
end)

-- Tiempo mínimo para mostrar
local minDurationSlider = CreateFrame("Slider", "SCN_MinDurationSlider", panel, "OptionsSliderTemplate")
minDurationSlider:SetWidth(220)
minDurationSlider:SetHeight(17)
minDurationSlider:SetPoint("TOPLEFT", fontSizeSlider, "BOTTOMLEFT", 0, -40)
minDurationSlider:SetMinMaxValues(0, 20)
minDurationSlider:SetValueStep(1)

SCN_MinDurationSliderLow:SetText("0s")
SCN_MinDurationSliderHigh:SetText("20s")
SCN_MinDurationSliderText:SetText("Duración mínima")
minDurationSlider:SetValue(SCNConfig.minDuration)

minDurationSlider:SetScript("OnValueChanged", function(self, value)
    SCNConfig.minDuration = value
end)

-- =======================
-- CHECKBOXES
-- =======================
-- Usar escala del icono
local scaleCheck = CreateFrame("CheckButton", "SCN_UseScaleCheck", panel, "UICheckButtonTemplate")
scaleCheck:SetPoint("TOPLEFT", minDurationSlider, "BOTTOMLEFT", 0, -25)
SCN_UseScaleCheckText:SetText("Usar escala del icono")
scaleCheck:SetChecked(SCNConfig.useScale)
scaleCheck:SetScript("OnClick", function(self)
    SCNConfig.useScale = self:GetChecked()
end)

-- Activar pulso en cooldown crítico
local pulseCheck = CreateFrame("CheckButton", "SCN_PulseCheck", panel, "UICheckButtonTemplate")
pulseCheck:SetPoint("TOPLEFT", scaleCheck, "BOTTOMLEFT", 0, -10)
SCN_PulseCheckText:SetText("Activar pulso en cooldown crítico")
pulseCheck:SetChecked(SCNConfig.pulseEnabled)
pulseCheck:SetScript("OnClick", function(self)
    SCNConfig.pulseEnabled = self:GetChecked()
end)

-- =======================
-- COLOR PICKERS
-- =======================
local function CreateColorPicker(parent, title, defaultColor, onChanged)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(18)
    btn:SetHeight(18)

    btn.tex = btn:CreateTexture(nil, "BACKGROUND")
    btn.tex:SetAllPoints()
    btn.tex:SetTexture(unpack(defaultColor))

    btn.label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.label:SetPoint("LEFT", btn, "RIGHT", 5, 0)
    btn.label:SetText(title)

    btn:SetScript("OnClick", function()
        local r,g,b = unpack(defaultColor)
        ColorPickerFrame:SetColorRGB(r,g,b)
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.func = function()
            local nr,ng,nb = ColorPickerFrame:GetColorRGB()
            btn.tex:SetTexture(nr,ng,nb)
            onChanged(nr,ng,nb)
        end
        ShowUIPanel(ColorPickerFrame)
    end)

    return btn
end

local colorTitle = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
colorTitle:SetPoint("TOPLEFT", pulseCheck, "BOTTOMLEFT", 0, -20)
colorTitle:SetText("Colores según tiempo restante:")

local cpLong = CreateColorPicker(panel, "Largo (+60s)", SCNConfig.colors.long,
function(r,g,b) SCNConfig.colors.long = {r,g,b} end)
cpLong:SetPoint("TOPLEFT", colorTitle, "BOTTOMLEFT", 0, -10)

local cpMed = CreateColorPicker(panel, "Medio (10-60s)", SCNConfig.colors.medium,
function(r,g,b) SCNConfig.colors.medium = {r,g,b} end)
cpMed:SetPoint("TOPLEFT", cpLong, "BOTTOMLEFT", 0, -8)

local cpShort = CreateColorPicker(panel, "Corto (5-10s)", SCNConfig.colors.short,
function(r,g,b) SCNConfig.colors.short = {r,g,b} end)
cpShort:SetPoint("TOPLEFT", cpMed, "BOTTOMLEFT", 0, -8)

local cpCrit = CreateColorPicker(panel, "Crítico (<5s)", SCNConfig.colors.critical,
function(r,g,b) SCNConfig.colors.critical = {r,g,b} end)
cpCrit:SetPoint("TOPLEFT", cpShort, "BOTTOMLEFT", 0, -8)

-- =======================
-- BOTÓN RESTAURAR VALORES POR DEFECTO
-- =======================
local resetBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
resetBtn:SetWidth(160)
resetBtn:SetHeight(25)
resetBtn:SetPoint("TOPLEFT", cpCrit, "BOTTOMLEFT", 0, -25)
resetBtn:SetText("Por defecto")

resetBtn:SetScript("OnClick", function()
    -- Reset SCNConfig
    SCNConfig.fontSize = 18
    SCNConfig.minDuration = 0
    SCNConfig.useScale = true
    SCNConfig.pulseEnabled = true
    SCNConfig.colors = {
        long     = {1,1,1},
        medium   = {1,0.82,0},
        short    = {1,0.5,0},
        critical = {1,0.1,0.1}
    }

    -- Actualizar sliders y checkboxes
    fontSizeSlider:SetValue(SCNConfig.fontSize)
    minDurationSlider:SetValue(SCNConfig.minDuration)
    scaleCheck:SetChecked(SCNConfig.useScale)
    pulseCheck:SetChecked(SCNConfig.pulseEnabled)

    -- Actualizar colores visualmente
    cpLong.tex:SetTexture(unpack(SCNConfig.colors.long))
    cpMed.tex:SetTexture(unpack(SCNConfig.colors.medium))
    cpShort.tex:SetTexture(unpack(SCNConfig.colors.short))
    cpCrit.tex:SetTexture(unpack(SCNConfig.colors.critical))
end)

-- =======================
-- COMANDO /scn
-- =======================
SLASH_SCN1 = "/scn"
SlashCmdList["SCN"] = function()
    if panel:IsShown() then
        HideUIPanel(panel)
    else
        ShowUIPanel(panel)
    end
end

