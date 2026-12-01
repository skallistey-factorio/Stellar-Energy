-- Patch vanilla assembling-machine-3 so the empty plasma fuel cell recipe
-- (category stellar-energy-assembly-3) can be crafted there exclusively.
local am3 = data.raw["assembling-machine"]["assembling-machine-3"]
if not am3 then
  error("Stellar Energy: base prototype 'assembling-machine-3' not found in data.raw")
end

local category = "stellar-energy-assembly-3"
local found = false
for _, existing in ipairs(am3.crafting_categories) do
  if existing == category then
    found = true
    break
  end
end
if not found then
  table.insert(am3.crafting_categories, category)
end
