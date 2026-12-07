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
  -- STEAM
  -- Used by: plasma heaters (steam output) and industrial
  -- generators (steam input / energy calculation).
  -- ----------------------------------------------------------
  steam = {
    -- Operating steam temperature per tier in degrees Celsius.
    temperatures = {
      mk1 = 500,
      mk2 = 700,
      mk3 = 1000,
      mk4 = 1500,
    },

    -- Reference temperature (degrees Celsius) for the Factorio
    -- steam energy formula. 15 C is the vanilla reference.
    reference_temperature = 15,

    -- Heat capacity of steam in kJ per unit per degree Celsius.
    heat_capacity = 0.2,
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
  -- plasma_usage : legacy Easy Mode plasma throughput (units/tick).
  --                Hard Mode uses explicit cycle quantities below.
  -- ----------------------------------------------------------
  tiers = {
    mk1 = { temperature = 12000, plasma_usage = 0.2845 },
    mk2 = { temperature = 14000, plasma_usage = 1.2200 },
    mk3 = { temperature = 16000, plasma_usage = 5.3420 },
    mk4 = { temperature = 18000, plasma_usage = 23.7200 },
  },

  -- Iteration order for the four tiers.
  level_order = { "mk1", "mk2", "mk3", "mk4" },


  -- ============================================================
  -- 2. PLASMA REACTORS MK1-MK4
  -- ============================================================
  --
  -- power_input : electrical input as a Factorio energy string.
  -- health      : maximum building health (HP).
  -- Temperature and plasma throughput come from `tiers`.
  -- ============================================================
  reactors = {
    mk1 = { power_input = "25MW",  health = 5000 },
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
  -- Hot plasma temperature and plasma throughput come from `tiers`.
  -- Steam output temperature comes from `steam.temperature`.
  -- ============================================================
  heaters = {
    mk1 = { power = "2GW",   health = 4000 },
    mk2 = { power = "10GW",  health = 5500 },
    mk3 = { power = "50GW",  health = 7500 },
    mk4 = { power = "250GW", health = 10000 },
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
  -- ============================================================
  generators = {
    mk1 = { power = "5GW",   health = 4000,  turbine_count = 172 },
    mk2 = { power = "10GW",  health = 5500,  turbine_count = 430 },
    mk3 = { power = "50GW",  health = 7500,  turbine_count = 1074 },
    mk4 = { power = "500GW", health = 10000, turbine_count = 2685 },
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
  -- 6. RECIPES MK1-MK4
  -- ============================================================
  --
  -- Every ingredient amount, product amount and craft time is
  -- defined here. The recipe prototype file only assembles
  -- prototypes from these numbers.
  --
  -- Each recipe entry:
  --   energy_required : craft time in seconds.
  --   ingredients     : list of { type, name, amount }.
  --   results         : item result amount (1) OR, for `seed`,
  --                     the produced cold-plasma fluid amount.
  --
  -- `seed` produces the cold plasma fluid of the same tier; the
  -- fluid name is filled in by the prototype from the tier.
  -- ============================================================
  recipes = {

    -- ---------------- MK1 ----------------
    mk1 = {
      reactor = {
        energy_required = 40,
        ingredients = {
          { type = "item", name = "steel-plate",           amount = 120 },
          { type = "item", name = "processing-unit",       amount = 40 },
          { type = "item", name = "low-density-structure", amount = 40 },
          { type = "item", name = "engine-unit",           amount = 20 },
        },
        results = 1,
      },
      heater = {
        energy_required = 33,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 160 },
          { type = "item", name = "pipe",            amount = 50 },
          { type = "item", name = "processing-unit", amount = 60 },
          { type = "item", name = "heat-exchanger",  amount = 3 },
        },
        results = 1,
      },
      generator = {
        energy_required = 40,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 60 },
          { type = "item", name = "iron-gear-wheel", amount = 30 },
          { type = "item", name = "pipe",            amount = 30 },
          { type = "item", name = "processing-unit", amount = 20 },
        },
        results = 1,
      },
      fuel = {
        energy_required = 16,
        ingredients = {
          { type = "item", name = "uranium-235",     amount = 1 },
          { type = "item", name = "processing-unit", amount = 5 },
          { type = "item", name = "steel-plate",     amount = 10 },
          { type = "item", name = "sulfur",          amount = 10 },
        },
        results = 1,
      },
      seed = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "water",  amount = 500 },
          { type = "fluid", name = "petroleum-gas", amount = 500 },
          { type = "item",  name = "copper-ore",     amount = 100 },
          { type = "item",  name = "sulfur",         amount = 100 },
          { type = "item",  name = "solid-fuel",     amount = 100 },
          { type = "item",  name = "nuclear-fuel",   amount = 100 },
        },
        results = 100,
      },
      refill = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk1", amount = 100 },
          { type = "fluid", name = "sulfuric-acid", amount = 100 },
          { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
        },
        results = 1,
      },
    },

    -- ---------------- MK2 ----------------
    mk2 = {
      reactor = {
        energy_required = 50,
        ingredients = {
          { type = "item", name = "steel-plate",           amount = 180 },
          { type = "item", name = "processing-unit",       amount = 80 },
          { type = "item", name = "superconductor",        amount = 30 },
          { type = "item", name = "low-density-structure", amount = 80 },
        },
        results = 1,
      },
      heater = {
        energy_required = 41,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 220 },
          { type = "item", name = "pipe",            amount = 70 },
          { type = "item", name = "processing-unit", amount = 90 },
          { type = "item", name = "heat-exchanger",  amount = 4 },
        },
        results = 1,
      },
      generator = {
        energy_required = 50,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 80 },
          { type = "item", name = "iron-gear-wheel", amount = 40 },
          { type = "item", name = "pipe",            amount = 40 },
          { type = "item", name = "processing-unit", amount = 30 },
        },
        results = 1,
      },
      fuel = {
        energy_required = 20,
        ingredients = {
          { type = "item", name = "stellar-plasma-fuel-mk1", amount = 1 },
          { type = "item", name = "processing-unit",         amount = 8 },
          { type = "item", name = "steel-plate",             amount = 15 },
          { type = "item", name = "superconductor",          amount = 8 },
        },
        results = 1,
      },
      seed = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk1", amount = 100 },
          { type = "fluid", name = "petroleum-gas", amount = 100 },
          { type = "item",  name = "uranium-fuel-cell", amount = 20 },
        },
        results = 100,
      },
      refill = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk2", amount = 100 },
          { type = "fluid", name = "sulfuric-acid", amount = 100 },
          { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
        },
        results = 1,
      },
    },

    -- ---------------- MK3 ----------------
    mk3 = {
      reactor = {
        energy_required = 60,
        ingredients = {
          { type = "item", name = "tungsten-plate",     amount = 160 },
          { type = "item", name = "processing-unit",    amount = 160 },
          { type = "item", name = "superconductor",     amount = 80 },
          { type = "item", name = "carbon-fiber",       amount = 80 },
        },
        results = 1,
      },
      heater = {
        energy_required = 49,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 280 },
          { type = "item", name = "pipe",            amount = 90 },
          { type = "item", name = "processing-unit", amount = 120 },
          { type = "item", name = "heat-exchanger",  amount = 5 },
        },
        results = 1,
      },
      generator = {
        energy_required = 60,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 100 },
          { type = "item", name = "iron-gear-wheel", amount = 50 },
          { type = "item", name = "pipe",            amount = 50 },
          { type = "item", name = "processing-unit", amount = 40 },
        },
        results = 1,
      },
      fuel = {
        energy_required = 24,
        ingredients = {
          { type = "item", name = "stellar-plasma-fuel-mk2", amount = 1 },
          { type = "item", name = "processing-unit",         amount = 11 },
          { type = "item", name = "tungsten-plate",          amount = 20 },
          { type = "item", name = "superconductor",          amount = 11 },
          { type = "item", name = "carbon-fiber",            amount = 20 },
        },
        results = 1,
      },
      seed = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk2", amount = 100 },
          { type = "fluid", name = "petroleum-gas", amount = 100 },
          { type = "item",  name = "uranium-fuel-cell", amount = 20 },
          { type = "item",  name = "holmium-plate",     amount = 100 },
          { type = "item",  name = "tungsten-plate",    amount = 100 },
          { type = "item",  name = "carbon-fiber",      amount = 100 },
        },
        results = 100,
      },
      refill = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk3", amount = 100 },
          { type = "fluid", name = "sulfuric-acid", amount = 100 },
          { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
        },
        results = 1,
      },
    },

    -- ---------------- MK4 ----------------
    mk4 = {
      reactor = {
        energy_required = 70,
        ingredients = {
          { type = "item", name = "tungsten-plate",    amount = 260 },
          { type = "item", name = "quantum-processor", amount = 120 },
          { type = "item", name = "supercapacitor",    amount = 100 },
          { type = "item", name = "cryogenic-plant",   amount = 20 },
        },
        results = 1,
      },
      heater = {
        energy_required = 57,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 340 },
          { type = "item", name = "pipe",            amount = 110 },
          { type = "item", name = "processing-unit", amount = 150 },
          { type = "item", name = "heat-exchanger",  amount = 6 },
        },
        results = 1,
      },
      generator = {
        energy_required = 70,
        ingredients = {
          { type = "item", name = "steel-plate",     amount = 120 },
          { type = "item", name = "iron-gear-wheel", amount = 60 },
          { type = "item", name = "pipe",            amount = 60 },
          { type = "item", name = "processing-unit", amount = 50 },
        },
        results = 1,
      },
      fuel = {
        energy_required = 28,
        ingredients = {
          { type = "item", name = "stellar-plasma-fuel-mk3", amount = 1 },
          { type = "item", name = "processing-unit",         amount = 14 },
          { type = "item", name = "tungsten-plate",          amount = 25 },
          { type = "item", name = "superconductor",          amount = 14 },
          { type = "item", name = "carbon-fiber",            amount = 25 },
          { type = "item", name = "quantum-processor",       amount = 10 },
        },
        results = 1,
      },
      seed = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk3", amount = 100 },
          { type = "fluid", name = "fluorine", amount = 500 },
          { type = "item",  name = "fusion-power-cell", amount = 20 },
          { type = "item",  name = "holmium-plate",     amount = 500 },
          { type = "item",  name = "tungsten-plate",    amount = 500 },
          { type = "item",  name = "carbon-fiber",      amount = 500 },
          { type = "item",  name = "lithium",           amount = 500 },
        },
        results = 100,
      },
      refill = {
        energy_required = 30,
        ingredients = {
          { type = "fluid", name = "stellar-plasma-cold-mk4", amount = 100 },
          { type = "fluid", name = "sulfuric-acid", amount = 100 },
          { type = "item",  name = "stellar-plasma-fuel-cell-empty", amount = 1 },
        },
        results = 1,
      },
    },
    empty_cell = {
      energy_required = 60,
      ingredients = {
        { type = "item", name = "steel-plate",             amount = 500 },
        { type = "item", name = "processing-unit",        amount = 500 },
        { type = "item", name = "low-density-structure", amount = 500 },
        { type = "item", name = "iron-plate",            amount = 500 },
        { type = "item", name = "copper-plate",          amount = 500 },
      },
      results = 1,
    },
    starlight_collector = {
      energy_required = 60,
      ingredients = {
        { type = "item", name = "steel-plate", amount = 100 },
        { type = "item", name = "processing-unit", amount = 50 },
        { type = "item", name = "low-density-structure", amount = 50 },
        { type = "item", name = "electric-engine-unit", amount = 20 },
      },
      results = 1,
    },
    starlight_processor = {
      energy_required = 90,
      ingredients = {
        { type = "item", name = "steel-plate", amount = 150 },
        { type = "item", name = "processing-unit", amount = 100 },
        { type = "item", name = "low-density-structure", amount = 100 },
        { type = "item", name = "superconductor", amount = 50 },
      },
      results = 1,
    },
    starlight_transmitter = {
      energy_required = 120,
      ingredients = {
        { type = "item", name = "steel-plate", amount = 200 },
        { type = "item", name = "processing-unit", amount = 120 },
        { type = "item", name = "low-density-structure", amount = 100 },
        { type = "item", name = "superconductor", amount = 80 },
      },
      results = 1,
    },
    starlight_receiver = {
      energy_required = 100,
      ingredients = {
        { type = "item", name = "steel-plate", amount = 150 },
        { type = "item", name = "processing-unit", amount = 100 },
        { type = "item", name = "low-density-structure", amount = 80 },
        { type = "item", name = "superconductor", amount = 60 },
      },
      results = 1,
    },
    stellar_plasma_generator = {
      energy_required = 120,
      ingredients = {
        { type = "item", name = "steel-plate", amount = 300 },
        { type = "item", name = "processing-unit", amount = 200 },
        { type = "item", name = "tungsten-plate", amount = 200 },
        { type = "item", name = "superconductor", amount = 200 },
        { type = "item", name = "quantum-processor", amount = 50 },
        { type = "item", name = "low-density-structure", amount = 100 },
      },
      results = 1,
    },
    stellar_plasma_converter = {
      energy_required = 90,
      ingredients = {
        { type = "item", name = "steel-plate", amount = 300 },
        { type = "item", name = "processing-unit", amount = 200 },
        { type = "item", name = "tungsten-plate", amount = 200 },
        { type = "item", name = "holmium-plate", amount = 200 },
        { type = "item", name = "carbon-fiber", amount = 200 },
        { type = "item", name = "lithium", amount = 200 },
        { type = "item", name = "superconductor", amount = 100 },
      },
      results = 1,
    },
    stellar_plasma = {
      energy_required = 60,
      ingredients = {
        { type = "fluid", name = "stellar-concentrated-starlight", amount = 10 },
        { type = "item", name = "tungsten-plate", amount = 500 },
        { type = "item", name = "holmium-plate", amount = 500 },
        { type = "item", name = "carbon-fiber", amount = 500 },
        { type = "item", name = "lithium", amount = 500 },
      },
      results = 1,
    },
  },


  -- ============================================================
  -- 7. TECHNOLOGIES MK1-MK4
  -- ============================================================
  --
  -- count       : number of science packs required.
  -- time        : research time in seconds.
  -- ingredients : science pack composition { {pack, amount}, ... }.
  --
  -- Prerequisites and unlock sequence stay in the technology
  -- prototype file so the progression order remains explicit.
  -- ============================================================
  starlight_collector_technology = "space-platform",

  -- Internal starlight units delivered each second while a collector and
  -- processor are physically touching. No energy is banked in transit.
  starlight_transfer = { units_per_second = 10 },

  -- Interworld concentrated-starlight transmission. Loss is calculated
  -- from the route distance between Stellar Station and the receiver.
  -- Stellar Plasma is a very high-density working fluid. One unit
  -- carries roughly 59.1 TJ at the configured working temperature.
  stellar_plasma = {
    temperature = 1000,
    reference_temperature = 15,
    heat_capacity_joules_per_degree = 60000000000,
  },

  stellar_plasma_generator = {
    power = "1TW",
    health = 10000,
    buffer_volume = 1000,
  },

  planetary_starlight_transmission = {
    units_per_second = 500,
    efficiency = 0.60,
  },

  starlight_transmission = {
    units_per_second = 100,
    loss_per_100_km = 1,
    max_loss_percent = 99,
  },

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
  -- 8. FLUIDS
  -- ============================================================
  --
  -- Only balance numbers live here. Colors and visual settings
  -- stay in prototypes/fluids/plasma-fluids.lua.
  --
  -- Per-tier max_temperature comes from `tiers`.
  -- heat_capacity and default_temperature are shared (see `plasma`).
  -- gas_temperature for hot plasma is DERIVED (tier temp - margin).
  -- ============================================================
  fluids = {
    -- nothing extra beyond shared `plasma` + `tiers`; kept for clarity
    -- and future per-fluid overrides.
  },

}


