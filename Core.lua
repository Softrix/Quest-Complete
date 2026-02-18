--[[
    Quest Complete
    Plays QuestComplete.ogg when you complete a quest objective.
    Supports Classic (11508), TBC Classic (20505), Wrath Classic (50503), Retail (120001+).
]]

local ADDON_NAME = "RetroQuestComplete"
local SOUND_FILE = "Interface\\AddOns\\" .. ADDON_NAME .. "\\QuestComplete.ogg"

-- Resolve locale (locales load from Locales/*.lua before this file)
local locale = GetLocale()
if locale == "ja" then locale = "jaJP" end  -- some clients return "ja"
local Locales = RetroQuestComplete_Locales
local L = (Locales and Locales[locale]) or (Locales and Locales["enUS"]) or { WELCOME = "|cff00b4ffRetro Quest Complete|r : written and designed by Codermik!" }

-- Use Retail API (C_QuestLog) only when all required functions exist; otherwise Classic quest log API
local useRetailAPI = C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetQuestObjectives

local prevObjectiveState = {}
local checkingObjectives = false
local objectiveStateInitialized = false  -- skip playing on first run (login)

local function checkObjectiveCompletionsClassic()
    for questIndex = 1, GetNumQuestLogEntries() do
        local title, _, _, isHeader = GetQuestLogTitle(questIndex)
        if not isHeader and title and title ~= "" then
            SelectQuestLogEntry(questIndex)
            local numObjectives = GetNumQuestLeaderBoards()
            for objIndex = 1, numObjectives do
                local _, _, completed = GetQuestLogLeaderBoard(objIndex)
                local key = title .. "\1" .. objIndex
                local wasComplete = prevObjectiveState[key]
                if objectiveStateInitialized and completed and not wasComplete then
                    PlaySoundFile(SOUND_FILE, "SFX")
                end
                prevObjectiveState[key] = completed and true or nil
            end
        end
    end
end

local function checkObjectiveCompletionsRetail()
    local numShownEntries = C_QuestLog.GetNumQuestLogEntries()
    for questLogIndex = 1, numShownEntries do
        local title, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(questLogIndex)
        if not isHeader and questID and questID ~= 0 then
            local objectives = C_QuestLog.GetQuestObjectives(questID)
            if objectives then
                for objIndex, objective in ipairs(objectives) do
                    local finished = objective.finished
                    local key = questID .. "\1" .. objIndex
                    local wasComplete = prevObjectiveState[key]
                    if objectiveStateInitialized and finished and not wasComplete then
                        PlaySoundFile(SOUND_FILE, "SFX")
                    end
                    prevObjectiveState[key] = finished and true or nil
                end
            end
        end
    end
end

local function checkObjectiveCompletions()
    if checkingObjectives then return end
    checkingObjectives = true
    if useRetailAPI then
        checkObjectiveCompletionsRetail()
    else
        checkObjectiveCompletionsClassic()
    end
    objectiveStateInitialized = true
    checkingObjectives = false
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, addonName)
    if event == "ADDON_LOADED" and addonName == ADDON_NAME then
        DEFAULT_CHAT_FRAME:AddMessage(L.WELCOME)
    elseif event == "QUEST_LOG_UPDATE" then
        checkObjectiveCompletions()
    end
end)
