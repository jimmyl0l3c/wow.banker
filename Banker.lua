RGXAddon("Banker")({
    slash = "banker",
    minimap = false,
    db = {
        global = true,
        enabled = true,
        enableStorage = false,
        anonymizeNames = false,
    },
    options = {
        General = {
            { toggle = "enabled", label = "Enable Addon" },
            { toggle = "enableStorage", label = "Enable Storage feature" },
            { toggle = "anonymizeNames", label = "Replace character names" },
        },
    },
    welcome = "loaded — /banker for options",
    onInit = function(addon)
        if DLAPI then DLAPI.DebugLog("Banker", "initializing") end

        MigrateBankerData(addon.db)

        if not addon.db.account then
            if DLAPI then DLAPI.DebugLog("Banker", "init account db") end

            ---@type banker.Account
            addon.db.account = { characters = {} }
        end

        local full_name = GetCharFullName()

        if not addon.db.account.characters[full_name] then
            if DLAPI then DLAPI.DebugLog("Banker", "init character db: %s", full_name) end

            addon.db.account.characters[full_name] = {
                wallet = {
                    [BankerCurrency.Gold] = GetMoney(),
                },
                sessions = {},

                inventory = {
                    items = {},
                    bags = {},
                    freeSlots = 0,
                },
                bank = {
                    items = {},
                    bags = {},
                    freeSlots = 0,
                },
            }
        end

        local session_name = GetSessionName()

        if not addon.db.account.characters[full_name].sessions[session_name] then
            if DLAPI then DLAPI.DebugLog("Banker", "init session: %s", session_name) end

            ---@type banker.Session
            addon.db.account.characters[full_name].sessions[session_name] = { total_diff = 0, diff = {} }
        end

        local char = addon.db.account.characters[full_name]
        local session = char.sessions[session_name]

        addon:After(2, function(self, _timer)
            char.wallet[BankerCurrency.Gold] = GetMoney()

            if addon.db.enableStorage then char.inventory.items = ScanBags() end
        end)

        if DLAPI then DLAPI.DebugLog("Banker", SerializeTable(addon.db.account)) end

        if DLAPI then DLAPI.DebugLog("Banker", "registering events") end

        addon:RegisterEvent("PLAYER_MONEY", function()
            local new_value = GetMoney()
            local diff = new_value - char.wallet[BankerCurrency.Gold]

            char.wallet[BankerCurrency.Gold] = new_value

            UpdateGoldDiff(addon.db, diff, GetGoldCategory())
        end)

        InitProfDetector(addon)

        if addon.db.enableStorage then InitStorage(addon) end

        local moneyFrame = ContainerFrameCombinedBags and ContainerFrameCombinedBags.MoneyFrame

        AttachGoldTooltip(moneyFrame, addon.db.account, session, session_name, addon.db.anonymizeNames)

        if addon.db.enableStorage then AttachStorageButton(moneyFrame) end
    end,
})
