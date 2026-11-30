-- ============================================================
-- STELLAR ENERGY - CENTRAL BALANCE CONFIGURATION
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- This is the single source of truth for every gameplay balance
-- number in Stellar Energy. Prototype files (reactors, heaters,
-- generators, fuel, recipes, technologies, fluids) and the runtime
-- GUI scripts read their values from here instead of hard-coding
-- them.
--
-- HOW TO USE:
--   local balance = require("config.balance")
--
-- EDITING RULES:
--   * Change a value here once; every prototype that uses it updates.
--   * Values shared between categories live in the SHARED sections
--     (steam / water / plasma / tiers) and are referenced, never
--     duplicated per level.
--   * Derived values (marked "DERIVED") are computed automatically at
--     the bottom of this file. Do NOT edit them by hand.
--   * Keep the MK1-MK4 sub-tables complete when adding a tier.
--
-- UNITS are documented next to every value.
-- ============================================================


-- ============================================================
-- 1. SHARED PHYSICAL CONSTANTS
-- ============================================================
--
-- These describe the working fluids and are reused by several
-- prototype categories. They are defined once to avoid drift.
-- ============================================================

local balance = {

  -- ----------------------------------------------------------
  -- STEAM (per-tier, separate fluids)
  -- Used by: plasma heaters (steam output) and industrial
  -- generators (steam input / energy calculation).
  -- Each tier has its own steam fluid with different temperature.
  -- ----------------------------------------------------------
  steam = {
    -- Heat capacity of steam in kJ per unit per degree Celsius.
    -- Factorio steam is 0.2 kJ/unit/C.
    -- Affects: steam energy per unit (derived).
    heat_capacity = 0.2,

    -- Reference temperature (degrees Celsius) for the Factorio
    -- steam energy formula. 15 C is the vanilla reference.
    -- Affects: steam energy per unit (derived).
    reference_temperature = 15,

    -- Per-tier steam temperatures (degrees Celsius).
    -- Calculated to deliver required energy per cycle with
    -- 200,000 steam units consumed over 15 seconds (900 ticks).
    -- MK1: 5 GW * 15s = 75 GJ -> 1890°C
    -- MK2: 10 GW * 15s = 150 GJ -> 3765°C
    -- MK3: 50 GW * 15s = 750 GJ -> 18765°C
    -- MK4: 500 GW * 15s = 7500 GJ -> 187515°C
    temperature = {
      mk1 = 1890,
      mk2 = 3765,
      mk3 = 18765,
      mk4 = 187515,
    },

    -- Steam consumption per cycle (15 seconds = 900 ticks).
    -- All tiers consume 200,000 steam units per cycle.
    consumption_per_cycle = 200000,

    -- Water returned per cycle (1% of steam consumed).
    -- 200,000 * 0.01 = 2,000 water per cycle.
    water_return_per_cycle = 2000,
  },

  -- ----------------------------------------------------------
  -- WATER
  -- Used by: plasma heaters (water input) and industrial
  -- generators (spent water output).
  -- ----------------------------------------------------------
  water = {
    -- Water temperature in degrees Celsius.
    -- Affects: generator spent_fluid.temperature (returned water),
    -- heater water minimum_input_temperature, and the steam
    -- reference temperature above.
    temperature = 15,

    -- Maximum water input temperature accepted by a heater (°C).
    -- Affects: heater.maximum_input_temperature.
    heater_max_input = 100,

    -- Water consumed per heater cycle (15 seconds).
    -- All tiers: 20,000 water per cycle.
    consumption_per_cycle = 20000,
  },

  -- ----------------------------------------------------------
  -- PLASMA (working fluid, shared by reactors/heaters/fluids)
  -- ----------------------------------------------------------
  plasma = {
    -- Default / cold plasma temperature in degrees Celsius.
    -- Affects: cold & hot fluid default_temperature, reactor
    -- minimum/maximum input temperature, heater spent (returned)
    -- plasma temperature.
    cold_temperature = 300,

    -- Temperature margin (°C) below a tier's maximum temperature
    -- that defines the usable / gas range.
    -- Affects: hot fluid gas_temperature (tier temp - margin) and
    -- heater minimum plasma input temperature (tier temp - margin).
    temperature_margin = 500,

    -- Heat capacity of plasma fluids in kJ per unit.
    -- Affects: cold & hot fluid heat_capacity.
    heat_capacity = "10kJ",

    -- Fluid buffer volumes (units).
    -- Affects: reactor input/output fluid boxes, heater water/
    -- steam/plasma fluid boxes, and the generator minimum buffer.
    reactor_buffer_volume = 2000,
    heater_buffer_volume = 10000,
    generator_min_buffer_volume = 10000,

    -- Generator buffer holds this many ticks of full-rate steam
    -- consumption (with the minimum volume above as a floor).
    generator_buffer_ticks = 10,

    -- Reactor cycle: all tiers identical.
    -- Cold plasma input: 2000 units per cycle (15s = 900 ticks).
    -- Hot plasma output: 10 units per cycle.
    -- Fuel cell: 1 per cycle.
    -- Power input (electric): 5/10/50/500 GW per tier.
    reactor_cycle_ticks = 900,
    reactor_cold_plasma_per_cycle = 2000,
    reactor_hot_plasma_per_cycle = 10,
    reactor_fuel_cells_per_cycle = 1,

    -- Heater cycle: all tiers identical.
    -- Hot plasma input: 10 units per cycle.
    -- Water input: 20,000 units per cycle.
    -- Cold plasma output: 1 unit per cycle.
    -- Steam output: 200,000 units per cycle (tier-specific steam).
    -- Thermal power: 5/10/50/500 GW per tier.
    heater_cycle_ticks = 900,
    heater_hot_plasma_per_cycle = 10,
    heater_water_per_cycle = 20000,
    heater_cold_plasma_return_per_cycle = 1,
    heater_steam_per_cycle = 200000,
  },

  -- ----------------------------------------------------------
  -- PER-TIER SHARED VALUES
  -- ------------------------------------------------------------
  -- Temperature and plasma throughput are identical across the
  -- reactor, heater and fluid of the same tier, so they live here
  -- once and are referenced by all three categories.
  --
  -- temperature  : tier plasma temperature (°C).
  --                Affects: reactor target/max temperature, heater
  --                hot plasma temperature, hot/cold fluid
  --                max_temperature.
  -- gas_temperature : derived as temperature - temperature_margin.
  -- ----------------------------------------------------------
  tiers = {
    mk1 = { temperature = 750300 },
    mk2 = { temperature = 1500300 },
    mk3 = { temperature = 7500300 },
    mk4 = { temperature = 75000300 },
  },

  -- Iteration order for the four tiers.
  level_order = { "mk1", "mk2", "mk3", "mk4" },


  -- ============================================================
  -- 2. PLASMA REACTORS MK1-MK4
  -- ============================================================
  --
  -- power_input : electrical input as a Factorio energy string.
  -- health      : maximum building health (HP).
  -- All tiers share identical cycle parameters (see plasma.* above).
  -- Temperature comes from `tiers`.
  -- ============================================================
  reactors = {
    mk1 = { power_input = "25MW", health = 5000 },
    mk2 = { power_input = "100MW", health = 6500 },
    mk3 = { power_input = "250MW", health = 8500 },
    mk4 = { power_input = "500MW", health = 11000 },
  },


  -- ============================================================
  -- 3. PLASMA HEATERS MK1-MK4
  -- ============================================================
  --
  -- power  : thermal power as a Factorio energy string.
  -- health : maximum building health (HP).
  -- All tiers share identical cycle parameters (see plasma.* above).
  -- Steam output temperature comes from `steam.temperature`.
  -- Hot plasma temperature comes from `tiers`.
  -- ============================================================
  heaters = {
    mk1 = { power = "5GW",   health = 4000 },
    mk2 = { power = "10GW",  health = 5500 },
    mk3 = { power = "50GW",  health = 7500 },
    mk4 = { power = "500GW", health = 10000 },
  },


  -- ============================================================
  -- 4. INDUSTRIAL GENERATORS MK1-MK4
  -- ============================================================
  --
  -- power         : maximum electrical output (energy string).
  --                 power_watts is DERIVED from this (see bottom).
  -- health        : maximum building health (HP).
  -- turbine_count : informational only; not used in calculations.
  --
  -- Steam consumption is DERIVED from power_watts and the steam
  -- energy constants. Do not edit steam usage independently.
  -- All tiers consume 200,000 steam per 15s cycle.
  -- Water returned: 2,000 per cycle (spent_fluid.amount = 0.01).
  -- ============================================================
  generators = {
    mk1 = { power = "5GW",   health = 4000,  turbine_count = 172 },
    mk2 = { power = "10GW",  health = 5500,  turbine_count = 430 },
    mk3 = { power = "50GW",  health = 7500,  turbine_count = 2150 },
    mk4 = { power = "500GW", health = 10000, turbine_count = 21500 },
  },


  -- ============================================================
  -- 5. FUEL CELLS MK1-MK4
  -- ============================================================
  --
  -- stack_size               : items per stack (shared by all tiers).
  -- acceleration_multiplier  : fuel acceleration multiplier.
  -- top_speed_multiplier     : fuel top speed multiplier.
  -- value                    : energy value per cell (energy string).
  -- ============================================================
  fuel = {
    stack_size = 50,
    acceleration_multiplier = 1,
    top_speed_multiplier = 1,

    mk1 = { value = "1GJ" },
    mk2 = { value = "5GJ" },
    mk3 = { value = "25GJ" },
    mk4 = { value = "100GJ" },
  },


  -- ============================================================
  -- 6. EMPTY FUEL CELL
  -- ============================================================
  --
  -- Produced in Assembling Machine 3 only.
  -- 60 seconds craft time.
  -- Ingredients: 500 steel-beam, 500 processing-unit,
  --              500 low-density-structure, 500 iron-plate, 500 copper-plate.
  -- ============================================================
  empty_fuel_cell = {
    craft_time = 60,
    ingredients = {
      { type = "item", name = "steel-beam",             amount = 500 },
      { type = "item", name = "processing-unit",        amount = 500 },
      { type = "item", name = "low-density-structure",  amount = 500 },
      { type = "item", name = "iron-plate",             amount = 500 },
      { type = "item", name = "copper-plate",           amount = 500 },
    },
    result_count = 1,
  },


  -- ============================================================
  -- 7. FILLED FUEL CELLS MK1-MK4
  -- ============================================================
  --
  -- Produced in Chemical Plant.
  -- 30 seconds craft time.
  -- All tiers: 100 cold plasma + 100 sulfuric-acid + 1 empty cell -> 1 filled cell.
  -- ============================================================
  filled_fuel_cell = {
    craft_time = 30,
    ingredients_per_tier = {
      mk1 = {
        { type = "fluid", name = "stellar-plasma-cold-mk1", amount = 100 },
        { type = "fluid", name = "sulfuric-acid",           amount = 100 },
        { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
      },
      mk2 = {
        { type = "fluid", name = "stellar-plasma-cold-mk2", amount = 100 },
        { type = "fluid", name = "sulfuric-acid",           amount = 100 },
        { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
      },
      mk3 = {
        { type = "fluid", name = "stellar-plasma-cold-mk3", amount = 100 },
        { type = "fluid", name = "sulfuric-acid",           amount = 100 },
        { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
      },
      mk4 = {
        { type = "fluid", name = "stellar-plasma-cold-mk4", amount = 100 },
        { type = "fluid", name = "sulfuric-acid",           amount = 100 },
        { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
      },
    },
    result_count = 1,
  },


  -- ============================================================
  -- 8. COLD PLASMA SEED RECIPES MK1-MK4
  -- ============================================================
  --
  -- Produced in Chemical Plant.
  -- 30 seconds craft time.
  -- Result: 100 cold plasma of corresponding tier.
  -- ============================================================
  cold_plasma_seed = {
    craft_time = 30,
    result_amount = 100,
    recipes = {
      mk1 = {
        ingredients = {
          { type = "fluid", name = "water",           amount = 500 },
          { type = "fluid", name = "petroleum-gas",   amount = 500 },
          { type = "item",  name = "copper-ore",      amount = 100 },
          { type = "item",  name = "sulfur",          amount = 100 },
          { type = "item",  name = "solid-fuel",      amount = 100 },
          { type = "item",  name = "nuclear-fuel",    amount = 100 },
        },
      },
      mk2 = {
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk1", amount = 100 },
          { type = "fluid", name = "petroleum-gas",           amount = 100 },
          { type = "item",  name = "uranium-fuel-cell",       amount = 20 },
        },
      },
      mk3 = {
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk2", amount = 100 },
          { type = "fluid", name = "petroleum-gas",           amount = 100 },
          { type = "item",  name = "uranium-fuel-cell",       amount = 20 },
          { type = "item",  name = "holmium-plate",           amount = 100 },
          { type = "item",  name = "tungsten-beam",           amount = 100 },
          { type = "item",  name = "carbon-fiber",            amount = 100 },
        },
      },
      mk4 = {
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk3", amount = 100 },
          { type = "fluid", name = "fluorine",                amount = 500 },
          { type = "item",  name = "fusion-fuel-cell",        amount = 20 },
          { type = "item",  name = "holmium-plate",           amount = 500 },
          { type = "item",  name = "tungsten-beam",           amount = 500 },
          { type = "item",  name = "carbon-fiber",            amount = 500 },
          { type = "item",  name = "lithium",                 amount = 500 },
        },
      },
    },
  },


  -- ============================================================
  -- 9. BUILDING RECIPES (reactor, heater, generator)
  -- ============================================================
  --
  -- Craft times and ingredients for building the machines.
  -- ============================================================
  building_recipes = {
    mk1 = {
      reactor = {
        energy_required = 40,
        ingredients = {
          { type = "item", name = "steel-plate",           amount = 120 },
          { type = "item", name = "processing-unit",       amount = 40 },
          { type = "item", name = "low-density-structure", amount = 40 },
          { type = "item", name = "engine-unit",           amount = 20 },
        },
        result_count = 1,
      },
      heater = {
        energy_required = 33,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 160 },
          { type = "item", name = "pipe",            amount = 50 },
          { type = "item", name = "processing-unit", amount = 60 },
          { type = "item", name = "heat-exchanger",  amount = 3 },
        },
        result_count = 1,
      },
      generator = {
        energy_required = 40,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 60 },
          { type = "item", name = "iron-gear-wheel", amount = 30 },
          { type = "item", name = "pipe",            amount = 30 },
          { type = "item", name = "processing-unit", amount = 20 },
        },
        result_count = 1,
      },
    },
    mk2 = {
      reactor = {
        energy_required = 50,
        ingredients = {
          { type = "item", name = "steel-plate",           amount = 180 },
          { type = "item", name = "processing-unit",       amount = 80 },
          { type = "item", name = "superconductor",        amount = 30 },
          { type = "item", name = "low-density-structure", amount = 80 },
        },
        result_count = 1,
      },
      heater = {
        energy_required = 41,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 220 },
          { type = "item", name = "pipe",            amount = 70 },
          { type = "item", name = "processing-unit", amount = 90 },
          { type = "item", name = "heat-exchanger",  amount = 4 },
        },
        result_count = 1,
      },
      generator = {
        energy_required = 50,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 80 },
          { type = "item", name = "iron-gear-wheel", amount = 40 },
          { type = "item", name = "pipe",            amount = 40 },
          { type = "item", name = "processing-unit", amount = 30 },
        },
        result_count = 1,
      },
    },
    mk3 = {
      reactor = {
        energy_required = 60,
        ingredients = {
          { type = "item", name = "tungsten-plate",     amount = 160 },
          { type = "item", name = "processing-unit",    amount = 160 },
          { type = "item", name = "superconductor",     amount = 80 },
          { type = "item", name = "carbon-fiber",       amount = 80 },
        },
        result_count = 1,
      },
      heater = {
        energy_required = 49,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 280 },
          { type = "item", name = "pipe",            amount = 90 },
          { type = "item", name = "processing-unit", amount = 120 },
          { type = "item", name = "heat-exchanger",  amount = 5 },
        },
        result_count = 1,
      },
      generator = {
        energy_required = 60,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 100 },
          { type = "item", name = "iron-gear-wheel", amount = 50 },
          { type = "item", name = "pipe",            amount = 50 },
          { type = "item", name = "processing-unit", amount = 40 },
        },
        result_count = 1,
      },
    },
    mk4 = {
      reactor = {
        energy_required = 70,
        ingredients = {
          { type = "item", name = "tungsten-plate",    amount = 260 },
          { type = "item", name = "quantum-processor", amount = 120 },
          { type = "item", name = "supercapacitor",    amount = 100 },
          { type = "item", name = "cryogenic-plant",   amount = 20 },
        },
        result_count = 1,
      },
      heater = {
        energy_required = 57,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 340 },
          { type = "item", name = "pipe",            amount = 110 },
          { type = "item", name = "processing-unit", amount = 150 },
          { type = "item", name = "heat-exchanger",  amount = 6 },
        },
        result_count = 1,
      },
      generator = {
        energy_required = 70,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 120 },
          { type = "item", name = "iron-gear-wheel", amount = 60 },
          { type = "item", name = "pipe",            amount = 60 },
          { type = "item", name = "processing-unit", amount = 50 },
        },
        result_count = 1,
      },
    },
  },


  -- ============================================================
  -- 10. TECHNOLOGIES MK1-MK4
  -- ============================================================
  --
  -- count       : number of science packs required.
  -- time        : research time in seconds.
  -- ingredients : science pack composition { {pack, amount}, ... }.
  --
  -- Prerequisites and unlock sequence stay in the technology
  -- prototype file so the progression order remains explicit.
  -- ============================================================
  technologies = {
    mk1 = {
      count = 1000,
      time = 30,
      ingredients = {
        { "automation-science-pack", 1 },
        { "logistic-science-pack",   1 },
        { "military-science-pack",   1 },
        { "chemical-science-pack",   1 },
        { "production-science-pack", 1 },
        { "utility-science-pack",    1 },
      },
    },
    mk2 = {
      count = 1500,
      time = 45,
      ingredients = {
        { "automation-science-pack", 1 },
        { "logistic-science-pack",   1 },
        { "chemical-science-pack",   1 },
        { "production-science-pack", 1 },
        { "utility-science-pack",    1 },
        { "space-science-pack",      1 },
      },
    },
    mk3 = {
      count = 2500,
      time = 60,
      ingredients = {
        { "automation-science-pack",      1 },
        { "logistic-science-pack",        1 },
        { "chemical-science-pack",        1 },
        { "production-science-pack",      1 },
        { "utility-science-pack",         1 },
        { "space-science-pack",           1 },
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
      },
    },
    mk4 = {
      count = 4000,
      time = 60,
      ingredients = {
        { "automation-science-pack",      1 },
        { "logistic-science-pack",        1 },
        { "chemical-science-pack",        1 },
        { "production-science-pack",      1 },
        { "utility-science-pack",         1 },
        { "space-science-pack",           1 },
        { "metallurgic-science-pack",     1 },
        { "electromagnetic-science-pack", 1 },
        { "agricultural-science-pack",    1 },
        { "cryogenic-science-pack",       1 },
      },
    },
  },


  -- ============================================================
  -- 11. FLUIDS
  -- ============================================================
  --
  -- Only balance numbers live here. Colors and visual settings
  -- stay in prototypes/fluids/plasma-fluids.lua.
  --
  -- Per-tier max_temperature comes from `tiers`.
  -- heat_capacity and default_temperature are shared (see `plasma`).
  -- gas_temperature for hot plasma is DERIVED (tier temp - margin).
  -- Steam fluids defined in `steam.temperature`.
  -- ============================================================
  fluids = {
    -- nothing extra beyond shared `plasma` + `tiers` + `steam`; kept for clarity
    -- and future per-fluid overrides.
  },

}


