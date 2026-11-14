RGXAddon("Banker")({
    slash = "banker",
    minimap = false,
    db = {
        global = true,
        enabled = true,
        volume = 80,
    },
    -- every = {
    --     heartbeat = {
    --         30,
    --         function(self, timer)
    --             self.money = GetMoney()
    --         end,
    --     },
    -- },
    options = {
        General = {
            { toggle = "enabled", label = "Enable Addon" },
            { slider = "volume", label = "Volume", min = 0, max = 100, suffix = "%" },
        },
    },
    welcome = "loaded — /banker for options",
    onInit = function(addon)
        if DLAPI then DLAPI.DebugLog("Banker", "initializing") end

        if not addon.db.account then
            if DLAPI then DLAPI.DebugLog("Banker", "init account db") end

            ---@type banker.Account
            addon.db.account = { characters = {} }
        end

        local char_name, realm = UnitFullName("player")
        local full_name = string.join(" ", char_name, realm)

        if not addon.db.account.characters[full_name] then
            if DLAPI then DLAPI.DebugLog("Banker", "init character db") end

            addon.db.account.characters[full_name] = {
                wallet = {
                    [BankerCurrency.Gold] = GetMoney(),
                },
            }
        end

        ---@type banker.Session
        addon.session = {
            session_diff = 0,
        }

        local char = addon.db.account.characters[full_name]

        addon:After(2, function(self, _timer) char.wallet[BankerCurrency.Gold] = GetMoney() end)

        if DLAPI then DLAPI.DebugLog("Banker", SerializeTable(addon.db.account)) end

        if DLAPI then DLAPI.DebugLog("Banker", "registering events") end

        addon:RegisterEvent("PLAYER_MONEY", function()
            local new_value = GetMoney()
            local diff = new_value - char.wallet[BankerCurrency.Gold]

            char.wallet[BankerCurrency.Gold] = new_value
            addon.session.session_diff = addon.session.session_diff + diff

            if DLAPI then
                DLAPI.DebugLog(
                    "Banker",
                    "player money updated: %s (%s, total: %s)",
                    tostring(new_value),
                    tostring(diff),
                    tostring(addon.session.session_diff)
                )
            end
        end, 52)

        AttachGoldTooltip(
            ContainerFrameCombinedBags and ContainerFrameCombinedBags.MoneyFrame,
            addon.db.account,
            addon.session
        )

        -- GameTooltip:HookScript("OnShow", function(tooltip)
        --     -- if DLAPI then DLAPI.DebugLog("Banker", "tooltip: %s", SerializeTable(tooltip)) end
        -- end)
    end,
})
