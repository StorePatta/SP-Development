local QBCore = exports['qb-core']:GetCoreObject()

local ActiveRental = nil

local function drawText3D(coords, text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextScale(0.32, 0.32)
    SetTextColour(255, 255, 255, 215)
    SetTextEntry('STRING')
    SetTextCentre(1)
    AddTextComponentString(text)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

local function getFreeSpawn(loc)
    for _, v in ipairs(loc.spawn) do
        local veh = GetClosestVehicle(v.x, v.y, v.z, 2.5, 0, 71)
        if veh == 0 then
            return v
        end
    end
    return loc.spawn[1]
end

local function openMenu(locIndex)
    local loc = Config.Locations[locIndex]
    local menu = {
        { header = (loc.label or 'Rental') .. ' — Rentals', isMenuHeader = true }
    }

    for _, veh in ipairs(loc.vehicles) do
        menu[#menu+1] = {
            header = veh.label,
            txt = ('Fee: $%d  | Deposit: $%d | Insurance: $%d'):format(veh.price, veh.deposit, Config.InsurancePrice or 0),
            params = { event = 'qb-carrental:client:rent', args = { locIndex = locIndex, model = veh.model, price = veh.price, deposit = veh.deposit, insurance = Config.InsurancePrice or 0 } }
        }
    end

    if ActiveRental then
        menu[#menu+1] = { header = '—', isMenuHeader = true }
        menu[#menu+1] = {
            header = 'Return Current Rental',
            txt = 'Refund deposit (minus damage) and end rental',
            params = { event = 'qb-carrental:client:return' }
        }
    end

    exports['qb-menu']:openMenu(menu)
end

RegisterNetEvent('qb-carrental:client:rent', function(data)
    if ActiveRental then
        QBCore.Functions.Notify('You already have an active rental.', 'error')
        return
    end

    local loc = Config.Locations[data.locIndex]
    if not loc then return QBCore.Functions.Notify('Invalid rental location', 'error') end

    local spawn = getFreeSpawn(loc)

    local takeInsurance = false
    if Config.InsurancePrice and Config.InsurancePrice > 0 and GetResourceState('qb-input') == 'started' then
        local dialog = exports['qb-input']:ShowInput({
            header = 'Insurance Option',
            submitText = 'Confirm',
            inputs = {
                { text = 'Add insurance for $'..Config.InsurancePrice..' (y/n)?', name = 'choice', type = 'text' }
            }
        })
        if dialog and dialog.choice and string.lower(dialog.choice) == 'y' then
            takeInsurance = true
        end
    end

    data.insurance = takeInsurance and Config.InsurancePrice or 0

    QBCore.Functions.TriggerCallback('qb-carrental:server:rent', function(success, msg, plate)
        if not success then
            QBCore.Functions.Notify(msg or 'Payment failed', 'error')
            return
        end

        local model = joaat(data.model)
        RequestModel(model)
        local waited = 0
        while not HasModelLoaded(model) and waited < 10000 do Wait(10) waited = waited + 10 end
        if not HasModelLoaded(model) then
            QBCore.Functions.Notify('Failed to load vehicle model.', 'error')
            return
        end

        local veh = CreateVehicle(model, spawn.x, spawn.y, spawn.z, spawn.w, true, false)
        SetVehicleOnGroundProperly(veh)
        SetVehicleNumberPlateText(veh, plate)
        SetVehicleEngineOn(veh, true, true, false)
        SetVehicleDirtLevel(veh, 0.0)

        Entity(veh).state.rentalBaseBody = GetVehicleBodyHealth(veh)
        Entity(veh).state.isRental = true
        Entity(veh).state.insurancePaid = takeInsurance

        if Config.GiveKeys and GetResourceState('qb-vehiclekeys') == 'started' then
            TriggerEvent('vehiclekeys:client:SetOwner', plate)
        end

        TaskWarpPedIntoVehicle(PlayerPedId(), veh, -1)

        ActiveRental = {
            plate = plate,
            locationIndex = data.locIndex,
            entity = veh,
            insurance = takeInsurance
        }

        QBCore.Functions.Notify('Rental started. '..(takeInsurance and 'Insurance purchased.' or 'No insurance.'), 'success', 7000)
    end, data)
end)

RegisterNetEvent('qb-carrental:client:return', function()
    if not ActiveRental then
        QBCore.Functions.Notify('No active rental to return.', 'error')
        return
    end

    local veh = ActiveRental.entity and DoesEntityExist(ActiveRental.entity) and ActiveRental.entity or GetVehiclePedIsIn(PlayerPedId(), false)
    if veh == 0 then
        QBCore.Functions.Notify('You must be in your rental vehicle to return it.', 'error')
        return
    end

    local plate = QBCore.Functions.GetPlate(veh)
    if plate ~= ActiveRental.plate then
        QBCore.Functions.Notify("That's not your rental vehicle.", 'error')
        return
    end

    local body = GetVehicleBodyHealth(veh)
    local baseBody = Entity(veh).state.rentalBaseBody or 1000.0
    local insured = Entity(veh).state.insurancePaid or false

    QBCore.Functions.TriggerCallback('qb-carrental:server:return', function(refunded, msg)
        if refunded == nil then
            QBCore.Functions.Notify(msg or 'Return failed', 'error')
            return
        end

        QBCore.Functions.Notify(('Returned. Deposit refund: $%d'):format(refunded), refunded > 0 and 'success' or 'error', 7000)

        TaskLeaveVehicle(PlayerPedId(), veh, 0)
        Wait(1000)
        SetEntityAsMissionEntity(veh, true, true)
        DeleteVehicle(veh)

        ActiveRental = nil
    end, { plate = plate, body = body, baseBody = baseBody, insurance = insured })
end)

local function spawnPedAndTarget(locIndex)
    local loc = Config.Locations[locIndex]
    if not loc or not loc.ped or not loc.ped.model then return end

    local model = joaat(loc.ped.model)
    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) and timeout < 5000 do Wait(10) timeout = timeout + 10 end
    if not HasModelLoaded(model) then
        print('[qb-carrental] Failed to load ped model:', loc.ped.model)
        return
    end

    local ped = CreatePed(4, model, loc.coords.x, loc.coords.y, loc.coords.z, loc.heading or 0.0, false, false)
    FreezeEntityPosition(ped, true)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)

    if Config.UseTarget and GetResourceState('qb-target') == 'started' then
        exports['qb-target']:AddTargetEntity(ped, {
            options = {
                {
                    type = 'client',
                    icon = 'fas fa-car',
                    label = 'Rent a Vehicle',
                    action = function() openMenu(locIndex) end
                },
                {
                    type = 'client',
                    icon = 'fas fa-undo',
                    label = 'Return Rental',
                    action = function() TriggerEvent('qb-carrental:client:return') end
                }
            },
            distance = 2.5
        })
    else
        print('[qb-carrental] qb-target not running or UseTarget=false.')
    end
end

CreateThread(function()
    if not Config or not Config.Locations then
        print('[qb-carrental] Config.Locations missing.')
        return
    end
    for i = 1, #Config.Locations do
        spawnPedAndTarget(i)
    end
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    if not Config or not Config.Locations then return end
    for i = 1, #Config.Locations do
        spawnPedAndTarget(i)
    end
end)
