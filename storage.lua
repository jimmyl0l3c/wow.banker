---@class banker.State.StorageCtx
---@field bankBagChanged boolean

---@class banker.State.Storage
---@field db banker.Database?
---@field ctx banker.State.StorageCtx
local StorageState = {
    db = nil,
    ctx = {
        bankBagChanged = false,
    },
}

--- Scan character's bags and returns the contents.
---@param ctx table<string, any>
---@return table<string, number> items Map of hyperlinks of items and their count.
function ScanBags(ctx)
    local items = {}

    for bag = Enum.BagIndex.Backpack, (Enum.BagIndex.Backpack + Constants.InventoryConstants.NumBagSlots + (Constants.InventoryConstants.NumReagentBagSlots or 0)) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            if itemInfo then items[itemInfo.hyperlink] = (items[itemInfo.hyperlink] or 0) + itemInfo.stackCount end
        end
    end

    JLibLog:Debug(ctx, "Inventory scanned")

    return items
end

--- Scan character's bank and returns the contents.
---@param ctx table<string, any>
---@return table<string, number>? items Map of hyperlinks of items and their count.
function ScanBank(ctx)
    if not C_Bank.CanViewBank(Enum.BankType.Character) then return nil end

    local items = {}

    for tab = Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_6 do
        for slot = 1, C_Container.GetContainerNumSlots(tab) do
            local itemInfo = C_Container.GetContainerItemInfo(tab, slot)
            if itemInfo then items[itemInfo.hyperlink] = (items[itemInfo.hyperlink] or 0) + itemInfo.stackCount end
        end
    end

    JLibLog:Debug(ctx, "Bank scanned")

    return items
end

--- BANKFRAME_OPENED handler
---@param ctx table<string, any>
local function OnBankframeOpened(ctx, _)
    JLibUtil.MergeTable(ctx, StorageState.ctx)

    local bankItems = ScanBank(ctx)

    if bankItems == nil then return end

    local charName = JLibUtil.GetCharFullName()

    local charBank = StorageState.db.account.characters[charName].bank

    if not charBank then return end

    charBank.items = bankItems

    JLibLog:Debug(ctx, "Bank db updated")
end

local function OnBankframeClosed(_, _) StorageState.ctx.bankBagChanged = false end

--- BAG_UPDATE handler
---@param ctx table<string, any>
---@param bagID number
local function OnBagUpdate(ctx, _, bagID)
    if bagID >= Enum.BagIndex.CharacterBankTab_1 and bagID <= Enum.BagIndex.CharacterBankTab_6 then
        StorageState.ctx.bankBagChanged = true

        if not C_Bank.CanViewBank(Enum.BankType.Character) then return end

        JLibUtil.MergeTable(ctx, StorageState.ctx)

        JLibLog:Debug(ctx, "Bank change detected")
    end
end

--- BAG_UPDATE_DELAYED handler
---@param ctx table<string, any>
local function OnBagUpdateDelayed(ctx, _)
    JLibUtil.MergeTable(ctx, StorageState.ctx)

    JLibLog:Debug(ctx, "Updating storage data.")

    local fullName = JLibUtil.GetCharFullName()
    ---@type banker.Character
    local char = StorageState.db.account.characters[fullName]

    char.inventory.items = ScanBags(ctx)

    if StorageState.ctx.bankBagChanged then
        local bankItems = ScanBank(ctx)
        if bankItems ~= nil then
            char.bank.items = bankItems
            JLibLog:Debug(ctx, "Bank db updated")
        end
        StorageState.ctx.bankBagChanged = false
    end
end

--- Initialize storage.
---@param db banker.Database
---@param settings banker.Settings
function InitStorage(db, settings)
    JLibLog:Info({}, "Initializing storage.")

    StorageState.db = db

    JLib:RegisterEvent("BANKFRAME_OPENED", OnBankframeOpened)
    JLib:RegisterEvent("BANKFRAME_CLOSED", OnBankframeClosed)
    JLib:RegisterEvent("BAG_UPDATE", OnBagUpdate)
    JLib:RegisterEvent("BAG_UPDATE_DELAYED", OnBagUpdateDelayed)

    InitStorageUI(db, settings)

    JLibLog:Info({}, "Storage initialized.")
end
