local PROF_STATE = {
    addon = nil,
    trainer_open = false,
}

--- TRAINER_SHOW handler
local function OnTrainerShow() PROF_STATE.trainer_open = true end

--- TRAINER_CLOSED handler
local function OnTrainerClosed() PROF_STATE.trainer_open = false end

--- NEW_RECIPE_LEARNED handler
---@param recipeID number
---@param recipeLevel number?
---@param baseRecipeID number?
local function OnNewRecipeLearned(recipeID, recipeLevel, baseRecipeID) end

function InitProfDetector(addon)
    if DLAPI then DLAPI.DebugLog("Banker", "init ProfDetector") end

    PROF_STATE.addon = addon

    addon:RegisterEvent("TRAINER_SHOW", OnTrainerShow)
    addon:RegisterEvent("TRAINER_CLOSED", OnTrainerClosed)
    addon:RegisterEvent("NEW_RECIPE_LEARNED", OnNewRecipeLearned)
end