-- ============================================================
-- 8b. BALANCE MODES (Easy / Hard)
-- ============================================================
--
-- Two independent balance presets, selected by the player through
-- the `stellar-energy-balance-mode` startup setting. Every
-- mode-dependent value is resolved here, so the rest of the mod
-- (prototypes and runtime scripts) never reads the setting directly.
--
-- easy : the original, unchanged Stellar Energy balance. The reactor
--        and heater use the shared per-tier plasma throughput from
--        `tiers` with the native 1:1 fusion-reactor conversion.
-- hard : a more demanding plasma economy. A hidden fixed-recipe core
--        consumes 2000 cold plasma + 1 fuel cell and outputs 10 hot
--        plasma after 15 seconds. The heater consumes 10 hot plasma
--        over 10 seconds.
-- ============================================================

balance.modes = {
  easy = {
    -- Easy reuses the shared `tiers` throughput; no overrides needed.
  },
  hard = {
    -- Hard Mode reactor core is a fixed-recipe machine:
    -- 2000 cold plasma + 1 fuel cell -> 10 hot plasma in 15 seconds.
    reactor_cold_plasma_per_cycle = 2000,
    reactor_hot_plasma_per_cycle  = 10,
    reactor_cycle_seconds         = 15,

    -- Heater consumes 10 hot plasma in 10 s (1 unit/s).
    heater_hot_plasma_per_cycle   = 10,
    heater_cycle_seconds          = 10,

    -- Hard-mode plasma energy extraction. These effectivity values preserve
    -- each heater's existing rated thermal power while consuming 1 plasma/s.
    heater_effectivity = {
      mk1 = 17.094017094,
      mk2 = 72.992700730,
      mk3 = 318.471337580,
      mk4 = 1412.429378531,
    },
  },
}

