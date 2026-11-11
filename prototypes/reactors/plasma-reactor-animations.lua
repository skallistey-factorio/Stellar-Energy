local graphics_path = "__stellar-energy__/graphics/entities/reactor/"

local function animation(name, filename, frame_count, line_length, extra)
  local result = {
    type = "animation",
    name = name,
    filename = graphics_path .. filename,
    width = 640,
    height = 640,
    scale = 0.5,
    frame_count = frame_count,
    line_length = line_length,
    animation_speed = 0.5,
    priority = "high"
  }
  if extra then
    for key, value in pairs(extra) do result[key] = value end
  end
  return result
end

data:extend({
  animation("stellar-energy-reactor-plasma-empty", "plasma-empty.png", 1, 1),
  animation("stellar-energy-reactor-plasma-idle", "plasma-idle-sheet.png", 32, 8),
  animation("stellar-energy-reactor-plasma-generating", "plasma-generating-sheet.png", 32, 8, {
    draw_as_glow = true,
    blend_mode = "additive"
  }),
  animation("stellar-energy-reactor-coils-glow", "coils-glow-sheet.png", 16, 8, {
    draw_as_glow = true,
    blend_mode = "additive"
  })
})
