-- Technology icons: MK1-MK4
local technology_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}

local techs = {
  {
    level = 1,
    name = "stellar-plasma-mk1",
    prerequisites = {"nuclear-power"},
    count = 1000,
    time = 30,
    ingredients = {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"military-science-pack", 1},
      {"chemical-science-pack", 1},
      {"production-science-pack", 1},
      {"utility-science-pack", 1}
    }
  },
  {
    level = 2,
    name = "stellar-plasma-mk2",
    prerequisites = {"stellar-plasma-mk1", "space-science-pack"},
    count = 1500,
    time = 45,
    ingredients = {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"chemical-science-pack", 1},
      {"production-science-pack", 1},
      {"utility-science-pack", 1},
      {"space-science-pack", 1}
    }
  },
  {
    level = 3,
    name = "stellar-plasma-mk3",
    prerequisites = {
      "stellar-plasma-mk2",
      "planet-discovery-vulcanus",
      "planet-discovery-fulgora",
      "planet-discovery-gleba"
    },
    count = 2500,
    time = 60,
    ingredients = {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"chemical-science-pack", 1},
      {"production-science-pack", 1},
      {"utility-science-pack", 1},
      {"space-science-pack", 1},
      {"metallurgic-science-pack", 1},
      {"electromagnetic-science-pack", 1},
      {"agricultural-science-pack", 1}
    }
  },
  {
    level = 4,
    name = "stellar-plasma-mk4",
    prerequisites = {
      "stellar-plasma-mk3",
      "planet-discovery-aquilo"
    },
    count = 4000,
    time = 60,
    ingredients = {
      {"automation-science-pack", 1},
      {"logistic-science-pack", 1},
      {"chemical-science-pack", 1},
      {"production-science-pack", 1},
      {"utility-science-pack", 1},
      {"space-science-pack", 1},
      {"metallurgic-science-pack", 1},
      {"electromagnetic-science-pack", 1},
      {"agricultural-science-pack", 1},
      {"cryogenic-science-pack", 1}
    }
  }
}

local technologies = {}

for _, tech in ipairs(techs) do
  local suffix = "mk" .. tech.level

  technologies[#technologies + 1] = {
    type = "technology",
    name = tech.name,

    -- Индивидуальная иконка технологии по уровню MK1-MK4
    icon = technology_icons[tech.level],
    icon_size = 128,

    order = "z[stellar-energy]-" .. tech.level,
    prerequisites = tech.prerequisites,

    effects = {
      {type = "unlock-recipe", recipe = "stellar-plasma-reactor-" .. suffix},
      {type = "unlock-recipe", recipe = "stellar-plasma-heater-" .. suffix},
      {type = "unlock-recipe", recipe = "stellar-plasma-generator-" .. suffix},
      {type = "unlock-recipe", recipe = "stellar-plasma-fuel-" .. suffix},
      {type = "unlock-recipe", recipe = "stellar-plasma-seed-" .. suffix}
    },

    unit = {
      count = tech.count,
      ingredients = tech.ingredients,
      time = tech.time
    }
  }
end

data:extend(technologies)