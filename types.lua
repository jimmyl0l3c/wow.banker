---@class banker.Account
---@field characters table<string, banker.Character>

---@class banker.Character
---@field wallet table<banker.Currency, number>
---@field sessions table<string, banker.Session>

---@class banker.Session
---@field session_diff number Total difference between the starting and current amount of money.
---@field transactions banker.Transaction[]

---@class banker.Transaction
---@field timestamp string
---@field currency banker.Currency
---@field amount number