-- Resolve the active mode once, at load time, from the startup setting.
-- Falls back to "easy" when the setting is missing or invalid (old saves,
-- other mods). This is the single source of truth for the active mode.
function balance.resolve_mode()
  local requested = nil
  local ok = pcall(function()
    local setting = settings.startup["stellar-energy-balance-mode"]
    requested = setting and setting.value
  end)
  if ok and requested and balance.modes[requested] then
    return requested
  end
  return "easy"
end

balance.mode = balance.resolve_mode()
balance.active = balance.modes[balance.mode]

-- Native visible-shell max_fluid_usage (units/tick).
-- Easy uses the original per-tier throughput. In Hard Mode the visible
-- shell has no pipe connections; the hidden recipe core handles conversion.
function balance.reactor_max_fluid_usage(suffix)
  if balance.mode == "hard" then
    return 1
  end
  return balance.tiers[suffix].plasma_usage
end

-- Heater hot-plasma consumption (units/tick) for the active mode.
function balance.heater_fluid_usage_per_tick(suffix)
  if balance.mode == "hard" then
    local hard = balance.modes.hard
    return hard.heater_hot_plasma_per_cycle
      / (hard.heater_cycle_seconds * 60)
  end
  return balance.tiers[suffix].plasma_usage
end

-- Fuel-cell item prototype values remain unchanged in both modes.
-- Hard Mode consumes the cell as a recipe ingredient, not as burner fuel.
function balance.fuel_value(suffix)
  return balance.fuel[suffix].value
