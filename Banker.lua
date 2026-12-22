local addonName, Banker = ...

local addonPrefix = addonName .. "Ver"

local version = nil
local latest = nil

function Banker_OnAddonCompartmentClick()
    if not JLibSettings or not JLibSettings.category then return end
    Settings.OpenToCategory(JLibSettings.category:GetID())
end

JLib:Addon({
    name = addonName,
    db = {
        name = "BankerDB",
        migrations = BankerMigrations,
        defaults = BankerDefaults,
    },
    settings = {
        {
            label = "Enable Storage feature",
            key = "enableStorage",
            type = JLibEnum.SettingsFieldType.Bool,
            tooltip = "Enable the experimental storage feature.",
        },
        {
            label = "Disable error reporting",
            key = "disableErrorReporting",
            type = JLibEnum.SettingsFieldType.Bool,
            tooltip = "Do not ask for log export, when error occurs.",
            onUpdate = function(_, value) JLibLog:SetErrorReporting(not value) end,
        },
        {
            label = "Replace character names",
            key = "anonymizeNames",
            type = JLibEnum.SettingsFieldType.Bool,
            tooltip = "Replace names for screenshot purposes.",
        },
        {
            label = "Show session by char",
            key = "showSessionByChar",
            type = JLibEnum.SettingsFieldType.Bool,
            tooltip = "Show session summary by character.",
        },
        {
            label = "Global session by category",
            key = "globalSessionCategory",
            type = JLibEnum.SettingsFieldType.Bool,
            tooltip = "Calculate session by category across all characters.",
        },
    },
    onInit = function()
        local db = JLibDB.db.data

        if JLibDB.db.settings and JLibDB.db.settings.disableErrorReporting then JLibLog:SetErrorReporting(false) end

        if not db.account then
            JLibLog:Info({}, "init account db")

            ---@type banker.Account
            db.account = { characters = {} }
        end

        local fullName = JLibUtil.GetCharFullName()

        if not db.account.characters[fullName] then
            JLibLog:Info({}, "init character db: %s", fullName)

            db.account.characters[fullName] = {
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

        local session_name = BankerUtil.GetSessionName()

        if not db.account.characters[fullName].sessions[session_name] then
            JLibLog:Info({}, "init session: %s", session_name)

            db.account.characters[fullName].sessions[session_name] = BankerUtil.InitSession()
        end

        local char = db.account.characters[fullName]

        JLibLog:Debug({}, "registering events")

        JLib:RegisterEvent("PLAYER_MONEY", function(ctx, _)
            local new_value = GetMoney()
            local diff = new_value - char.wallet[BankerCurrency.Gold]

            char.wallet[BankerCurrency.Gold] = new_value

            BankerUtil.UpdateGoldDiff(ctx, db, diff, GetGoldCategory(ctx))
        end)

        InitProfDetector(db)

        if JLibDB.db.settings.enableStorage then InitStorage(db, JLibDB.db.settings) end

        local moneyFrame = ContainerFrameCombinedBags and ContainerFrameCombinedBags.MoneyFrame

        AttachGoldTooltip(moneyFrame, db.account, fullName)

        if JLibDB.db.settings.enableStorage then AttachStorageButton(moneyFrame) end

        local regPrefix = C_ChatInfo.RegisterAddonMessagePrefix(addonPrefix)
        if regPrefix ~= Enum.RegisterAddonMessagePrefixResult.Success then
            JLibLog:Error({}, "Could not register addon prefix, received: %d", regPrefix)
        end

        version = C_AddOns.GetAddOnMetadata(addonName, "Version") or "unknown"
        latest = version

        C_Timer.NewTicker(10, function() C_ChatInfo.SendAddonMessage(addonPrefix, version, "GUILD") end)
    end,
    events = {
        ["PLAYER_ENTERING_WORLD"] = function(ctx, _, isInitialLogin, isReloadingUI)
            local fullName = JLibUtil.GetCharFullName()
            local char = JLibDB.db.data.account.characters[fullName]

            JLibUtil.MergeTable(ctx, {
                ["isInitialLogin"] = isInitialLogin,
                ["isReloadingUI"] = isReloadingUI,
            })

            char.wallet[BankerCurrency.Gold] = GetMoney()
            if JLibDB.db.settings.enableStorage then char.inventory.items = ScanBags(ctx) end
        end,
        ["CHAT_MSG_ADDON"] = function(ctx, _, prefix, text)
            if prefix ~= addonPrefix then return end

            if not string.match(text, "%d+.%d+.%d+") then
                JLibLog:Warn(ctx, "Received invalid Banker version: '%s'", text)
                return
            end

            if text == latest then return end

            if JLibUtil.IsVersionNewer(version or "0.0.0", latest or "0.0.0") then
                JLibLog:Printf(
                    "Version |cff%s%s|r is available (you have |cff%s%s|r).",
                    "c4a7e7",
                    text,
                    "f6c177",
                    version
                )
                latest = text
            end
        end,
    },
})
