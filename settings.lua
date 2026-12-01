-- Stellar Energy gameplay settings.
--
-- The plasma power balance can be played in two independent modes:
--   * easy -- the original, unchanged Stellar Energy balance.
--   * hard -- a more demanding plasma economy with a large cold-plasma
--             cost per reactor cycle.
--
-- This is a startup setting because the chosen mode changes prototype
-- balance values (reactor / heater throughput) and enables a dedicated
-- runtime mechanic. All reads of this setting go through
-- config.balance (balance.mode / balance.active); no other file checks
-- the setting directly.

data:extend({
  {
    type = "string-setting",
    name = "stellar-energy-balance-mode",
    setting_type = "startup",
    default_value = "easy",
    allowed_values = { "easy", "hard" },
    order = "se-balance-1"
  }
})