DETECTOR_STATE = {
    addon = nil,
    trainer_open = false,
    merchant_open = false,
    auction_open = false,
    loot_open = false,
}

--- TRAINER_SHOW handler
local function OnTrainerShow() DETECTOR_STATE.trainer_open = true end

--- TRAINER_CLOSED handler
local function OnTrainerClosed() DETECTOR_STATE.trainer_open = false end

--- MERCHANT_SHOW handler
local function OnMerchantShow() DETECTOR_STATE.merchant_open = true end

--- MERCHANT_CLOSED handler
local function OnMerchantClosed() DETECTOR_STATE.merchant_open = false end

--- AUCTION_HOUSE_SHOW handler
local function OnAuctionShow() DETECTOR_STATE.auction_open = true end

--- AUCTION_HOUSE_CLOSED handler
local function OnAuctionClosed() DETECTOR_STATE.auction_open = false end

--- LOOT_OPENED handler
---@param autoLoot boolean
---@param isFromItem boolean
local function OnLootOpened(autoLoot, isFromItem) DETECTOR_STATE.loot_open = true end

--- LOOT_CLOSED handler
local function OnLootClosed() DETECTOR_STATE.loot_open = false end

--- NEW_RECIPE_LEARNED handler
---@param recipeID number
---@param recipeLevel number?
---@param baseRecipeID number?
local function OnNewRecipeLearned(recipeID, recipeLevel, baseRecipeID) end

function InitProfDetector(addon)
    if DLAPI then DLAPI.DebugLog("Banker", "init detector") end

    DETECTOR_STATE.addon = addon

    addon:RegisterEvent("TRAINER_SHOW", OnTrainerShow)
    addon:RegisterEvent("TRAINER_CLOSED", OnTrainerClosed)
    addon:RegisterEvent("MERCHANT_SHOW", OnMerchantShow)
    addon:RegisterEvent("MERCHANT_CLOSED", OnMerchantClosed)
    addon:RegisterEvent("AUCTION_HOUSE_SHOW", OnAuctionShow)
    addon:RegisterEvent("AUCTION_HOUSE_CLOSED", OnAuctionClosed)
    addon:RegisterEvent("LOOT_OPENED", OnLootOpened)
    addon:RegisterEvent("LOOT_CLOSED", OnLootClosed)
    addon:RegisterEvent("NEW_RECIPE_LEARNED", OnNewRecipeLearned)
end

function GetGoldCategory()
    if DETECTOR_STATE.trainer_open then
        return IsTradeskillTrainer() and BankerGoldCategory.ProfTrainer or BankerGoldCategory.ClassTrainer
    end

    if DETECTOR_STATE.merchant_open then
        -- TODO: check for ProfSupply
        return BankerGoldCategory.Vendor
    end

    if DETECTOR_STATE.auction_open then return BankerGoldCategory.Auction end

    return BankerGoldCategory.Unknown
end