-- ============================================================
-- 12. DERIVED VALUES (computed automatically - do not edit)
-- ============================================================
--
-- These are calculated from the values above so that related
-- numbers can never drift out of sync.
-- ============================================================

-- Power string parser: "2GW" / "25MW" / "500kW" / "1000W" -> watts.
-- Accepts an optional decimal value (e.g. "2.5GW").
balance.power_units = {
  W = 1.0,
  kW = 1000.0,
  MW = 1000000.0,
  GW = 1000000000.0,
  TW = 1000000000000.0,
}

function balance.parse_power_watts(text)
  local value, unit = string.match(tostring(text), "^%s*([%d%.]+)%s*([kMGT]?W)%s*$")
  assert(value and unit, "config.balance: invalid power string '" .. tostring(text) .. "'")
  local multiplier = balance.power_units[unit]
  assert(multiplier, "config.balance: unknown power unit '" .. unit .. "'")
  return tonumber(value) * multiplier
end

-- Per-tier steam energy per unit (joules): (T - Tref) * heat_capacity * 1000
for _, suffix in ipairs(balance.level_order) do
  balance.steam[suffix] = balance.steam[suffix] or {}
  balance.steam[suffix].energy_per_unit =
    (balance.steam.temperature[suffix] - balance.steam.reference_temperature)
    * balance.steam.heat_capacity
    * 1000

  -- Power per steam unit per tick (watts): energy_per_unit * 60 ticks
  balance.steam[suffix].power_per_unit_per_tick =
    balance.steam[suffix].energy_per_unit * 60
