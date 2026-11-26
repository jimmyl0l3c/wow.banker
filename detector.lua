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
---@param event string event name, should be "LOOT_OPENED"
---@param autoLoot boolean
---@param isFromItem boolean
local function OnLootOpened(event, autoLoot, isFromItem) DETECTOR_STATE.loot_open = true end

--- LOOT_CLOSED handler
local function OnLootClosed() DETECTOR_STATE.loot_open = false end

--- NEW_RECIPE_LEARNED handler
---@param event string event name, should be "NEW_RECIPE_LEARNED"
---@param recipeID number
---@param recipeLevel number?
---@param baseRecipeID number?
local function OnNewRecipeLearned(event, recipeID, recipeLevel, baseRecipeID) end

--- CHAT_MSG_MONEY handler (fired when uni loots money)
---@param event string event name, should be "CHAT_MSG_MONEY"
---@param text string e.g. "You loot 4 Copper"
---@param playerName string Name of the user that initiated the chat message.
---@param languageName string Localized name of the language if applicable, e.g. "Common" or "Thalassian"
---@param channelName string Channel name with channelIndex, e.g. "2. Trade - City"
---@param playerName2 string The target name when there are two users involved, otherwise an empty string.
---@param specialFlags string User flags if applicable, possible values are: "GM", "DEV", "AFK", "DND", "COM".
---@param zoneChannelID number The static ID of the zone channel, e.g. 1 for General, 2 for Trade and 22 for LocalDefense.
---@param channelIndex number Channel index, this usually is related to the order in which you joined each channel.
---@param channelBaseName string Channel name without the number, e.g. "Trade - City"
---@param languageID number LanguageID
---@param lineID number Unique chat lineID, can be passed to PlayerLocation:CreateFromChatLineID()
---@param guid number Sender's Unit GUID.
---@param bnSenderID number ID of the Battle.net friend.
---@param isMobile boolean If the sender is using the Blizzard Battle.net Mobile app.
---@param isSubtitle boolean
---@param hideSenderInLetterbox boolean Whether this chat message is meant to show in the CinematicFrame only.
---@param supressRaidIcons boolean
---@param discordInfo boolean
local function OnChatMsgMoney(
    event,
    text,
    playerName,
    languageName,
    channelName,
    playerName2,
    specialFlags,
    zoneChannelID,
    channelIndex,
    channelBaseName,
    languageID,
    lineID,
    guid,
    bnSenderID,
    isMobile,
    isSubtitle,
    hideSenderInLetterbox,
    supressRaidIcons,
    discordInfo
)
    local isLoot = string.startswith(text, "You loot") or string.startswith(text, "Your share of the loot is")

    if not isLoot then return end

    local total = ParseCoinText(text)

    UpdateGoldDiff(DETECTOR_STATE.addon.db, total, BankerGoldCategory.Loot)
    UpdateGoldDiff(DETECTOR_STATE.addon.db, -total, BankerGoldCategory.Unknown)
end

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
    addon:RegisterEvent("CHAT_MSG_MONEY", OnChatMsgMoney)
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
