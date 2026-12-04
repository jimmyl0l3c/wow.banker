JLibDB = {}

--- Initialize database.
---@param dbName string
---@param defaults jlib.Database.Defaults
---@param migrationOpts jlib.Database.MigrationOpts
function JLibDB:Init(dbName, defaults, migrationOpts)
    JLibLog:Info("Initializing database %s.", dbName)

    _G[dbName] = _G[dbName] or {}
    local db = _G[dbName]

    db.settings = db.settings or {}
    db.meta = db.meta or {}
    db.data = db.data or {}

    self:ApplyMigrations(db, migrationOpts)

    -- TODO: add defaults to db

    self.db = db

    JLibLog:Info("Database %s initialized.", dbName)
end

--- Run unapplied data migrations.
---@param db jlib.Database.SavedVariables
---@param opts jlib.Database.MigrationOpts
function JLibDB:ApplyMigrations(db, opts)
    if not db.meta.dataVersion then db.meta.dataVersion = 0 end

    if next(db.data) == nil then
        JLibLog:Info("Database is empty, skipping migrations.")
        -- NOTE: clean db, skip migrations
        return
    end

    if db.meta.dataVersion >= opts.dataVersion then
        JLibLog:Info("Database structure is up-to-date.")
        return
    end

    for i = db.meta.dataVersion + 1, opts.dataVersion do
        JLibLog:Info("Running data migration: %d", i)

        if opts.migrations[i] then opts.migrations[i](db) end
        db.meta.dataVersion = i
    end
end

--- Migrate data from RGX database to JLibDB.
function JLibDB:MigrateFromRGX(dbName)
    local db = _G[dbName]

    if not db or not db.profiles or not db.profiles.Default then return end

    JLibLog:Warn("Migrating database from RGX structure.")

    ---@type banker.DB
    local profile = db.profiles.Default

    if not profile then return {} end

    ---@type jlib.Database.SavedVariables
    _G[dbName] = {
        meta = {
            ---@diagnostic disable-next-line: undefined-field
            dataVersion = profile.data_version or 0,
        },
        settings = {
            enableStorage = profile.enableStorage or false,
            anonymizeNames = profile.anonymizeNames or false,
        },
        data = {
            account = profile.account,
        },
    }
end

JLibDB.Util = {}

--- Rename field in a table (replace old with new, remove old).
---@param tbl table table to update
---@param old_name string old/current name of the field
---@param new_name string new name of the field
function JLibDB.Util:RenameField(tbl, old_name, new_name)
    if not tbl[old_name] then return end

    tbl[new_name] = tbl[old_name]
    tbl[old_name] = nil
end
