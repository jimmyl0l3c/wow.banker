---@diagnostic disable: inject-field
local ver = 1

local migrations = {
    [1] = function(db)
        ---@type banker.Account
        local account = db.account

        for _, char in pairs(account.characters) do
            for _, session in pairs(char.sessions) do
                if not session.diff then
                    session.diff = {
                        [BankerGoldCategory.Unknown] = session.session_diff or session.total_diff,
                    }
                end

                if not session.total_diff then
                    session.total_diff = session.session_diff
                    session.session_diff = nil
                end
            end
        end
    end,
}

function MigrateBankerData(db)
    if not db.data_version then db.data_version = 0 end

    if db.data_version >= ver then return end

    for i = db.data_version + 1, ver do
        if DLAPI then DLAPI.DebugLog("Banker", "running data migration: %d", i) end

        migrations[i](db)
        db.data_version = i
    end
end
