local Common = require("scripts.gui.gui_common")

return Common.create({
  kind = "heater",
  entity_type = "boiler",
  name_pattern = "^stellar%-plasma%-heater%-mk[1-4]$",

  fluid_specs = {
    {
      name = "water",
      label = "stellar-energy.gui-water",
      section = "input",
      color = Common.FLUID_COLORS.water
    },
    {
      name = "stellar-plasma-hot-mk1",
      label = "stellar-energy.gui-hot-plasma",
      section = "input",
      color = Common.FLUID_COLORS.hot
    },
    {
      name = "steam",
      label = "stellar-energy.gui-steam",
      section = "output",
      color = Common.FLUID_COLORS.steam
    },
    {
      name = "stellar-plasma-cold-mk1",
      label = "stellar-energy.gui-cold-plasma",
      section = "output",
      color = Common.FLUID_COLORS.cold
    }
  },

  power_mode = "heater"
})
