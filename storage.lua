local STORAGE_STATE = {
    db = nil,
    bankBagChanged = false,
}

--- Scan character's bags and returns the contents.
---@return table<string, number> items Map of hyperlinks of items and their count.
function ScanBags()
    local items = {}

    for bag = Enum.BagIndex.Backpack, (Enum.BagIndex.Backpack + Constants.InventoryConstants.NumBagSlots + (Constants.InventoryConstants.NumReagentBagSlots or 0)) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            if itemInfo then items[itemInfo.hyperlink] = (items[itemInfo.hyperlink] or 0) + itemInfo.stackCount end
        end
    end

    JLibLog:Debug("inventory scanned")

    return items
end

--- Scan character's bank and returns the contents.
---@return table<string, number>? items Map of hyperlinks of items and their count.
function ScanBank()
    if not C_Bank.CanViewBank(Enum.BankType.Character) then return nil end

    local items = {}

    for tab = Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_6 do
        for slot = 1, C_Container.GetContainerNumSlots(tab) do
            local itemInfo = C_Container.GetContainerItemInfo(tab, slot)
            if itemInfo then items[itemInfo.hyperlink] = (items[itemInfo.hyperlink] or 0) + itemInfo.stackCount end
        end
    end

    JLibLog:Debug("bank scanned")

    return items
end

local function OnBankframeOpened()
    local bankItems = ScanBank()

    if bankItems == nil then return end

    local charName = GetCharFullName()

    local charBank = STORAGE_STATE.db.account.characters[charName].bank

    if not charBank then return end

    charBank.items = bankItems

    JLibLog:Debug("bank db updated")
end

local function OnBankframeClosed() STORAGE_STATE.bankBagChanged = false end

local function OnBagUpdate(event, bagID)
    if bagID >= Enum.BagIndex.CharacterBankTab_1 and bagID <= Enum.BagIndex.CharacterBankTab_6 then
        STORAGE_STATE.bankBagChanged = true
        JLibLog:Debug("bank change detected")
    end
end

function InitStorage(db, settings)
    JLibLog:Debug("init storage")

    STORAGE_STATE.db = db

    JLib:RegisterEvent("BANKFRAME_OPENED", OnBankframeOpened)
    JLib:RegisterEvent("BANKFRAME_CLOSED", OnBankframeClosed)
    JLib:RegisterEvent("BAG_UPDATE", OnBagUpdate)
    JLib:RegisterEvent("BAG_UPDATE_DELAYED", function()
        JLibLog:Debug("updating storage data")

        local fullName = GetCharFullName()
        ---@type banker.Character
        local char = STORAGE_STATE.db.account.characters[fullName]

        char.inventory.items = ScanBags()

        if STORAGE_STATE.bankBagChanged then
            local bankItems = ScanBank()
            if bankItems ~= nil then
                char.bank.items = bankItems
                JLibLog:Debug("bank db updated")
            end
            STORAGE_STATE.bankBagChanged = false
        end
    end)

    InitStorageUI(db, settings)
end
