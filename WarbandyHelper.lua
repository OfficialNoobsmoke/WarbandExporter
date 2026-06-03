-- =========================================
-- Locals
-- =========================================

local CreateFrame = CreateFrame
local UnitName = UnitName
local GetRealmName = GetRealmName
local UnitRace = UnitRace
local UnitClass = UnitClass
local GetNumSavedInstances = GetNumSavedInstances
local GetSavedInstanceInfo = GetSavedInstanceInfo
local RequestRaidInfo = RequestRaidInfo
local GetQuestsCompleted = GetQuestsCompleted
local RequestLFDPlayerLockInfo = RequestLFDPlayerLockInfo
local GetLFGDungeonRewards = GetLFGDungeonRewards
local time = time
local print = print
local GetQuestResetTime = GetQuestResetTime
local wipe = wipe
local table = table

-- =========================================
-- Addon Declaration
-- =========================================

local Warbandy = LibStub("AceAddon-3.0"):NewAddon(
    "WarbandyHelper",
    "AceEvent-3.0",
    "AceConsole-3.0"
)

-- =========================================
-- Constants
-- =========================================

DB_VERSION = 1

-- =========================================
-- Addon State
-- =========================================

local frame = CreateFrame("Frame")
local db
local defaults = {
    char = {
        race = nil,
        class = nil,
        weeklyCompleted = false,
        dailyHeroic = nil,
        savedInstances = {},
    },
    global = {
        nextPurge = 0,
    }
}

-- =========================================
-- Functions
-- =========================================

function Warbandy:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(
        "WarbandyHelperDB",
        defaults,
        true
    )

    self:RegisterChatCommand("warbandy", "SlashCommand")
end

function Warbandy:OnEnable()
    self:RegisterEvent("UPDATE_INSTANCE_INFO")
    self:RegisterEvent("PLAYER_LOGOUT")
    self:RegisterEvent("QUEST_QUERY_COMPLETE")
    self:RegisterEvent("LFG_COMPLETION_REWARD")
    self:RegisterEvent("LFG_UPDATE_RANDOM_INFO")

    RequestRaidInfo()
end

function Warbandy:SaveCharacterData()
    local db = self.db.char

    local raceName = UnitRace("player")
    local className = UnitClass("player")

    db.race = raceName
    db.class = className

    wipe(db.savedInstances)

    for i = 1, GetNumSavedInstances() do
        local name,
              id,
              reset,
              difficulty,
              locked,
              extended,
              isRaid,
              maxPlayers =
              GetSavedInstanceInfo(i)

        table.insert(db.savedInstances, {
            name = name,
            id = id,
            reset = reset,
            difficulty = difficulty,
            locked = locked,
            extended = extended,
            isRaid = isRaid,
            maxPlayers = maxPlayers,
        })
    end
end

function Warbandy:UpdateDailyHeroicForChar()
    local db = self.db.char

    if GetLFGDungeonRewards(262) then
        local expireTime = time() + GetQuestResetTime()

        db.dailyHeroic = expireTime

        local global = self.db.global

        if global.nextPurge == 0
        or expireTime < global.nextPurge then
            global.nextPurge = expireTime
        end
    else
        db.dailyHeroic = nil
    end
end

-- =========================================
-- Events
-- =========================================

function Warbandy:UPDATE_INSTANCE_INFO()
    self:SaveCharacterData()
end

function Warbandy:PLAYER_LOGOUT()
    self:SaveCharacterData()
end

function Warbandy:QUEST_QUERY_COMPLETE()
    local completed = {}

    GetQuestsCompleted(completed)

    self.db.char.weeklyCompleted = false

    for questId = 24579, 24590 do
        if completed[questId] then
            self.db.char.weeklyCompleted = true
            return
        end
    end
end

function Warbandy:LFG_COMPLETION_REWARD()
    RequestLFDPlayerLockInfo()
end

function Warbandy:LFG_UPDATE_RANDOM_INFO()
    self:UpdateDailyHeroicForChar()
end

-- =========================================
-- Slash Commands
-- =========================================

function Warbandy:SlashCommand()
    RequestRaidInfo()
    self:SaveCharacterData()
    self:Print("Data updated.")
end