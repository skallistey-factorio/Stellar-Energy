data:extend({
  {
    type = "item-group",
    name = "stellar-energy",
    icon = "__stellar-energy__/graphics/icons/reactor.png",
    icon_size = 128,
    order = "z[stellar-energy]"
  },
  {
    type = "item-subgroup",
    name = "stellar-energy",
    group = "stellar-energy",
    order = "z[stellar-energy]"
  },
  {
    type = "item-subgroup",
    name = "stellar-energy-fuel",
    group = "intermediate-products",
    order = "z[stellar-energy-fuel]"
  },
  { type = "fuel-category", name = "stellar-fusion-mk1" },
  { type = "fuel-category", name = "stellar-fusion-mk2" },
  { type = "fuel-category", name = "stellar-fusion-mk3" },
  { type = "fuel-category", name = "stellar-fusion-mk4" },
  { type = "recipe-category", name = "stellar-plasma-reactor" },
  { type = "recipe-category", name = "stellar-energy-assembly-3" },
  { type = "recipe-category", name = "stellar-energy-conversion" },
  { type = "fuel-category", name = "stellar-maintenance" },
  { type = "recipe-category", name = "stellar-maintenance" }
})
