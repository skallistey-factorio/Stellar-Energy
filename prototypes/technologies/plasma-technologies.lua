-- Technology icons: MK1-MK4
local technology_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}

local balance = require("config.balance")

-- Unlock / dependency sequence stays here so progression order is
-- explicit. Science pack counts, research time and pack composition
-- come from config.balance.technologies.
local prerequisites = {
  mk1 = {"nuclear-power"},
  mk2 = {"stellar-plasma-mk1", "space-science-pack"},
  mk3 = {
    "stellar-plasma-mk2",
    "planet-discovery-vulcanus",
    "planet-discovery-fulgora",
    "planet-discovery-gleba"
  },
  mk4 = {
    "stellar-plasma-mk3",
    "planet-discovery-aquilo"
  }
}

local technologies = {}

for index, suffix in ipairs(balance.level_order) do
  local config = balance.technologies[suffix]

  local effects = {
    {type = "unlock-recipe", recipe = "stellar-plasma-reactor-" .. suffix},
    {type = "unlock-recipe", recipe = "stellar-plasma-heater-" .. suffix},
    {type = "unlock-recipe", recipe = "stellar-plasma-generator-" .. suffix},
    {type = "unlock-recipe", recipe = "stellar-plasma-fuel-" .. suffix},
    {type = "unlock-recipe", recipe = "stellar-plasma-seed-" .. suffix},
    {type = "unlock-recipe", recipe = "stellar-reactor-process-" .. suffix},
  }

  -- Empty fuel cell unlocked with MK1
  if suffix == "mk1" then
    effects[#effects + 1] = {type = "unlock-recipe", recipe = "stellar-plasma-fuel-cell-empty"}
  end

  technologies[#technologies + 1] = {
    type = "technology",
    name = "stellar-plasma-" .. suffix,

    -- Индивидуальная иконка технологии по уровню MK1-MK4
    icon = technology_icons[index],
    icon_size = 128,

    order = "z[stellar-energy]-" .. index,
    prerequisites = prerequisites[suffix],

    effects = effects,

    unit = {
      count = config.count,
      ingredients = config.ingredients,
      time = config.time
    }
  }
end

data:extend(technologies)