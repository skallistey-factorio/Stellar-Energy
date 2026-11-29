local Constants = {}

Constants.FRAME_NAME = "stellar-energy-unified-gui"
Constants.UPDATE_INTERVAL = 15
Constants.MAX_FLUID_ROWS = 8
Constants.DEFAULT_FRAME_WIDTH = 1000

Constants.FLUID_COLORS = {
  hot = {r = 0.25, g = 0.9, b = 1.0},
  cold = {r = 0.22, g = 0.35, b = 0.85},
  water = {r = 0.2, g = 0.55, b = 1.0},
  steam = {r = 0.85, g = 0.95, b = 1.0},
  fuel = {r = 0.95, g = 0.7, b = 0.15},
  generic = {r = 0.6, g = 0.8, b = 0.6},
}

Constants.SECTION_ORDER = {
  "input",
  "output",
  "fuel",
  "power",
  "temperature",
  "performance",
  "custom",
}

return Constants