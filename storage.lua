local STORAGE_STATE = {
    addon = nil,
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

    if DLAPI then DLAPI.DebugLog("Banker", "inventory scanned") end

    return items
end

--- Scan character's bank and returns the contents.
---@return table<string, number> items Map of hyperlinks of items and their count.
function ScanBank()
    local items = {}

    for tab = Enum.BagIndex.CharacterBankTab_1, Enum.BagIndex.CharacterBankTab_6 do
        for slot = 1, C_Container.GetContainerNumSlots(tab) do
            local itemInfo = C_Container.GetContainerItemInfo(tab, slot)
            if itemInfo then items[itemInfo.hyperlink] = (items[itemInfo.hyperlink] or 0) + itemInfo.stackCount end
        end
    end

    if DLAPI then DLAPI.DebugLog("Banker", "bank scanned") end

    return items
end

local function OnBankframeOpened()
    local bankItems = ScanBank()

    local charName = GetCharFullName()

    local charBank = STORAGE_STATE.addon.db.account.characters[charName].bank

    if not charBank then return end

    charBank.items = bankItems

    if DLAPI then DLAPI.DebugLog("Banker", "bank db updated") end
end

local function OnBankframeClosed() STORAGE_STATE.bankBagChanged = false end

local function OnBagUpdate(event, bagID)
    if bagID >= Enum.BagIndex.CharacterBankTab_1 and bagID <= Enum.BagIndex.CharacterBankTab_6 then
        STORAGE_STATE.bankBagChanged = true
        if DLAPI then DLAPI.DebugLog("Banker", "bank change detected") end
    end
end

function InitStorage(addon)
    if DLAPI then DLAPI.DebugLog("Banker", "init storage") end

    STORAGE_STATE.addon = addon

    addon:RegisterEvent("BANKFRAME_OPENED", OnBankframeOpened)
    addon:RegisterEvent("BANKFRAME_CLOSED", OnBankframeClosed)
    addon:RegisterEvent("BAG_UPDATE", OnBagUpdate)
    addon:RegisterEvent("BAG_UPDATE_DELAYED", function()
        if DLAPI then DLAPI.DebugLog("Banker", "updating storage data") end

        local fullName = GetCharFullName()
        ---@type banker.Character
        local char = STORAGE_STATE.addon.db.account.characters[fullName]

        char.inventory.items = ScanBags()

        if STORAGE_STATE.bankBagChanged then
            char.bank.items = ScanBank()
            STORAGE_STATE.bankBagChanged = false
        end
    end)

    InitStorageUI(addon)
end
