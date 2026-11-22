---@class banker.Account
---@field characters table<string, banker.Character>

---@class banker.Character
---@field wallet table<banker.Currency, number>
---@field sessions table<string, banker.Session>

---@class banker.Session
---@field total_diff number Total difference between the starting and current amount of money.
---@field diff table<banker.GoldCategory, number> Difference of money by category.

---@class banker.Color
---@field r number
---@field g number
---@field b number

-- TODO: have diff by category (trainer, proffession trainer, proffession supplies, etc.)
