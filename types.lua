---@class banker.Settings
---@field enableStorage boolean
---@field disableErrorReporting boolean
---@field anonymizeNames boolean
---@field showSessionByChar boolean
---@field globalSessionCategory boolean

---@class banker.Database
---@field account banker.Account

---@class banker.Account
---@field characters table<string, banker.Character>

---@class banker.Character
---@field wallet table<banker.Currency, number>
---@field sessions table<string, banker.Session>
---@field inventory banker.Storage
---@field bank banker.Storage

---@class banker.Session
---@field total_diff number Total difference between the starting and current amount of money.
---@field diff table<banker.GoldCategory, number> Difference of money by category.

---@class banker.Storage
---@field items table<string, number>
---@field bags banker.Bag[]
---@field freeSlots number

---@class banker.Bag
---@field name string
---@field slots number
---@field type banker.BagType

---@class banker.StorageUI.Item
---@field ref string
---@field name string
---@field count number

---@class banker.StorageUI.SourcedItem : banker.StorageUI.Item
---@field sources banker.StorageUI.ItemSource[]

---@class banker.StorageUI.ItemSource : banker.StorageUI.Item
---@field char string
---@field type string

---@class banker.Color
---@field r number
---@field g number
---@field b number
