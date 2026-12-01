-- ============================================================
-- STELLAR ENERGY - HARD MODE REACTOR CORE MANAGEMENT
-- Factorio 2.1 + Space Age
-- ============================================================
--
-- The visible fusion-reactor remains the player's reactor shell.
-- Hard Mode attaches one invisible assembling-machine core to it.
--
-- The core runs a fixed native recipe:
--   2000 cold plasma + 1 matching fuel cell
--       -> 10 hot plasma in 15 seconds.
--
-- This is a real Factorio crafting recipe, not a Lua timer and not
-- native fusion-reactor 1:1 conversion. The recipe engine handles
-- exact ingredient consumption, cycle time, output blocking and power.
--
-- The hidden core uses the same pipe connection positions and electric
-- network position as the visible shell. It is not selectable, buildable,
-- blueprintable or deconstructable by the player.
-- ============================================================

local balance = require("config.balance")

local hard_mode = {}

local SHELL_PATTERN = "^stellar%-plasma%-reactor%-mk[1-4]$"
local CORE_PREFIX = "stellar-plasma-reactor-core-"

local function is_shell(entity)
  return entity
    and entity.valid
    and entity.type == "fusion-reactor"
    and entity.name:match(SHELL_PATTERN) ~= nil
end

local function core_name_for(shell)
  local suffix = shell.name:match("(mk[1-4])$")
  return CORE_PREFIX .. suffix
end

local function transfer_fluid_storage(source, destination)
  for index = 1, 2 do
    local fluid = source.get_fluid(index)
    if fluid then
      local added = destination.add_fluid(index, fluid)
      if added and added > 0 then
        source.remove_fluid(index, added)
      end
    end
  end
end

local function spill_item(surface, position, force, stack)
  if stack and stack.count and stack.count > 0 then
    surface.spill_item_stack{
      position = position,
      stack = stack,
      enable_looted = true,
      force = force,
      allow_belts = false
    }
  end
end

local function transfer_inventory(source_inventory, destination_inventory,
    surface, position, force, spill_overflow)
  if not (source_inventory and source_inventory.valid
      and destination_inventory and destination_inventory.valid) then
    return
  end

  for index = 1, #source_inventory do
    local stack = source_inventory[index]
    if stack.valid_for_read then
      local exported = {
        name = stack.name,
        count = stack.count,
        quality = stack.quality and stack.quality.name or "normal"
      }
      local inserted = destination_inventory.insert(exported)
      local remaining = stack.count - inserted

      if remaining > 0 and spill_overflow then
        local overflow = {
          name = stack.name,
          count = remaining,
          quality = stack.quality and stack.quality.name or "normal"
        }
        spill_item(surface, position, force, overflow)
      end

      if inserted > 0 or spill_overflow then
        stack.clear()
      end
    end
  end
end

local function transfer_current_burning_cell(shell, destination_inventory)
  local burner = shell.burner
  if not burner then return end

  local burning = burner.currently_burning
  if not (burning and burning.name) then return end

  local fuel_name = burning.name.name
  if destination_inventory.get_item_count(fuel_name) >= 2 then
    return
  end

  local item = {
    name = fuel_name,
    count = 1,
    quality = burning.quality and burning.quality.name or "normal"
  }

  local inserted = destination_inventory.insert(item)
  if inserted > 0 then
    -- The old burner cell is represented as one recipe ingredient in Hard
    -- Mode. No burner timer is carried across the mode transition.
    burner.currently_burning = nil
  end
end

local function get_shell_burner_inventory(shell)
  local burner = shell.burner
  return burner and burner.inventory or nil
end

local function get_core_input_inventory(core)
  return core.get_inventory(defines.inventory.assembling_machine_input)
end

local function transfer_fuel_stack(source_inventory, destination_inventory, fuel_name)
  if not (source_inventory and source_inventory.valid
      and destination_inventory and destination_inventory.valid) then
    return false
  end

  -- Keep the core input slot stocked with as many cells as it can hold.
  -- Fuel cells have a shared stack size of 50 in config/balance.lua.
  local destination_count = destination_inventory.get_item_count(fuel_name)
  local available_space = balance.fuel.stack_size - destination_count
  if available_space <= 0 then
    return false
  end

  for index = 1, #source_inventory do
    local stack = source_inventory[index]
    if stack.valid_for_read and stack.name == fuel_name then
      local transfer_count = math.min(stack.count, available_space)
      local inserted = destination_inventory.insert{
        name = stack.name,
        count = transfer_count,
        quality = stack.quality and stack.quality.name or "normal"
      }
      if inserted > 0 then
        stack.count = stack.count - inserted
        return true
      end
    end
  end

  return false
end

local function create_core(shell)
  local core = shell.surface.create_entity{
    name = core_name_for(shell),
    position = shell.position,
    direction = shell.direction,
    force = shell.force,
    quality = shell.quality and shell.quality.name or "normal",
    create_build_effect_smoke = false,
    raise_built = false
  }

  if not core then
    log("Stellar Energy: failed to create hidden reactor core for " .. shell.name)
    return nil
  end

  core.destructible = false

  local core_inventory = get_core_input_inventory(core)
  transfer_fluid_storage(shell, core)
  transfer_current_burning_cell(shell, core_inventory)
  local suffix = shell.name:match("(mk[1-4])$")
  transfer_fuel_stack(
    get_shell_burner_inventory(shell),
    core_inventory,
    "stellar-plasma-fuel-" .. suffix
  )

  return core
end

