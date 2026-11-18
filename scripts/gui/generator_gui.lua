local Common = require("scripts.gui.gui_common")

return Common.create({
  kind = "turbine",
  entity_type = "generator",
  name_pattern = "^stellar%-plasma%-turbine%-mk[1-4]$",

  fluid_specs = {
    {
      name = "steam",
      label = "stellar-energy.gui-steam",
      section = "input",
      color = Common.FLUID_COLORS.steam
    }
  },

  power_mode = "turbine"
})