end

-- Plasma energy extraction multiplier for the active mode.
-- Easy keeps the original 1:1 energy extraction. Hard preserves each
-- heater's existing rated power while consuming 1 hot plasma per second.
function balance.heater_effectivity(suffix)
  if balance.mode == "hard" then
    return balance.modes.hard.heater_effectivity[suffix]
  end
  return 1
end

-- Hard Mode recipe input rate, exposed to the reactor GUI as throughput.
-- Easy Mode reports the existing native reactor rate.
function balance.reactor_cold_plasma_per_tick(suffix)
  if balance.mode == "hard" then
    local hard = balance.modes.hard
    return hard.reactor_cold_plasma_per_cycle
      / (hard.reactor_cycle_seconds * 60)
  end
  return balance.tiers[suffix].plasma_usage
end


-- ============================================================
-- 9. DERIVED VALUES (computed automatically - do not edit)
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

-- Energy per unit of steam per tier (joules): (T - Tref) * heat_capacity * 1000
balance.steam.energy_per_unit = {}
balance.steam.power_per_unit_per_tick = {}
for _, suffix in ipairs(balance.level_order) do
  local temp = balance.steam.temperatures[suffix]
  local energy = (temp - balance.steam.reference_temperature) * balance.steam.heat_capacity * 1000
  balance.steam.energy_per_unit[suffix] = energy
  balance.steam.power_per_unit_per_tick[suffix] = energy * 60
end

-- Stellar Plasma Generator rated output in watts.
balance.stellar_plasma_generator.power_watts =
  balance.parse_power_watts(balance.stellar_plasma_generator.power)

-- Generator electrical output in watts, parsed from the power string.
for _, suffix in ipairs(balance.level_order) do
  local generator = balance.generators[suffix]
  generator.power_watts = balance.parse_power_watts(generator.power)
end


return balance