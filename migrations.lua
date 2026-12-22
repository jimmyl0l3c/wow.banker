---@diagnostic disable: inject-field

---@type jlib.Database.Defaults
BankerDefaults = {
    ---@type banker.Settings
    settings = {
        enableStorage = false,
        disableErrorReporting = false,
        anonymizeNames = false,
        showSessionByChar = true,
        globalSessionCategory = true,
    },
    ---@type banker.Database
    data = {
        account = { characters = {} },
    },
}

---@type jlib.Database.MigrationOpts
BankerMigrations = {
    dataVersion = 4,
    migrations = {
        [1] = function(db)
            ---@type banker.Account
            local account = db.account or db.data.account

            for _, char in pairs(account.characters) do
                for _, session in pairs(char.sessions) do
                    JLibUtil.RenameField(session, "session_diff", "total_diff")

                    if not session.diff then
                        session.diff = {
                            ["Unknown"] = session.total_diff,
                        }
                    end
                end
            end
        end,
        [2] = function(db)
            ---@type banker.Account
            local account = db.account or db.data.account

            for _, char in pairs(account.characters) do
                for _, session in pairs(char.sessions) do
                    JLibUtil.RenameField(session.diff, "ProffessionTrainer", BankerGoldCategory.ProfTrainer)
                    JLibUtil.RenameField(session.diff, "ProffesionSupplies", BankerGoldCategory.ProfSupply)
                end
            end
        end,
        [3] = function(db)
            ---@type banker.Account
            local account = db.account or db.data.account

            for _, char in pairs(account.characters) do
                char.inventory = {
                    items = {},
                    bags = {},
                    freeSlots = 0,
                }
                char.bank = {
                    items = {},
                    bags = {},
                    freeSlots = 0,
                }
            end
        end,
        [4] = function(db)
            ---@type banker.Account
            local account = db.account or db.data.account

            for _, char in pairs(account.characters) do
                for _, session in pairs(char.sessions) do
                    JLibUtil.RenameField(session.diff, "Unknown", BankerGoldCategory.Other)
                end
            end
        end,
    },
}