local function finish_in_progress_core_cycle(core, shell)
  local progress = core.crafting_progress or 0
  local working = core.status == defines.entity_status.working

  if progress <= 0 and not working then
    return
  end

  local suffix = shell.name:match("(mk[1-4])$")
  local hot_name = "stellar-plasma-hot-" .. suffix
  local hot_amount = balance.modes.hard.reactor_hot_plasma_per_cycle
  local hot_temperature = balance.tiers[suffix].temperature

  local added = shell.add_fluid(2, {
    name = hot_name,
    amount = hot_amount,
    temperature = hot_temperature
  })

  if added < hot_amount then
    log(
      "Stellar Energy: could not fully transfer the in-progress Hard Mode "
      .. "reactor cycle for " .. shell.name
    )
  end
end

local function transfer_core_to_shell(core, shell)
  transfer_fluid_storage(core, shell)
  transfer_inventory(
    get_core_input_inventory(core),
    get_shell_burner_inventory(shell),
    shell.surface,
    shell.position,
    shell.force,
    true
  )
  finish_in_progress_core_cycle(core, shell)
end

local function state_table()
  storage.stellar_energy_hard_mode =
    storage.stellar_energy_hard_mode or {}
  return storage.stellar_energy_hard_mode
end

function hard_mode.get_core_entity(shell)
  if not is_shell(shell) then
    return shell
  end

  if balance.mode ~= "hard" then
    return shell
  end

  local state = state_table()
  local record = state[shell.unit_number]
  if record and record.core and record.core.valid then
    return record.core
  end

  local core = create_core(shell)
  if not core then
    return nil
  end

  state[shell.unit_number] = {
    shell = shell,
    core = core
  }
  return core
end

function hard_mode.on_shell_built(event)
  if balance.mode ~= "hard" then
    return
  end

  local shell = event.entity or event.destination
  if not is_shell(shell) or not shell.unit_number then
    return
  end

  local state = state_table()
  local existing = state[shell.unit_number]
  if existing and existing.core and existing.core.valid then
    return
  end

  local core = create_core(shell)
  if core then
    state[shell.unit_number] = {
      shell = shell,
      core = core
    }
  end
end

function hard_mode.on_tick()
  if balance.mode ~= "hard" then
    return
  end

  local state = storage.stellar_energy_hard_mode
  if not state then return end

  for unit_number, record in pairs(state) do
    local shell = record.shell
    local core = record.core

    if shell and shell.valid and core and core.valid then
      local suffix = shell.name:match("(mk[1-4])$")
      local core_inventory = get_core_input_inventory(core)

      -- If the shell burner picked up a cell before the bridge ran, move
      -- that exact cell into the recipe inventory instead of letting the
      -- disconnected native reactor consume it.
      transfer_current_burning_cell(shell, core_inventory)

      transfer_fuel_stack(
        get_shell_burner_inventory(shell),
        core_inventory,
        "stellar-plasma-fuel-" .. suffix
      )
    else
      if core and core.valid then
        core.destroy()
      end
      state[unit_number] = nil
    end
  end
end

function hard_mode.on_shell_removed(event)
  local shell = event.entity or event.destination
  local unit_number = shell and shell.unit_number
  if not unit_number then return end

  local state = storage.stellar_energy_hard_mode
  local record = state and state[unit_number]
  if record and record.core and record.core.valid then
    record.core.destroy()
  end

  if state then
    state[unit_number] = nil
  end
end

function hard_mode.rebuild()
  local state = state_table()

  if balance.mode == "hard" then
    local found = {}

    for _, surface in pairs(game.surfaces) do
      local shells = surface.find_entities_filtered({type = "fusion-reactor"})
      for _, shell in pairs(shells) do
        if is_shell(shell) then
          local unit_number = shell.unit_number
          found[unit_number] = true

          local record = state[unit_number]
          if not (record and record.core and record.core.valid) then
            local core = create_core(shell)
            if core then
              state[unit_number] = {
                shell = shell,
                core = core
              }
            end
          else
            record.shell = shell
          end
        end
      end
    end

    for unit_number, record in pairs(state) do
      if not found[unit_number] then
        if record.core and record.core.valid then
          record.core.destroy()
        end
        state[unit_number] = nil
      end
    end
  else
    -- Returning to Easy Mode restores the native reactor. Move stored
    -- fluids and unused fuel cells back before deleting hidden cores.
    for unit_number, record in pairs(state) do
      local shell = record.shell
      local core = record.core

      if shell and shell.valid and core and core.valid then
        transfer_core_to_shell(core, shell)
        core.destroy()
      elseif core and core.valid then
        core.destroy()
      end

      state[unit_number] = nil
    end
  end
end

function hard_mode.register()
  -- Easy Mode uses only the native fusion reactor and needs no runtime
  -- polling or proxy lifecycle events.
  if balance.mode ~= "hard" then
    return
  end

  -- The core input slot can hold a full stack, so a 10-tick bridge keeps
  -- it stocked well before the 15-second recipe cycle completes.
  script.on_nth_tick(10, hard_mode.on_tick)

  script.on_event({
    defines.events.on_built_entity,
    defines.events.on_robot_built_entity,
    defines.events.script_raised_built,
    defines.events.on_entity_cloned,
    defines.events.on_space_platform_built_entity
  }, hard_mode.on_shell_built)

  script.on_event({
    defines.events.on_player_mined_entity,
    defines.events.on_robot_mined_entity,
    defines.events.on_space_platform_mined_entity,
    defines.events.on_entity_died,
    defines.events.script_raised_destroy
  }, hard_mode.on_shell_removed)
end

return hard_mode
