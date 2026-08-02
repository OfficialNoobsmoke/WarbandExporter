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
        lastUpdated = nil,
        weeklyQuestCompletedAt = nil,
        dailyHeroicCompletedAt = nil,
        savedInstances = {},
    },

    realm = {
        weeklyReset = nil,
    },
}

-- =========================================
-- Functions
-- =========================================

function Warbandy:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(
        "WarbandyHelperDB",
        defaults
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

    self.db.global.version = DB_VERSION
    db.lastUpdated = time()
    db.race = UnitRace("player")
    db.class = UnitClass("player")

    local weeklyResetTimestamp = self:GetWeeklyResetTimestamp()
    if weeklyResetTimestamp then
        self.db.realm.weeklyReset = weeklyResetTimestamp
    end

    self.db.realm.dailyReset = time() + GetQuestResetTime()

    wipe(db.savedInstances)

    for i = 1, GetNumSavedInstances() do
        local name,
              id,
              reset,
              difficulty,
              locked,
              extended,
              instanceIDMostSig,
              isRaid,
              maxPlayers =
              GetSavedInstanceInfo(i)

        table.insert(db.savedInstances, {
            name = name,
            id = id,
            difficulty = difficulty,
            locked = locked,
            extended = extended,
            isRaid = isRaid,
            reset = reset,
            maxPlayers = maxPlayers,
        })
    end
end

function Warbandy:UpdateDailyHeroicForChar()
    local db = self.db.char

    if GetLFGDungeonRewards(262) then
        db.dailyHeroicCompletedAt = time()
    else
        db.dailyHeroicCompletedAt = nil
    end
end

function Warbandy:GetWeeklyResetTimestamp()
    for i = 1, GetNumSavedInstances() do
        local name,
              id,
              reset,
              difficulty,
              locked,
              extended,
              instanceIDMostSig,
              isRaid =
              GetSavedInstanceInfo(i)

        if isRaid then
            return time() + reset
        end
    end

    return nil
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
    local completedQuests = {}

    GetQuestsCompleted(completedQuests)

    self.db.char.weeklyQuestCompletedAt = nil

    for questId = 24579, 24590 do
        if completedQuests[questId] then
            self.db.char.weeklyQuestCompletedAt = time()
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