---@enum banker.DataObject
BankerDataObject = {
    Account = "Banker.Account",
}

---@enum banker.Currency
BankerCurrency = {
    Gold = "gold",
}

---@enum banker.GoldCategory
BankerGoldCategory = {
    ClassTrainer = "ClassTrainer",
    ProfTrainer = "ProfessionTrainer",
    ProfSupply = "ProfessionSupplies",
    Auction = "Auction",
    Taxi = "Taxi",
    Vendor = "Vendor",
    Mail = "Mail",
    Trade = "Trade",
    Quests = "Quests",
    Loot = "Loot",
    Unknown = "Unknown",
}

---@enum banker.BagType
BankerBagType = {
    -- TODO: change the values
    Generic = "generic",
    Reagent = "reagent",
    Quiver = "arrows",
    Ammo = "ammo",
}

---@enum banker.MoneyOrderOfMagnitude
MoneyOrderOfMagnitude = {
    Copper = 1,
    Silver = 100,
    Gold = 10000,
}

---@enum banker.ColorName
ColorNames = {
    red = "Red",
    orange = "Orange",
    yellow = "Yellow",
    green = "Green",
    gray = "Gray",
}

---@type table<banker.ColorName, banker.Color>
Colors = {
    [ColorNames.red] = { r = 1, g = 0.2, b = 0.2 },
    [ColorNames.orange] = { r = 1, g = 0.5, b = 0 },
    [ColorNames.yellow] = { r = 1, g = 0.9, b = 0 },
    [ColorNames.green] = { r = 0, g = 1, b = 0 },
    [ColorNames.gray] = { r = 0.5, g = 0.5, b = 0.5 },
}
