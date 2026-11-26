---@diagnostic disable: inject-field
local ver = 3

--- Rename field in a table (replace old with new, remove old).
---@param tbl table table to update
---@param old_name string old/current name of the field
---@param new_name string new name of the field
local function renameField(tbl, old_name, new_name)
    if not tbl[old_name] then return end

    tbl[new_name] = tbl[old_name]
    tbl[old_name] = nil
end

local migrations = {
    [1] = function(db)
        ---@type banker.Account
        local account = db.account

        for _, char in pairs(account.characters) do
            for _, session in pairs(char.sessions) do
                renameField(session, "session_diff", "total_diff")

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
                renameField(session.diff, "ProffessionTrainer", BankerGoldCategory.ProfTrainer)
                renameField(session.diff, "ProffesionSupplies", BankerGoldCategory.ProfSupply)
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
}

function MigrateBankerData(db)
    if not db.data_version then db.data_version = 0 end

    if not db.account then
        -- NOTE: clean db, skip migrations
        return
    end

    if db.data_version >= ver then return end

    for i = db.data_version + 1, ver do
        if DLAPI then DLAPI.DebugLog("Banker", "running data migration: %d", i) end

        migrations[i](db)
        db.data_version = i
    end
end
