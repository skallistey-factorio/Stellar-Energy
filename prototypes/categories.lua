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
  -- Fuel categories for reactors (one per tier)
  { type = "fuel-category", name = "stellar-fusion-mk1" },
  { type = "fuel-category", name = "stellar-fusion-mk2" },
  { type = "fuel-category", name = "stellar-fusion-mk3" },
  { type = "fuel-category", name = "stellar-fusion-mk4" },
  -- Recipe categories for reactors (one per tier, to enforce correct fuel)
  { type = "recipe-category", name = "stellar-reactor-mk1" },
  { type = "recipe-category", name = "stellar-reactor-mk2" },
  { type = "recipe-category", name = "stellar-reactor-mk3" },
  { type = "recipe-category", name = "stellar-reactor-mk4" },
  -- Recipe category for empty fuel cell (Assembling Machine 3 only)
  { type = "recipe-category", name = "stellar-empty-fuel-cell" },
})