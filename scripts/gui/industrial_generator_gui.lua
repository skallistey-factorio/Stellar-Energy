local Common = require("scripts.gui.gui_common")

return Common.create({
  kind = "generator",
  entity_type = "generator",
  name_pattern = "^stellar%-plasma%-generator%-mk[1-4]$",

  fluid_specs = {
    {
      name = "steam",
      label = "stellar-energy.gui-steam",
      section = "input",
      color = Common.FLUID_COLORS.steam
    },
    {
      name = "water",
      label = "stellar-energy.gui-water",
      section = "output",
      color = Common.FLUID_COLORS.water
    }
  },

  power_mode = "turbine"
})
