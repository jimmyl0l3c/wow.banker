---@diagnostic disable: inject-field

-- --- Rename field in a table (replace old with new, remove old).
-- ---@param tbl table table to update
-- ---@param old_name string old/current name of the field
-- ---@param new_name string new name of the field
-- local function renameField(tbl, old_name, new_name)
--     if not tbl[old_name] then return end
--
--     tbl[new_name] = tbl[old_name]
--     tbl[old_name] = nil
-- end

BankerDefaults = {
    settings = {
        enableStorage = false,
        anonymizeNames = false,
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
                    JLibDB.Util:RenameField(session, "session_diff", "total_diff")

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
                    JLibDB.Util:RenameField(session.diff, "ProffessionTrainer", BankerGoldCategory.ProfTrainer)
                    JLibDB.Util:RenameField(session.diff, "ProffesionSupplies", BankerGoldCategory.ProfSupply)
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
