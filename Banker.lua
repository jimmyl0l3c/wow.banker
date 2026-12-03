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
        LOGGER:Debug("initializing")

        MigrateBankerData(addon.db)

        if not addon.db.account then
            LOGGER:Info("init account db")

            ---@type banker.Account
            addon.db.account = { characters = {} }
        end

        local fullName = GetCharFullName()

        if not addon.db.account.characters[fullName] then
            LOGGER:Info("init character db: %s", fullName)

            addon.db.account.characters[fullName] = {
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

        if not addon.db.account.characters[fullName].sessions[session_name] then
            LOGGER:Info("init session: %s", session_name)

            addon.db.account.characters[fullName].sessions[session_name] = InitSession()
        end

        local char = addon.db.account.characters[fullName]
        local session = char.sessions[session_name]

        addon:After(2, function(self, _timer)
            char.wallet[BankerCurrency.Gold] = GetMoney()

            if addon.db.enableStorage then char.inventory.items = ScanBags() end
        end)

        LOGGER:Debug(SerializeTable(addon.db.account))

        LOGGER:Debug("registering events")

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
