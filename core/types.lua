---@class jlib.AddonOpts
---@field name string
---@field db jlib.Database.InitOpts?
---@field onInit fun()?
---@field events table<string, fun(ctx: table<string, any>, event: string, ...)>?
---@field settings jlib.Settings.Field[]?

---@class jlib.Database.InitOpts
---@field name string
---@field migrations jlib.Database.MigrationOpts
---@field defaults jlib.Database.Defaults

---@class jlib.Database.SavedVariables
---@field meta jlib.Database.Metadata
---@field settings table<string, any>
---@field data table<any, any>

---@class jlib.Database.Metadata
---@field dataVersion number

---@class jlib.Database.Defaults
---@field settings table<string, any>?
---@field data table<any, any>?

---@class jlib.Database.MigrationOpts
---@field dataVersion number
---@field migrations table<number, fun(db: table<string, any>)>

---@class jlib.Log.DB
---@field logs table<string, jlib.Log.Record[]>

---@class jlib.Log.Record
---@field timestamp string
---@field level jlib.Log.Level
---@field message string
---@field ctx table<string, string|number|boolean>

---@class jlib.Settings.RegisterOpts
---@field addonName string
---@field db jlib.Database.SavedVariables
---@field defaults table<string, any>?
---@field fields jlib.Settings.Field[]

---@class jlib.Settings.Field
---@field label string
---@field key string
---@field type jlib.Enum.SettingsFieldType
---@field tooltip string?
---@field onUpdate fun(setting, value)?
