-- =========================================
-- Locals
-- =========================================

local CreateFrame = CreateFrame
local UnitName = UnitName
local GetRealmName = GetRealmName
local UnitRace = UnitRace
local UnitLevel = UnitLevel
local UnitFactionGroup = UnitFactionGroup
local UnitClass = UnitClass
local GetNumSavedInstances = GetNumSavedInstances
local GetSavedInstanceInfo = GetSavedInstanceInfo
local RequestRaidInfo = RequestRaidInfo
local GetQuestsCompleted = GetQuestsCompleted
local RequestLFDPlayerLockInfo = RequestLFDPlayerLockInfo
local GetLFGDungeonRewards = GetLFGDungeonRewards
local ReloadUI = ReloadUI
local time = time
local print = print
local GetTitleText = GetTitleText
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
local L = LibStub("AceLocale-3.0"):GetLocale("WarbandyHelper")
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
local isDebug = false

-- =========================================
-- Functions
-- =========================================

function Warbandy:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(
        "WarbandyHelperDB",
        defaults
    )

    hooksecurefunc("GetQuestReward", function(choice)
        local title = GetTitleText()

        for questId = 24579, 24590 do
            if L[questId] == title then
                self.db.char.weeklyQuestCompletedAt = time()
                self:PrintDebug("Weekly quest " .. title .. " completed.")
                return
            end
        end
    end)

    self:RegisterChatCommand("warbandy", "SlashCommand")
end

function Warbandy:Print(...)
    print("|cff33ff99WarbandyHelper|r:", ...)
end

function Warbandy:PrintDebug(...)
    if isDebug then
        print("|cffff5533WarbandyHelper|r:", ...)
    end
end

function Warbandy:OnEnable()
    self:RegisterEvent("PLAYER_LOGOUT")
    self:RegisterEvent("LFG_COMPLETION_REWARD")
    self:RegisterEvent("LFG_UPDATE_RANDOM_INFO")

    RequestRaidInfo()
end

function Warbandy:SaveCharacterData()
    self:PrintDebug("Saving character data.")
    local db = self.db.char

    self.db.global.version = DB_VERSION
    db.lastUpdated = time()
    db.race = UnitRace("player")
    db.level = UnitLevel("player")
    db.faction = UnitFactionGroup("player")
    db.class = UnitClass("player")

    local weeklyResetTimestamp = self:GetWeeklyResetTimestamp()
    if weeklyResetTimestamp then
        self.db.realm.weeklyReset = weeklyResetTimestamp
        self:PrintDebug("Weekly reset: " .. self.db.realm.weeklyReset)
    end

    self.db.realm.dailyReset = time() + GetQuestResetTime()
    self:PrintDebug("Daily reset: " .. self.db.realm.dailyReset)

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

    self:PrintDebug("Character data saved.")
end

function Warbandy:UpdateDailyHeroicForChar()
    local db = self.db.char

    if GetLFGDungeonRewards(262) then
        db.dailyHeroicCompletedAt = time()
        self:PrintDebug("Daily heroic completed at: " .. db.dailyHeroicCompletedAt)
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

function Warbandy:PLAYER_LOGOUT()
    self:SaveCharacterData()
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

function Warbandy:SlashCommand(args)
    if args == "debug" then
        isDebug = not isDebug
        self:Print("Debug mode " .. (isDebug and "enabled" or "disabled") .. ".")
        return
    elseif args == "update" then
        ReloadUI()
        return
    else
        self:Print("Usage: /warbandy [debug|update]")
        return
    end
end