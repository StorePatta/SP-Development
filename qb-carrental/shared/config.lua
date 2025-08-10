Config = {}

-- Core settings
Config.UseTarget = true
Config.RefundAccount = 'bank' -- Cash or Bank
Config.GiveKeys = true
Config.ForfeitOnQuit = true

-- If you want a timer tweak the number below
Config.DefaultMinutes = 0

-- Insurance
Config.InsurancePrice = 500           -- how much the player pays up-front for insurance
Config.InsuranceMode = 'cap'          -- 'cap' (cap max loss) or 'percent' (reduce damage by %)
Config.InsuranceDamageCap = 0.25
Config.InsuranceReductionPercent = 0.5

-- Damage/refund settings
Config.DamageTakesFromDeposit = true
Config.MinimumRefund = 0

-- Rental Locations
Config.Locations = {
    {
        label = 'City Rentals',
        coords = vector3(109.4996, -1090.6735, 28.31),
        heading = 343.5676,
        ped = { model = 'u_m_m_bankman' }, -- Change to your own ped / keep as it is
        spawn = {
            vector4(111.4489, -1081.1375, 29.1924, 341.0955) -- location of the " rental man "
        },

        -- where you want the players to return the vehicles
        returnZone = {
            center = vector3(109.3473, -1090.6002, 29.3025),
            radius = 8.0
        },

        -- change to whatever cars you want
        vehicles = { 
            { label = 'Bmw M8 (Super)',   model = 'Bmwm8',   price = 500,  deposit = 2000 },
            { label = 'Panto (Micro)',      model = 'panto',    price = 350,  deposit = 1500 },
            { label = 'Faggio (Scooter)',   model = 'faggio',   price = 200,  deposit = 800  },
            { label = 'Buffalo S (Sport)',  model = 'buffalo2', price = 1200, deposit = 5000 }
        }
    }
}