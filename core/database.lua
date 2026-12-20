JLibDB = {}

--- Initialize database.
---@param dbName string
---@param defaults jlib.Database.Defaults
---@param migrationOpts jlib.Database.MigrationOpts
---@return jlib.Database.SavedVariables
function JLibDB:Init(dbName, defaults, migrationOpts)
    JLibLog:Info({}, "Initializing database %s.", dbName)

    _G[dbName] = _G[dbName] or {}
    local db = _G[dbName]

    db.settings = db.settings or {}
    db.meta = db.meta or {}
    db.data = db.data or {}

    self:ApplyMigrations(db, migrationOpts)

    JLibUtil.MergeTable(db, defaults)

    self.db = db

    JLibLog:Info({}, "Database %s initialized.", dbName)

    return self.db
end

--- Run unapplied data migrations.
---@param db jlib.Database.SavedVariables
---@param opts jlib.Database.MigrationOpts
function JLibDB:ApplyMigrations(db, opts)
    if not db.meta.dataVersion then db.meta.dataVersion = 0 end

    if next(db.data) == nil then
        JLibLog:Info({}, "Database is empty, skipping migrations.")
        -- NOTE: clean db, skip migrations
        return
    end

    if db.meta.dataVersion >= opts.dataVersion then
        JLibLog:Info({}, "Database structure is up-to-date.")
        return
    end

    for i = db.meta.dataVersion + 1, opts.dataVersion do
        JLibLog:Info({}, "Running data migration: %d", i)

        if opts.migrations[i] then opts.migrations[i](db) end
        db.meta.dataVersion = i
    end
end
