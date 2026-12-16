if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local EUI = EllesmereUI
local WIDTH = 448
local anchor = CreateFrame("Frame", nil, UIParent)
anchor:SetSize(WIDTH, 208)
ns.Anchor = anchor

local card, shell, skin, entry, mode, pinned, elapsed, page, perPage
local limit, pause, countdown
local fields, stats, rows, spells, fonts = {}, {}, {}, {}, {}
local statNames = { "Health", "Mana", "Str", "Agi", "Stam", "Int", "Spirit", "Talent" }
local statKeys = { "health", "mana", "strength", "agility", "stamina", "intellect", "spirit", "talents" }
local fontDir = "Interface\\AddOns\\EllesmereUI\\media\\fonts\\"
local function applyFonts()
    local name, path = ns.Option("font")
    if name == "__global" then path = EUI.GetFontPath()
    elseif name ~= "soft" then path = EUI.ResolveFontName(name) end
    for fs, size in pairs(fonts) do
        local face = path or fontDir .. (size >= 30 and "FiraSans Light.ttf" or "FiraSans Medium.ttf")
        EUI.SetFontFamily(fs, face, size, "", false)
    end
end

local function text(parent, size, align)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fonts[fs] = size
    fs:SetTextColor(.91,.93,.96)
    fs:SetJustifyH(align or "LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function line(parent, height)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetColorTexture(1, 1, 1, .12)
    texture:SetHeight(height)
    return texture
end

local function button(label, width, callback)
    local b = CreateFrame("Button", nil, card)
    b:SetSize(width, 22)
    local _, _, caption = EUI.MakeStyledButton(b, label, 12, EUI.WB_COLOURS, callback, true)
    b.caption = caption
    return b
end

local function recolor()
    if not card then return end
    local r,g,b = EUI.GetAccentColor()
    local source = ns.Option("accent")
    if source == "custom" then
        r,g,b = unpack(ns.Option("color"))
    elseif source == "class" then
        local _, token = UnitClass("player")
        local color = EUI.GetRawClassColor(token)
        if color then r,g,b = color.r, color.g, color.b end
    end
    fields.level:SetTextColor(r,g,b)
    fields.heading:SetTextColor(r,g,b)
    fields.progress:SetColorTexture(r,g,b,.9)
    fields.divider:SetColorTexture(r,g,b,.45)
    EUI.Gradient.Solid(fields.tint, "HORIZONTAL", r,g,b,.17, r,g,b,0)
end

local function spellRow()
    local row = CreateFrame("Frame", nil, card)
    row:SetSize(204, 36)
    row:EnableMouse(true)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(30, 30)
    row.icon:SetPoint("LEFT")
    row.icon:SetTexCoord(.07, .93, .07, .93)
    row.title = text(row, 13)
    row.title:SetPoint("TOPLEFT", 39, -3)
    row.title:SetWidth(163)
    row.info = text(row, 11)
    row.info:SetTextColor(.72,.76,.81)
    row.info:SetPoint("BOTTOMLEFT", 39, 3)
    row.info:SetWidth(163)
    row:SetScript("OnEnter", function(self)
        if not self.id then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(self.id)
        GameTooltip:Show()
    end)
    local function leave(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    row:SetScript("OnLeave", leave)
    row:SetScript("OnHide", leave)
    return row
end

local function showPage()
    for n, row in ipairs(rows) do
        local spell = n <= perPage and spells[perPage*(page-1) + n]
        if spell then
            local id = spell.id
            row.id = id
            row.icon:SetTexture(id and C_Spell.GetSpellTexture(id) or 134400)
            row.title:SetText(id and (C_Spell.GetSpellName(id) or ("Spell " .. id)) or "Example spell")
            local rank = id and EUI.PlainString(C_Spell.GetSpellSubtext(id))
            local price = id and LevelUpEUICharacter.prices[id] or spell.samplePrice
            local info = "Lv " .. spell.level
            if rank then info = info .. "  " .. rank end
            if price and ns.Option("prices") then info = info .. "  " .. C_CurrencyInfo.GetCoinTextureString(price) end
            row.info:SetText(info)
            row:Show()
        else
            row:Hide()
        end
    end
    local total = math.ceil(#spells/perPage)
    fields.pages:SetText(total > 1 and (page .. " / " .. total) or "")
end

local function turn(step)
    if #spells <= perPage then return end
    page = (page - 1 + step) % math.ceil(#spells/perPage) + 1
    elapsed = 0
    showPage()
end

local function tick(self, dt)
    if pause and self:IsMouseOver() then elapsed = math.min(elapsed, limit-1)
    else elapsed = elapsed+dt end
    local left = limit - elapsed
    if left <= 0 then self:Hide() return end
    self:SetAlpha(math.min(1, left / .4))
    if countdown then fields.progress:SetWidth(math.max(1, WIDTH * left / limit)) end
end

local function restartTimer()
    elapsed = 0
    limit, pause, countdown = ns.Option("seconds"), ns.Option("pause"), ns.Option("countdown")
    card:SetAlpha(1)
    fields.pin.caption:SetText(pinned and "Unpin" or "Pin")
    fields.progress:SetShown(countdown and not pinned)
    fields.progress:SetWidth(WIDTH)
    card:SetScript("OnUpdate", not pinned and tick or nil)
end

local function build()
    card = CreateFrame("Frame", nil, anchor)
    card:Hide()
    card:SetFrameStrata("FULLSCREEN_DIALOG")
    card:SetFrameLevel(4)
    card:SetSize(WIDTH, 208)
    card:SetPoint("TOP", anchor)
    card:SetClampedToScreen(true)
    card:EnableMouse(true)
    shell = CreateFrame("Frame", nil, card)
    shell:SetAllPoints()
    shell:SetFrameLevel(card:GetFrameLevel()-1)
    if skin then
        skin.Shell(shell, {noTopBar=true})
    else
        local bg = shell:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(.045,.052,.065,.97)
        EUI.PP.CreateBorder(shell, 1,1,1,.22)
    end
    local f = fields
    f.tint = card:CreateTexture(nil, "BACKGROUND")
    f.tint:SetPoint("TOPLEFT", 1, -1)
    f.tint:SetSize(WIDTH-2, 63)
    f.level = text(card, 40, "CENTER")
    f.level:SetPoint("TOPLEFT", 5, -8)
    f.level:SetSize(68, 48)
    f.divider = line(card, 36)
    f.divider:SetWidth(1)
    f.divider:SetPoint("TOPLEFT", 77, -14)
    f.heading = text(card, 11)
    f.heading:SetWidth(151)
    f.heading:SetPoint("TOPLEFT", 94, -14)
    f.character = text(card, 18)
    f.character:SetPoint("TOPLEFT", 94, -30)
    f.character:SetWidth(151)
    f.time = text(card, 14, "RIGHT")
    f.time:SetPoint("TOPRIGHT", -110, -30)
    f.clock = text(card, 10, "RIGHT")
    f.clock:SetPoint("TOPRIGHT", -110, -15)
    f.clock:SetTextColor(.7,.74,.78)
    f.pin = button("Pin", 52, function()
        pinned = not pinned
        restartTimer()
    end)
    f.pin:SetPoint("TOPRIGHT", -44, -21)
    local close = button("×", 24, function() card:Hide() end)
    close:SetPoint("TOPRIGHT", -14, -21)
    for i = 1, 8 do stats[i] = text(card, 13, "CENTER") end
    f.rule = line(card, 1)
    f.rule:SetWidth(WIDTH-32)
    f.training = text(card, 11)
    f.training:SetTextColor(.75,.79,.84)
    f.prev = button("<", 23, function() turn(-1) end)
    f.next = button(">", 23, function() turn(1) end)
    f.pages = text(card, 11, "CENTER")
    f.pages:SetPoint("RIGHT", f.next, "LEFT", -8, 0)
    f.progress = line(card, 2)
    f.progress:SetPoint("BOTTOMLEFT")
    EUI.RegAccent({type="callback", fn=recolor})
end

local function position(region, x, y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
end

local function gainHeight(n)
    return n > 0 and math.ceil(n/4)*21 + 12 or 0
end

local function trainerHeight(n)
    return n > 0 and 39 + math.ceil(n/2)*40 or 0
end

-- Scale only the child. Unlock Mode expects the mover's dimensions and
-- saved offsets to stay in the same coordinate system as UIParent.
local function resize(height)
    local scale = ns.Option("scale") / 100
    if card then card:SetScale(scale) end
    local w,h = WIDTH*scale, height*scale
    if anchor:GetWidth() ~= w or anchor:GetHeight() ~= h then
        anchor:SetSize(w,h)
        if ns.MoverResized then ns.MoverResized() end
    end
end

local function layout()
    local f = fields
    shell:SetAlpha(ns.Option("opacity") / 100)
    f.tint:SetShown(ns.Option("tint"))
    recolor()
    local title = entry.level == 60 and "MAX LEVEL" or "LEVEL UP"
    if entry.level > entry.from+1 then title = title .. "   " .. entry.from .. " - " .. entry.level end
    f.heading:SetText(mode and (title .. "   /   " .. mode:upper()) or title)
    f.level:SetText(entry.level)
    f.character:SetText(EUI.WithSurname(UnitName("player")))
    local duration = ns.Option("time") and ns.Duration(entry.elapsed)
    f.character:SetWidth(duration and 151 or 232)
    f.clock:SetText(duration and "TIME TO LEVEL" or "")
    f.time:SetText(duration or "")
    local n, y = 0, 64
    for i, value in ipairs(entry.gains) do
        if value > 0 and ns.Option(statKeys[i]) then
            n = n+1
            local label = i == 8 and value > 1 and "Talents" or statNames[i]
            stats[n]:SetText("|cff78e3aa+" .. value .. "|r  |cffd1d6dc" .. label .. "|r")
        end
    end
    for i, fs in ipairs(stats) do
        fs:SetShown(i <= n)
        if i <= n then
            local row = math.floor((i-1)/4)
            local width = (WIDTH-24)/math.min(4, n-row*4)
            fs:SetWidth(width)
            position(fs, 12 + ((i-1)%4)*width, y+10+row*21)
        end
    end
    y = y + gainHeight(n)
    spells, page, perPage = {}, 1, ns.Option("perPage")
    local available = 0
    if ns.Option("spells") then
        for _, spell in ipairs(entry.spells) do
            if spell.level <= entry.level then available = available+1 end
            if spell.level <= entry.level or ns.Option("upcoming") then spells[#spells+1] = spell end
        end
    end
    local visible = math.min(#spells, perPage)
    while #rows < visible do rows[#rows+1] = spellRow() end
    local pages = #spells > perPage
    f.rule:SetShown(#spells>0)
    f.prev:SetShown(pages)
    f.next:SetShown(pages)
    f.training:SetShown(#spells>0)
    if #spells>0 then
        position(f.rule, 16, y)
        local header = "TRAINER   " .. available .. " available"
        if available < #spells then header = header .. "   ·   Next at level " .. spells[#spells].level end
        f.training:SetText(header)
        position(f.training, 16, y+11)
        position(f.prev, WIDTH-103, y+5)
        position(f.next, WIDTH-39, y+5)
        for i, row in ipairs(rows) do position(row, 16+((i-1)%2)*214, y+31+math.floor((i-1)/2)*40) end
        y = y + trainerHeight(visible)
    end
    applyFonts()
    showPage()
    card:SetHeight(y+4)
    resize(y+4)
    restartTimer()
end

function ns.Show(record, context)
    if not card then build() end
    entry, mode, pinned = record, context, ns.Option("pinned")
    layout()
    card:Show()
end

function ns.RefreshCard(resetPin)
    if card and card:IsShown() then
        if resetPin then pinned = ns.Option("pinned") end
        layout()
    else
        local n = 0
        for _, key in ipairs(statKeys) do if ns.Option(key) then n = n+1 end end
        resize(68 + gainHeight(n) + trainerHeight(ns.Option("spells") and ns.Option("perPage") or 0))
    end
end

EUI.RegisterSkin(addon, function(S) skin = S end)
