local QBCore = exports['qb-core']:GetCoreObject()
local ActiveRentals = {}

local function randomPlate()
    return ('RENT%03d'):format(math.random(0, 999))
end

QBCore.Functions.CreateCallback('qb-carrental:server:rent', function(src, cb, data)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return cb(false, 'No player') end

    local citizenid = Player.PlayerData.citizenid
    if ActiveRentals[citizenid] then
        return cb(false, 'You already have a rental.')
    end

    local price   = tonumber(data.price)    or 0
    local deposit = tonumber(data.deposit)  or 0
    local ins     = tonumber(data.insurance) or 0

    local total = price + deposit + ins

    if Player.Functions.GetMoney('bank') >= total or Player.Functions.GetMoney('cash') >= total then
        local account = Player.Functions.GetMoney('bank') >= total and 'bank' or 'cash'
        Player.Functions.RemoveMoney(account, total, 'car-rental-fee')

        local plate = randomPlate()
        ActiveRentals[citizenid] = { plate = plate, deposit = deposit, insured = (ins > 0) }
        cb(true, nil, plate)
    else
        cb(false, 'Not enough money')
    end
end)

QBCore.Functions.CreateCallback('qb-carrental:server:return', function(src, cb, data)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return cb(nil, 'No player') end

    local citizenid = Player.PlayerData.citizenid
    local rental = ActiveRentals[citizenid]
    if not rental then
        return cb(nil, 'No active rental')
    end

    local plate = tostring(data.plate or '')
    if plate ~= rental.plate then
        return cb(nil, "Plate doesn't match the active rental")
    end

    local base = tonumber(data.baseBody or 1000.0)
    local curr = tonumber(data.body or base)
    local missing = math.max(0.0, base - curr)
    local ratio = missing / math.max(1.0, base)

    local deposit = rental.deposit or 0

    local damageCost = 0
    if Config.DamageTakesFromDeposit then
        damageCost = math.floor(deposit * ratio)
    end

    if rental.insured then
        if (Config.InsuranceMode or 'cap') == 'cap' then
            local cap = math.floor(deposit * (Config.InsuranceDamageCap or 0.25))
            damageCost = math.min(damageCost, cap)
        elseif Config.InsuranceMode == 'percent' then
            damageCost = math.floor(damageCost * (Config.InsuranceReductionPercent or 0.5))
        end
    end

    local refund = math.max(Config.MinimumRefund or 0, deposit - damageCost)

    local account = Config.RefundAccount or 'bank'
    if refund > 0 then
        Player.Functions.AddMoney(account, refund, 'car-rental-refund')
    end

    ActiveRentals[citizenid] = nil
    cb(refund, nil)
end)

AddEventHandler('QBCore:Server:OnPlayerDropped', function(src)
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local citizenid = Player.PlayerData.citizenid
    if ActiveRentals[citizenid] then
        ActiveRentals[citizenid] = nil
    end
end)