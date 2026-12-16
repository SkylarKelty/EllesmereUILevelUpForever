if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local EUI = EllesmereUI
local key = addon .. "_Report"
local names = { standard="Standard", compact="Compact", minimal="Minimal", trainer="Trainer" }
local order = { "standard", "compact", "minimal", "trainer" }
local defaults = {
    scale=100, opacity=100, tint=true, accent="eui", color={.47,.89,.67}, font="soft",
    seconds=12, pause=true, countdown=true, pinned=false,
    time=true, health=true, mana=true, strength=true, agility=true, stamina=true,
    intellect=true, spirit=true, talents=true,
    spells=true, upcoming=true, prices=true, perPage=4,
}
local presets = {
    standard={},
    compact={ scale=90, seconds=8, spells=false, strength=false, agility=false,
        stamina=false, intellect=false, spirit=false },
    minimal={ scale=85, seconds=5, opacity=80, tint=false, countdown=false,
        health=false, mana=false, strength=false, agility=false, stamina=false,
        intellect=false, spirit=false, talents=false, time=false, spells=false },
    trainer={ pinned=true, perPage=6, accent="class", health=false, mana=false,
        strength=false, agility=false, stamina=false, intellect=false, spirit=false },
}

local function selected()
    local id = LevelUpEUIDB.preset
    return presets[id] and id or "standard"
end

-- Only the appearance and contents belong to a preset. Keep visibility,
-- combat behaviour and Unlock Mode placement shared across presets.
function ns.Option(name)
    if name == "enabled" or name == "combat" then return LevelUpEUIDB[name] ~= false end
    local id = selected()
    local edits = LevelUpEUIDB.layouts[id]
    if edits and edits[name] ~= nil then return edits[name] end
    if presets[id][name] ~= nil then return presets[id][name] end
    return defaults[name]
end

local function update(name, value)
    if name == "enabled" or name == "combat" then
        LevelUpEUIDB[name] = value
    elseif name == "preset" then
        LevelUpEUIDB.preset = value
    else
        local id, layouts = selected(), LevelUpEUIDB.layouts
        layouts[id] = layouts[id] or {}
        layouts[id][name] = value
    end
    ns.RefreshCard(name == "preset" or name == "pinned")
    if name == "preset" or name == "spells" or name == "accent" then EUI:RefreshPage() end
end

local function resetPreset()
    LevelUpEUIDB.layouts[selected()] = nil
    ns.RefreshCard(true)
    EUI:RefreshPage()
end

local function place()
    local p = LevelUpEUIDB.position
    local frame = ns.Anchor
    frame:ClearAllPoints()
    if p then frame:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
    else frame:SetPoint("TOP", UIParent, "TOP", 0, -54) end
end

local function control(name, label, kind, hint, disabled)
    return {
        type=kind, text=label, tooltip=hint, disabled=disabled,
        getValue=name == "preset" and selected or function() return ns.Option(name) end,
        setValue=function(value) update(name, value) end,
    }
end

local function setting(name, label, hint, disabled)
    return control(name, label, "toggle", hint, disabled)
end

local function slider(name, label, min, max, step, hint)
    local cfg = control(name, label, "slider", hint)
    cfg.min, cfg.max, cfg.step = min, max, step
    return cfg
end

local function choice(name, label, values, keys, hint, disabled)
    local cfg = control(name, label, "dropdown", hint, disabled)
    cfg.values, cfg.order = values, keys
    return cfg
end

local function fontChoice()
    local values, keys = EUI.BuildFontDropdownData()
    values.soft = {text="Soft Fira Sans"}
    table.insert(keys, 1, "soft")
    return choice("font", "Report font", values, keys, "Use the original soft text, the global font or another EllesmereUI font.")
end

local function noSpells() return not ns.Option("spells") end

local function replayButton(index)
    local record = LevelUpEUICharacter.history[index]
    if not record then return EUI.BlankRowCfg() end
    local name = "Level " .. record.level
    if record.elapsed then name = name .. "   ·   " .. ns.Duration(record.elapsed) end
    return {type="labeledButton", text=name, buttonText="Replay", onClick=function() ns.Replay(index) end}
end

