-- Add stellar-empty-fuel-cell recipe category to Assembling Machine 3 only
if data.raw["assembling-machine"]["assembling-machine-3"] then
  local am3 = data.raw["assembling-machine"]["assembling-machine-3"]
  am3.crafting_categories = am3.crafting_categories or {}
  local has_category = false
  for _, cat in ipairs(am3.crafting_categories) do
    if cat == "stellar-empty-fuel-cell" then
      has_category = true
      break
    end
  end
  if not has_category then
    am3.crafting_categories[#am3.crafting_categories + 1] = "stellar-empty-fuel-cell"
  end
end

-- Compatibility: ensure assembling-machine-1 and -2 do NOT have this category
for _, name in ipairs({"assembling-machine-1", "assembling-machine-2"}) do
  if data.raw["assembling-machine"][name] then
    local am = data.raw["assembling-machine"][name]
    am.crafting_categories = am.crafting_categories or {}
    for i = #am.crafting_categories, 1, -1 do
      if am.crafting_categories[i] == "stellar-empty-fuel-cell" then
        table.remove(am.crafting_categories, i)
      end
    end
  end
end