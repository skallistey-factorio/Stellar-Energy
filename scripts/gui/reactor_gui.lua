local Common = require("scripts.gui.gui_common")

return Common.create({
  kind = "reactor",
  entity_type = "fusion-reactor",
  name_pattern = "^stellar%-plasma%-reactor%-mk[1-4]$",

  fluid_specs = {
    {
      name = "stellar-plasma-cold-mk1",
      label = "stellar-energy.gui-cold-plasma",
      section = "input",
      color = Common.FLUID_COLORS.cold
    },
    {
      name = "stellar-plasma-hot-mk1",
      label = "stellar-energy.gui-hot-plasma",
      section = "output",
      color = Common.FLUID_COLORS.hot
    }
  },

  power_mode = "reactor",
  reactor_power = {
    ["stellar-plasma-reactor-mk1"] = "25 MW",
    ["stellar-plasma-reactor-mk2"] = "100 MW",
    ["stellar-plasma-reactor-mk3"] = "250 MW",
    ["stellar-plasma-reactor-mk4"] = "500 MW"
  }
})
