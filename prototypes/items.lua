local reactor_icons = {
  [1] = "__stellar-energy__/graphics/icons/reactor.png",
  [2] = "__stellar-energy__/graphics/icons/reactor-MK2.png",
  [3] = "__stellar-energy__/graphics/icons/reactor-MK3.png",
  [4] = "__stellar-energy__/graphics/icons/reactor-MK4.png"
}
local heater_icons = {
  [1] = "__stellar-energy__/graphics/icons/heater-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/heater-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/heater-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/heater-icon-mk4.png"
}
local generator_icons = {
  [1] = "__stellar-energy__/graphics/icons/generator-icon-mk1.png",
  [2] = "__stellar-energy__/graphics/icons/generator-icon-mk2.png",
  [3] = "__stellar-energy__/graphics/icons/generator-icon-mk3.png",
  [4] = "__stellar-energy__/graphics/icons/generator-icon-mk4.png"
}
local items = {}
for level = 1, 4 do
  local suffix = "mk" .. level
  items[#items + 1] = {
    type = "item", name = "stellar-plasma-reactor-" .. suffix,
    icon = reactor_icons[level], icon_size = 128, subgroup = "stellar-energy",
    order = "a[plasma-reactor]-" .. level,
    place_result = "stellar-plasma-reactor-" .. suffix, stack_size = 1
  }
  items[#items + 1] = {
    type = "item", name = "stellar-plasma-heater-" .. suffix,
    icon = heater_icons[level], icon_size = 128, subgroup = "stellar-energy",
    order = "b[plasma-heater]-" .. level,
    place_result = "stellar-plasma-heater-" .. suffix, stack_size = 1
  }
  items[#items + 1] = {
    type = "item", name = "stellar-plasma-generator-" .. suffix,
    icon = generator_icons[level], icon_size = 128, subgroup = "stellar-energy",
    order = "d[plasma-generator]-" .. level,
    place_result = "stellar-plasma-generator-" .. suffix, stack_size = 1
  }
end
items[#items + 1] = {
  type = "item", name = "stellar-plasma-fuel-cell-empty",
  icon = "__stellar-energy__/graphics/icons/plasma-fuel-cell-empty.png",
  icon_size = 128, subgroup = "stellar-energy-fuel",
  order = "z[plasma-fuel-cell-empty]", stack_size = 50
}
items[#items + 1] = {
  type = "item", name = "stellar-starlight-collector",
  icon = "__stellar-energy__/graphics/icons/Starlight-Collector-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "e[starlight-collector]",
  place_result = "stellar-starlight-collector", stack_size = 10
}
items[#items + 1] = {
  type = "item", name = "stellar-starlight-processor",
  icon = "__stellar-energy__/graphics/icons/Starlight-Processor-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "f[starlight-processor]",
  place_result = "stellar-starlight-processor", stack_size = 10
}
items[#items + 1] = {
  type = "item", name = "stellar-concentrated-starlight-transmitter",
  icon = "__stellar-energy__/graphics/icons/Stellar-Concentrated-Starlight-Transmitter-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "g[starlight-transmitter]",
  place_result = "stellar-concentrated-starlight-transmitter", stack_size = 5
}
items[#items + 1] = {
  type = "item", name = "stellar-concentrated-starlight-receiver",
  icon = "__stellar-energy__/graphics/icons/Stellar-Concentrated-Starlight-Receiver-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "h[starlight-receiver]",
  place_result = "stellar-concentrated-starlight-receiver", stack_size = 5
}
items[#items + 1] = {
  type = "item", name = "stellar-orbit-starlight-transmitter",
  icon = "__stellar-energy__/graphics/icons/Stellar-Orbit-Starlight-Transmitter-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "i[planetary-starlight-transmitter]",
  place_result = "stellar-orbit-starlight-transmitter", stack_size = 5
}
items[#items + 1] = {
  type = "item", name = "stellar-planet-starlight-receiver",
  icon = "__stellar-energy__/graphics/icons/Stellar-Planet-Starlight-Receiver-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "j[planetary-starlight-receiver]",
  place_result = "stellar-planet-starlight-receiver", stack_size = 5
}
items[#items + 1] = {
  type = "item", name = "stellar-plasma-converter",
  icon = "__stellar-energy__/graphics/icons/Stellar-Plasma-Converter-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "k[stellar-plasma-converter]",
  place_result = "stellar-plasma-converter", stack_size = 5
}
items[#items + 1] = {
  type = "item", name = "stellar-plasma-generator",
  icon = "__stellar-energy__/graphics/icons/Stellar-Plasma-Generator-icon.png", icon_size = 256,
  subgroup = "stellar-energy", order = "l[stellar-plasma-generator]",
  place_result = "stellar-plasma-generator", stack_size = 10
}
items[#items + 1] = {
  type = "item", name = "stellar-station-construction-kit",
  icon = "__stellar-energy__/graphics/icons/Stellar-Station-Construction-Kit-icon.png",
  icon_size = 1024, subgroup = "stellar-energy",
  order = "z[stellar-station-construction-kit]", stack_size = 1,
  weight = 1 * tons
}
data:extend(items)
