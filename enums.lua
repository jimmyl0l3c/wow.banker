---@enum banker.DataObject
BankerDataObject = {
    Account = "Banker.Account",
}

---@enum banker.Currency
BankerCurrency = {
    Gold = "gold",
}

---@enum banker.Colors
ColorNames = {
    red = "Red",
    orange = "Orange",
    yellow = "Yellow",
    green = "Green",
    gray = "Gray",
}

Colors = {
    [ColorNames.red] = { r = 1, g = 0, b = 0 },
    [ColorNames.orange] = { r = 1, g = 0.5, b = 0 },
    [ColorNames.yellow] = { r = 1, g = 0.9, b = 0 },
    [ColorNames.green] = { r = 0, g = 1, b = 0 },
    [ColorNames.gray] = { r = 0.5, g = 0.5, b = 0.5 },
}
