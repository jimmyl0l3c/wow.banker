---@class banker.State.DetectorPendingMail
---@field recipient string
---@field subject string
---@field price number
---@field money number?
---@field cod number

---@class banker.State.DetectorCtx
---@field trainerOpen boolean
---@field merchantOpen boolean
---@field auctionOpen boolean
---@field pendingAuctions table<number, number>
---@field pendingMailIncome table<number, number>
---@field pendingMail banker.State.DetectorPendingMail?

---@class banker.State.Detector
---@field db banker.Database?
---@field ctx banker.State.DetectorCtx
local Detector = {
    db = nil,
    ctx = {
        trainerOpen = false,
        merchantOpen = false,
        auctionOpen = false,
        pendingAuctions = {},
        pendingMailIncome = {},
        pendingMail = nil,
    },
}

--- TRAINER_SHOW handler
local function OnTrainerShow(_, _) Detector.ctx.trainerOpen = true end
--- TRAINER_CLOSED handler
local function OnTrainerClosed(_, _) Detector.ctx.trainerOpen = false end
--- MERCHANT_SHOW handler
local function OnMerchantShow(_, _) Detector.ctx.merchantOpen = true end
--- MERCHANT_CLOSED handler
local function OnMerchantClosed(_, _) Detector.ctx.merchantOpen = false end
--- AUCTION_HOUSE_SHOW handler
local function OnAuctionShow(_, _) Detector.ctx.auctionOpen = true end
--- AUCTION_HOUSE_CLOSED handler
local function OnAuctionClosed(_, _) Detector.ctx.auctionOpen = false end

--- CHAT_MSG_MONEY handler (fired when uni loots money)
---@param ctx table<string, any>
---@param event string
---@param text string e.g. "You loot 4 Copper"
---@param playerName string Name of the user that initiated the chat message.
---@param languageName string Localized name of the language if applicable, e.g. "Common" or "Thalassian"
---@param channelName string Channel name with channelIndex, e.g. "2. Trade - City"
---@param playerName2 string The target name when there are two users involved, otherwise an empty string.
---@param specialFlags string User flags if applicable, possible values are: "GM", "DEV", "AFK", "DND", "COM".
---@param zoneChannelID number The static ID of the zone channel, e.g. 1 for General, 2 for Trade and 22 for LocalDefense.
---@param channelIndex number Channel index, this usually is related to the order in which you joined each channel.
---@param channelBaseName string Channel name without the number, e.g. "Trade - City"
local function OnChatMsgMoney(
    ctx,
    event,
    text,
    playerName,
    languageName,
    channelName,
    playerName2,
    specialFlags,
    zoneChannelID,
    channelIndex,
    channelBaseName
)
    local isLoot = string.startswith(text, "You loot") or string.startswith(text, "Your share of the loot is")

    if not isLoot then return end

    local total = JLibUtil.ParseCoinText(text)

    JLibUtil.MergeTable(ctx, Detector.ctx)
    ctx["lootMsg"] = text

    UpdateGoldDiff(ctx, Detector.db, total, BankerGoldCategory.Loot)
    UpdateGoldDiff(ctx, Detector.db, -total, GetGoldCategory(ctx))
end

--- CHAT_MSG_SYSTEM handler
---@param ctx table<string, any>
---@param text string
local function OnChatMsgSystem(ctx, _, text)
    local isLoot = string.match(text, "Received %d+ %u%l+")

    if not isLoot then return end

    local total = JLibUtil.ParseCoinText(text)

    JLibUtil.MergeTable(ctx, Detector.ctx)
    ctx["lootMsg"] = text

    JLibLog:Debug(ctx, "Possibly container money: %d", total)
    JLibLog:Printf("(MsgSystem) Did you just receive %s from container?", GetMoneyString(total))
end

--- SHOW_LOOT_TOAST handler
---@param ctx table<string, any>
---@param typeID string one of "item", "money", "currency"
---@param quantity number
---@param personalToast boolean
---@param toastMethod number
local function OnShowLootToast(ctx, _, typeID, _, quantity, _, _, personalToast, toastMethod)
    if typeID ~= "money" then return end

    JLibUtil.MergeTable(ctx, Detector.ctx)
    ctx["personalToast"] = personalToast
    ctx["toastMethod"] = toastMethod

    JLibLog:Debug(ctx, "Possibly container money: %d", quantity)
    JLibLog:Printf("(Toast) Did you just receive %s from container?", GetMoneyString(quantity))
end