local function buildPage(page, parent, y)
    local W = EUI.Widgets
    local function section(label)
        local _, h = W:SectionHeader(parent, label, y)
        y = y-h
    end
    local function row(left, right)
        local _, h = W:DualRow(parent, y, left, right)
        y = y-h
    end
    if page == "History" then
        local n = #LevelUpEUICharacter.history
        section("Recent levels on this character")
        if n == 0 then
            row({type="label", text="No levels recorded yet"}, {type="button", text="Preview", onClick=ns.Preview})
        end
        for i=1,n,2 do row(replayButton(i), replayButton(i+1)) end
        return math.abs(y)
    end
    section("Level report")
    row(choice("preset", "Preset", names, order, "Each preset remembers its own changes. Switch at any time."),
        {type="button", text="Preview", onClick=ns.Preview})
    if page == "Details" then
        section("Time and gains")
        row(setting("time", "Show time to level", "Show recorded time when available."),
            setting("talents", "Talent points"))
        row(setting("health", "Health"), setting("mana", "Mana"))
        row(setting("strength", "Strength"), setting("agility", "Agility"))
        row(setting("stamina", "Stamina"), setting("intellect", "Intellect"))
        row(setting("spirit", "Spirit"), {type="label", text="Only positive gains appear."})
        section("Training")
        row(setting("spells", "Trainer spells"),
            setting("upcoming", "Include next spell level", "Include the next group of spells from your spellbook.", noSpells))
        row(setting("prices", "Show trainer prices", "Uses prices recorded on your visits to a trainer.", noSpells),
            choice("perPage", "Spells per page", {[2]="2",[4]="4",[6]="6",[8]="8"}, {2,4,6,8}, nil, noSpells))
        return math.abs(y)
    end
    row({type="button", text="Reset this preset", onClick=resetPreset},
        {type="button", text="Replay last level", onClick=function() ns.Replay() end,
            disabled=function() return not LevelUpEUICharacter.history[1] end,
            disabledTooltip="Reach a level to save your first report."})
    section("Appearance")
    row(slider("scale", "Report size (%)", 70, 150, 5),
        slider("opacity", "Background (%)", 20, 100, 5, "Adjust the panel behind the text."))
    row(fontChoice(), setting("tint", "Tint header"))
    row(choice("accent", "Accent", {eui="EllesmereUI", class="Class colour", custom="Custom"},
            {"eui","class","custom"}),
        {type="colorpicker", text="Custom accent",
            disabled=function() return ns.Option("accent") ~= "custom" end,
            getValue=function() return unpack(ns.Option("color")) end,
            setValue=function(r,g,b) update("color", {r,g,b}) end})
    section("Timing")
    row(slider("seconds", "Duration (seconds)", 3, 60, 1, "The timer starts when an unpinned report appears."),
        setting("pinned", "Start pinned", "Keep the report open until you unpin or close it."))
    row(setting("pause", "Pause on hover"), setting("countdown", "Show countdown bar"))
    section("All presets")
    row(setting("enabled", "Show when leveling", "Your last ten reports remain available in History."),
        setting("combat", "Wait until combat ends"))
    return math.abs(y)
end

local function registerMover(module)
    function ns.HistoryChanged()
        if not module then return end
        EUI:InvalidateModulePageCache(module)
        if EUI:GetActiveModule() == module then EUI:RefreshPage(true) end
    end
    EUI:RegisterUnlockElements({ EUI.MakeUnlockElement({
        key=key, label="Level Up", group="Leveling", order=1,
        getFrame=function() return ns.Anchor end,
        getSize=function() return ns.Anchor:GetSize() end,
        savePos=function(_, point, relPoint, x, y)
            LevelUpEUIDB.position={point=point, relPoint=relPoint, x=x, y=y}
            place()
        end,
        clearPos=function()
            LevelUpEUIDB.position=nil
            place()
        end,
        loadPos=function() return LevelUpEUIDB.position end,
        applyPos=place, noInitHook=true,
        elementOptions={module=module, page="Display"},
    }) }, addon)
    function ns.MoverResized()
        if EUI.NotifyElementResized then EUI.NotifyElementResized(key) end
    end
end

function ns.Setup()
    -- Carry forward the original flat display settings on the first login.
    if not LevelUpEUIDB.layouts then
        local standard = {}
        for name in pairs(defaults) do
            standard[name], LevelUpEUIDB[name] = LevelUpEUIDB[name], nil
        end
        LevelUpEUIDB.layouts = {standard=standard}
    end
    place()
    ns.RefreshCard()
    ns.RegisterUtility({
        key="Report", title="Level Up", pages={"Display", "Details", "History"}, buildPage=buildPage,
        description="Each preset saves your edits. Preview changes here, choose what appears in Details and move the report in Unlock Mode.",
        onReset=function()
            LevelUpEUIDB={layouts={}}
            place()
            ns.RefreshCard(true)
            EUI:RefreshPage()
        end,
    }, registerMover)
end

SLASH_LEVELUPEUI1 = "/euilu"
SLASH_LEVELUPEUI2 = "/euilevelup"
SlashCmdList.LEVELUPEUI = function(input)
    local command = input:lower():match("^%s*(%S+)")
    if command == "test" or command == "preview" then ns.Preview()
    elseif command == "replay" then ns.Replay()
    else
        local pages = {history="History", details="Details"}
        EUI.OpenPlugin(ns.utilityID, "Report", pages[command] or "Display")
    end
end
