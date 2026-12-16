if EUI_CLIENT_BLOCKED then return end
local addon, ns = ...
local EUI = EllesmereUI

local function number(value)
    if not issecretvalue(value) and type(value) == "number" and value > 0 and value < math.huge then
        return math.floor(value + .5)
    end
    return 0
end

function ns.Duration(seconds)
    if not seconds then return end
    seconds = math.floor(seconds)
    local minutes = math.floor(seconds / 60)
    if minutes >= 60 then return string.format("%dh %02dm", math.floor(minutes / 60), minutes % 60) end
    return string.format("%dm %02ds", minutes, seconds % 60)
end

-- Remember prices actually seen at trainers. Never change their filters.
local atTrainer, queued, scanned
local function readPrices()
    queued = false
    if not atTrainer or scanned or not (GetNumTrainerServices and GetTrainerServiceInfo and GetTrainerServiceCost
        and C_TooltipInfo and C_TooltipInfo.GetTrainerService) then return end
    if C_Trainer and C_Trainer.GetTrainerType and C_Trainer.GetTrainerType() ~= 0 then return end
    if IsTradeskillTrainer and IsTradeskillTrainer() then return end
    local count = GetNumTrainerServices() or 0
    if count == 0 then return end
    scanned = true
    local prices = LevelUpEUICharacter.prices
    for i = 1, count do
        local _, status = GetTrainerServiceInfo(i)
        if status == "available" or status == "unavailable" then
            local tip = C_TooltipInfo.GetTrainerService(i)
            local id = tip and tip.type == Enum.TooltipDataType.Spell and (tip.spellID or tip.id)
            local cost = number(GetTrainerServiceCost(i))
            if number(id) > 0 and cost > 0 then prices[id] = cost end
        end
    end
end

-- Read the player's own book after the level event has settled. Include
-- every rank in a multi-level gain and the next group of future spells.
local function trainerList(from, level)
    local book, bank = C_SpellBook, Enum.SpellBookSpellBank.Player
    local list, seen, nextLevel = {}, {}, nil
    if not book or not book.GetSpellBookItemLevelLearned then return list end
    for line = 1, book.GetNumSpellBookSkillLines() or 0 do
        local section = book.GetSpellBookSkillLineInfo(line)
        if section and not section.shouldHide and not section.offSpecID then
            for slot = section.itemIndexOffset + 1, section.itemIndexOffset + section.numSpellBookItems do
                if book.GetSpellBookItemType(slot, bank) == Enum.SpellBookItemType.FutureSpell then
                    local required = number(book.GetSpellBookItemLevelLearned(slot, bank))
                    if required > from then
                        local info = book.GetSpellBookItemInfo(slot, bank)
                        local id = info and (info.spellID or info.actionID)
                        if number(id) > 0 and not seen[id] and not info.isOffSpec then
                            seen[id] = true
                            if required > level and (not nextLevel or required < nextLevel) then nextLevel = required end
                            list[#list+1] = { id=id, level=required }
                        end
                    end
                end
            end
        end
    end
    local result = {}
    for _, spell in ipairs(list) do
        if spell.level <= level or spell.level == nextLevel then result[#result+1] = spell end
    end
    table.sort(result, function(a, b)
        if a.level == b.level then return a.id < b.id end
        return a.level < b.level
    end)
    return result
end

local function spellsFor(from, level)
    -- A book can be temporarily unavailable during a spec switch.
    local ok, list = pcall(trainerList, from, level)
    return ok and list or {}
end

function ns.Preview()
    local level = math.min(60, number(UnitLevel("player")) + 1)
    local sample = { from=level-1, level=level, elapsed=1934, gains={24, 16, 1, 2, 2, 1, 1, 1} }
    sample.spells = spellsFor(sample.from, level)
    if #sample.spells == 0 then
        sample.spells[1] = { level=level, samplePrice=1200 }
        if level < 60 then sample.spells[2] = { level=level+1, samplePrice=2500 } end
    end
    ns.Show(sample, "Preview")
end

function ns.Replay(index)
    local entry = LevelUpEUICharacter.history[index or 1]
    if entry then ns.Show(entry, "Replay")
    else print("Level Up: No recorded levels yet. Try /euilu test.") end
end

local pending, revision, current, started
local function deliver()
    if not pending or (ns.Option("combat") and InCombatLockdown()) then return end
    local entry = pending
    pending = nil
    entry.spells = spellsFor(entry.from, entry.level)
    local history = LevelUpEUICharacter.history
    table.insert(history, 1, entry)
    if #history > 10 then table.remove(history) end
    if ns.HistoryChanged then ns.HistoryChanged() end
    if ns.Option("enabled") then ns.Show(entry) end
end

local function schedule()
    revision = (revision or 0) + 1
    local token = revision
    C_Timer.After(.8, function()
        if token == revision then deliver() end
    end)
end

-- The event is ahead of UnitLevel. Its gains also exclude changes from
-- equipment, shapeshifts and temporary buffs during the same fight.
local function levelled(level, health, mana, talents, _, str, agi, sta, int, spi)
    level = number(level)
    if level < 2 or (current and level <= current) then return end
    local now = GetTime()
    if not pending then
        pending = { from=current or level-1, gains={}, elapsed=started and math.max(0, now-started) }
    elseif pending.elapsed then
        pending.elapsed = pending.elapsed + math.max(0, now-started)
    end
    pending.level = level
    local delta = { health, mana, str, agi, sta, int, spi, talents }
    for i = 1, 8 do pending.gains[i] = (pending.gains[i] or 0) + number(delta[i]) end
    current, started = level, now
    schedule()
end

local events = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_ENTERING_WORLD", "TIME_PLAYED_MSG", "PLAYER_LEVEL_UP",
        "PLAYER_REGEN_ENABLED", "TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_CLOSED"}) do
    if C_EventUtils and C_EventUtils.IsEventValid then
        if C_EventUtils.IsEventValid(event) then events:RegisterEvent(event) end
    else
        pcall(events.RegisterEvent, events, event)
    end
end
events:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= addon then return end
        self:UnregisterEvent(event)
        LevelUpEUIDB = LevelUpEUIDB or {}
        LevelUpEUICharacter = LevelUpEUICharacter or { history={}, prices={} }
        ns.Setup()
    elseif event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent(event)
        current = UnitLevel("player")
        -- Record the time even when the active preset hides it. A replay
        -- can show the same report with a different set of fields.
        if EUI.RequestTimePlayed then
            local _, seconds = EUI.RequestTimePlayed()
            if seconds then started = GetTime() - seconds end
        end
    elseif event == "TIME_PLAYED_MSG" then
        local _, seconds = ...
        if current == UnitLevel("player") and not issecretvalue(seconds) and type(seconds) == "number" then
            started = GetTime() - seconds
        end
    elseif event == "PLAYER_LEVEL_UP" then
        levelled(...)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then schedule() end
    elseif event == "TRAINER_CLOSED" then
        atTrainer = false
    elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
        if event == "TRAINER_SHOW" then atTrainer, scanned = true, false end
        if not atTrainer or queued or scanned then return end
        queued = true
        C_Timer.After(.2, readPrices)
    end
end)
