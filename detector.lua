DETECTOR_STATE = {
    addon = nil,
    trainerOpen = false,
    merchantOpen = false,
    auctionOpen = false,
    pendingAuctions = {},
    pendingMailIncome = {},
    pendingMail = nil,
}

--- TRAINER_SHOW handler
local function OnTrainerShow() DETECTOR_STATE.trainerOpen = true end

--- TRAINER_CLOSED handler
local function OnTrainerClosed() DETECTOR_STATE.trainerOpen = false end

--- MERCHANT_SHOW handler
local function OnMerchantShow() DETECTOR_STATE.merchantOpen = true end

--- MERCHANT_CLOSED handler
local function OnMerchantClosed() DETECTOR_STATE.merchantOpen = false end

--- AUCTION_HOUSE_SHOW handler
local function OnAuctionShow() DETECTOR_STATE.auctionOpen = true end

--- AUCTION_HOUSE_CLOSED handler
local function OnAuctionClosed() DETECTOR_STATE.auctionOpen = false end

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

--- MAIL_INBOX_UPDATE handler
local function OnMailInboxUpdate()
    DETECTOR_STATE.pendingAuctions = {}
    DETECTOR_STATE.pendingMailIncome = {}

    local numItems, totalItems = GetInboxNumItems()

    if numItems <= 0 then return end

    for i = 1, numItems do
        local _, _, sender, subject, money, _, daysLeft, _, _, _, _, _, _ = GetInboxHeaderInfo(i)

        if string.find(sender, ".* Auction House$") and money then
            DETECTOR_STATE.pendingAuctions[i] = money
        elseif money then
            DETECTOR_STATE.pendingMailIncome[i] = money
        end
    end

    if DLAPI then
        DLAPI.DebugLog("Banker", "pending auction money: %s", SerializeTable(DETECTOR_STATE.pendingAuctions))
        DLAPI.DebugLog("Banker", "pending mail income: %s", SerializeTable(DETECTOR_STATE.pendingMailIncome))
    end
end

--- CLOSE_INBOX_ITEM handler
---@param event string
---@param mailIndex number
local function OnCloseInboxItem(event, mailIndex)
    local auctionMoney = DETECTOR_STATE.pendingAuctions[mailIndex]
    local nonAuctionMoney = DETECTOR_STATE.pendingMailIncome[mailIndex]

    local _, _, sender, subject, money, _, daysLeft, _, _, _, _, _, _ = GetInboxHeaderInfo(mailIndex)

    if nonAuctionMoney then
        UpdateGoldDiff(DETECTOR_STATE.addon.db, nonAuctionMoney, BankerGoldCategory.Mail)
        UpdateGoldDiff(DETECTOR_STATE.addon.db, -nonAuctionMoney, BankerGoldCategory.Unknown)
        return
    end

    if not auctionMoney then return end

    if not string.find(sender, ".* Auction House$") then
        if DLAPI then
            DLAPI.DebugLog(
                "Banker",
                "expected auction, got: %s",
                SerializeTable({
                    sender = sender,
                    subject = subject,
                })
            )
        else
            print("BankerError! Expected mail from auction, got: " .. sender .. "(subject: " .. subject .. ")")
        end
        return
    end

    UpdateGoldDiff(DETECTOR_STATE.addon.db, auctionMoney, BankerGoldCategory.Auction)
    UpdateGoldDiff(DETECTOR_STATE.addon.db, -auctionMoney, BankerGoldCategory.Unknown)
end

--- MAIL_CLOSED handler
local function OnMailClosed()
    DETECTOR_STATE.pendingAuctions = {}
    DETECTOR_STATE.pendingMailIncome = {}
end

--- QUEST_TURNED_IN handler
---@param event string
---@param questID number
---@param xpReward number
---@param moneyReward number
local function OnQuestTurnedIn(event, questID, xpReward, moneyReward)
    if moneyReward <= 0 then return end

    UpdateGoldDiff(DETECTOR_STATE.addon.db, moneyReward, BankerGoldCategory.Quests)
    UpdateGoldDiff(DETECTOR_STATE.addon.db, -moneyReward, BankerGoldCategory.Unknown)
end

--- Capture mail that is being sent.
---@param recipient string
---@param subject string
---@param body string
local function CaptureMail(recipient, subject, body)
    DETECTOR_STATE.pendingMail = {
        recipient = recipient,
        subject = subject,
        price = GetSendMailPrice(),
        money = GetSendMailMoney(),
        cod = GetSendMailCOD(),
    }
end

hooksecurefunc("SendMail", CaptureMail)

--- MAIL_SEND_SUCCESS handler
---@param event string event name
local function OnMailSendSuccess(event)
    if not DETECTOR_STATE.pendingMail then return end

    if DLAPI then DLAPI.DebugLog("Banker", "pending mail: %s", SerializeTable(DETECTOR_STATE.pendingMail)) end

    local total = DETECTOR_STATE.pendingMail.price

    UpdateGoldDiff(DETECTOR_STATE.addon.db, -total, BankerGoldCategory.Mail)
    UpdateGoldDiff(DETECTOR_STATE.addon.db, total, BankerGoldCategory.Unknown)

    DETECTOR_STATE.pendingMail = nil
end

--- MAIL_FAILED handler
---@param event string event name
local function OnMailFailed(event) DETECTOR_STATE.pendingMail = nil end

function InitProfDetector(addon)
    if DLAPI then DLAPI.DebugLog("Banker", "init detector") end

    DETECTOR_STATE.addon = addon

    addon:RegisterEvent("TRAINER_SHOW", OnTrainerShow)
    addon:RegisterEvent("TRAINER_CLOSED", OnTrainerClosed)

    addon:RegisterEvent("MERCHANT_SHOW", OnMerchantShow)
    addon:RegisterEvent("MERCHANT_CLOSED", OnMerchantClosed)

    addon:RegisterEvent("CHAT_MSG_MONEY", OnChatMsgMoney)

    addon:RegisterEvent("QUEST_TURNED_IN", OnQuestTurnedIn)

    addon:RegisterEvent("AUCTION_HOUSE_SHOW", OnAuctionShow)
    addon:RegisterEvent("AUCTION_HOUSE_CLOSED", OnAuctionClosed)
    addon:RegisterEvent("MAIL_INBOX_UPDATE", OnMailInboxUpdate)
    addon:RegisterEvent("CLOSE_INBOX_ITEM", OnCloseInboxItem)
    addon:RegisterEvent("MAIL_CLOSED", OnMailClosed)

    addon:RegisterEvent("MAIL_SEND_SUCCESS", OnMailSendSuccess)
    addon:RegisterEvent("MAIL_FAILED", OnMailFailed)
end

function GetGoldCategory()
    if DETECTOR_STATE.trainerOpen then
        return IsTradeskillTrainer() and BankerGoldCategory.ProfTrainer or BankerGoldCategory.ClassTrainer
    end

    if DETECTOR_STATE.merchantOpen then
        -- TODO: check for ProfSupply
        return BankerGoldCategory.Vendor
    end

    if DETECTOR_STATE.auctionOpen then return BankerGoldCategory.Auction end

    if UnitOnTaxi("player") then return BankerGoldCategory.Taxi end

    return BankerGoldCategory.Unknown
end