end

-- Generator electrical output in watts, parsed from the power string.
for _, suffix in ipairs(balance.level_order) do
  local generator = balance.generators[suffix]
  generator.power_watts = balance.parse_power_watts(generator.power)
end

-- Reactor power input in watts.
for _, suffix in ipairs(balance.level_order) do
  local reactor = balance.reactors[suffix]
  reactor.power_input_watts = balance.parse_power_watts(reactor.power_input)
end

-- Heater thermal power in watts.
for _, suffix in ipairs(balance.level_order) do
  local heater = balance.heaters[suffix]
  heater.power_watts = balance.parse_power_watts(heater.power)
end

-- Derived plasma fluid usage per tick for reactor (cold plasma input).
-- 2000 units / 900 ticks = 2.222... per tick.
balance.plasma.reactor_cold_plasma_per_tick =
  balance.plasma.reactor_cold_plasma_per_cycle / balance.plasma.reactor_cycle_ticks

-- Derived plasma fluid usage per tick for reactor (hot plasma output).
-- 10 units / 900 ticks = 0.0111... per tick.
balance.plasma.reactor_hot_plasma_per_tick =
  balance.plasma.reactor_hot_plasma_per_cycle / balance.plasma.reactor_cycle_ticks

-- Derived heater fluid usage per tick.
balance.plasma.heater_hot_plasma_per_tick =
  balance.plasma.heater_hot_plasma_per_cycle / balance.plasma.heater_cycle_ticks
balance.plasma.heater_water_per_tick =
  balance.plasma.heater_water_per_cycle / balance.plasma.heater_cycle_ticks
balance.plasma.heater_cold_plasma_return_per_tick =
  balance.plasma.heater_cold_plasma_return_per_cycle / balance.plasma.heater_cycle_ticks
balance.plasma.heater_steam_per_tick =
  balance.plasma.heater_steam_per_cycle / balance.plasma.heater_cycle_ticks

-- Derived generator steam usage per tick.
-- 200000 units / 900 ticks = 222.222... per tick.
balance.steam.generator_steam_per_tick =
  balance.steam.consumption_per_cycle / balance.plasma.heater_cycle_ticks

-- Derived generator water return per tick (spent_fluid.amount).
-- Water return per steam unit = 2000 / 200000 = 0.01
balance.steam.generator_water_return_per_steam_unit =
  balance.steam.water_return_per_cycle / balance.steam.consumption_per_cycle


return balance