--- MAIL_INBOX_UPDATE handler
---@param ctx table<string, any>
local function OnMailInboxUpdate(ctx, _)
    Detector.ctx.pendingAuctions = {}
    Detector.ctx.pendingMailIncome = {}

    local numItems, totalItems = GetInboxNumItems()

    if numItems <= 0 then return end

    for i = 1, numItems do
        local _, _, sender, subject, money, _, daysLeft, _, _, _, _, _, _ = GetInboxHeaderInfo(i)
        local nonZeroMoney = money and money ~= 0

        if string.find(sender, ".* Auction House$") and nonZeroMoney then
            Detector.ctx.pendingAuctions[i] = money
        elseif nonZeroMoney then
            Detector.ctx.pendingMailIncome[i] = money
        end
    end

    JLibUtil.MergeTable(ctx, Detector.ctx)

    if next(Detector.ctx.pendingAuctions) ~= nil then
        JLibLog:Debug(ctx, "detected pending auction money in mail: %d", #Detector.ctx.pendingAuctions)
    end

    if Detector.ctx.pendingMail then
        JLibLog:Debug(ctx, "detected pending non-auction money in mail: %d", #Detector.ctx.pendingMailIncome)
    end
end

--- CLOSE_INBOX_ITEM handler
---@param ctx table<string, any>
---@param mailIndex number
local function OnCloseInboxItem(ctx, _, mailIndex)
    local auctionMoney = Detector.ctx.pendingAuctions[mailIndex]
    local nonAuctionMoney = Detector.ctx.pendingMailIncome[mailIndex]

    local _, _, sender, subject, money, _, daysLeft, _, _, _, _, _, _ = GetInboxHeaderInfo(mailIndex)

    JLibUtil.MergeTable(ctx, Detector.ctx)

    ctx["mailIndex"] = mailIndex
    ctx["mailMoney"] = money
    ctx["mailSender"] = sender
    ctx["mailSubject"] = subject

    if nonAuctionMoney then
        UpdateGoldDiff(ctx, Detector.db, nonAuctionMoney, BankerGoldCategory.Mail)
        UpdateGoldDiff(ctx, Detector.db, -nonAuctionMoney, BankerGoldCategory.Unknown)
        return
    end

    if not auctionMoney then return end

    if not string.find(sender, ".* Auction House$") then
        JLibLog:Error(
            ctx,
            "expected mail from auction, got: %s",
            SerializeTable({
                sender = sender,
                subject = subject,
            })
        )
        return
    end

    UpdateGoldDiff(ctx, Detector.db, auctionMoney, BankerGoldCategory.Auction)
    UpdateGoldDiff(ctx, Detector.db, -auctionMoney, BankerGoldCategory.Unknown)
end

--- MAIL_CLOSED handler
local function OnMailClosed(_, _)
    Detector.ctx.pendingAuctions = {}
    Detector.ctx.pendingMailIncome = {}
end

--- QUEST_TURNED_IN handler
---@param ctx table<string, any>
---@param questID number
---@param xpReward number
---@param moneyReward number
local function OnQuestTurnedIn(ctx, _, questID, xpReward, moneyReward)
    if moneyReward <= 0 then return end

    JLibUtil.MergeTable(ctx, Detector.ctx)

    ctx["questID"] = questID
    ctx["questMoney"] = moneyReward

    UpdateGoldDiff(ctx, Detector.db, moneyReward, BankerGoldCategory.Quests)
    UpdateGoldDiff(ctx, Detector.db, -moneyReward, BankerGoldCategory.Unknown)
end

--- Capture mail that is being sent.
---@param recipient string
---@param subject string
---@param body string
local function CaptureMail(recipient, subject, body)
    Detector.ctx.pendingMail = {
        recipient = recipient,
        subject = subject,
        price = GetSendMailPrice(),
        money = GetSendMailMoney(),
        cod = GetSendMailCOD(),
    }
end

hooksecurefunc("SendMail", CaptureMail)

--- MAIL_SEND_SUCCESS handler
---@param ctx table<string, any>
local function OnMailSendSuccess(ctx, _)
    if not Detector.ctx.pendingMail then return end

    JLibUtil.MergeTable(ctx, Detector.ctx)

    local total = Detector.ctx.pendingMail.price

    UpdateGoldDiff(ctx, Detector.db, -total, BankerGoldCategory.Mail)
    UpdateGoldDiff(ctx, Detector.db, total, BankerGoldCategory.Unknown)

    Detector.ctx.pendingMail = nil
end

--- MAIL_FAILED handler
local function OnMailFailed(_, _) Detector.ctx.pendingMail = nil end

--- Initialize prof detector.
---@param db banker.Database
function InitProfDetector(db)
    JLibLog:Info({}, "Initializing detector.")

    Detector.db = db

    JLib:RegisterEvent("TRAINER_SHOW", OnTrainerShow)
    JLib:RegisterEvent("TRAINER_CLOSED", OnTrainerClosed)

    JLib:RegisterEvent("MERCHANT_SHOW", OnMerchantShow)
    JLib:RegisterEvent("MERCHANT_CLOSED", OnMerchantClosed)

    JLib:RegisterEvent("CHAT_MSG_MONEY", OnChatMsgMoney)
    JLib:RegisterEvent("CHAT_MSG_SYSTEM", OnChatMsgSystem)
    JLib:RegisterEvent("SHOW_LOOT_TOAST", OnShowLootToast)

    JLib:RegisterEvent("QUEST_TURNED_IN", OnQuestTurnedIn)

    JLib:RegisterEvent("AUCTION_HOUSE_SHOW", OnAuctionShow)
    JLib:RegisterEvent("AUCTION_HOUSE_CLOSED", OnAuctionClosed)
    JLib:RegisterEvent("MAIL_INBOX_UPDATE", OnMailInboxUpdate)
    JLib:RegisterEvent("CLOSE_INBOX_ITEM", OnCloseInboxItem)
    JLib:RegisterEvent("MAIL_CLOSED", OnMailClosed)

    JLib:RegisterEvent("MAIL_SEND_SUCCESS", OnMailSendSuccess)
    JLib:RegisterEvent("MAIL_FAILED", OnMailFailed)

    JLibLog:Info({}, "Detector initialized.")
end

--- Return the best suited gold category based on current detector state.
---@param ctx table<string, any>
---@return banker.GoldCategory
function GetGoldCategory(ctx)
    JLibUtil.MergeTable(ctx, Detector.ctx)

    if Detector.ctx.trainerOpen then
        return IsTradeskillTrainer() and BankerGoldCategory.ProfTrainer or BankerGoldCategory.ClassTrainer
    end

    if Detector.ctx.merchantOpen then
        -- TODO: check for ProfSupply
        return BankerGoldCategory.Vendor
    end

    if Detector.ctx.auctionOpen then return BankerGoldCategory.Auction end

    if UnitOnTaxi("player") then return BankerGoldCategory.Taxi end

    return BankerGoldCategory.Unknown
end
