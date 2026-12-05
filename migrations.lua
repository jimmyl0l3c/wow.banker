---@diagnostic disable: inject-field

BankerDefaults = {
    settings = {
        enableStorage = false,
        anonymizeNames = false,
        showSessionByChar = true,
        globalSessionCategory = true,
    },
    data = {
        ---@type banker.Account
        account = { characters = {} },
    },
}

BankerMigrations = {
    dataVersion = 3,
    migrations = {
        [1] = function(db)
            ---@type banker.Account
            local account = db.account

            for _, char in pairs(account.characters) do
                for _, session in pairs(char.sessions) do
                    JLibUtil.RenameField(session, "session_diff", "total_diff")

                    if not session.diff then
                        session.diff = {
                            [BankerGoldCategory.Unknown] = session.total_diff,
                        }
                    end
                end
            end
        end,
        [2] = function(db)
            ---@type banker.Account
            local account = db.account

            for _, char in pairs(account.characters) do
                for _, session in pairs(char.sessions) do
                    JLibUtil.RenameField(session.diff, "ProffessionTrainer", BankerGoldCategory.ProfTrainer)
                    JLibUtil.RenameField(session.diff, "ProffesionSupplies", BankerGoldCategory.ProfSupply)
                end
            end
        end,
        [3] = function(db)
            ---@type banker.Account
            local account = db.account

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
    },
}
