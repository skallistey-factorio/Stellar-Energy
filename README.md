# Stellar Energy 0.2.2

**Stellar Energy** is a beta mod for **Factorio 2.1 + Space Age**. It adds a four-tier plasma power system built around plasma reactors, plasma heaters, dedicated fuel cells and industrial steam generators.

The 0.2.2 development line includes a separate permanent Stellar Station platform created by a construction kit delivered by an ordinary Space Age platform. Its vanilla hub remains functional until the player places the Station Core marker. The marker is replaced by a dedicated `space-platform-hub` prototype cloned from the vanilla hub, preserving its standard 8×8 footprint, graphics, inventory, cargo hatches and circuit connector. Ordinary platform hubs are untouched. Docking clamps provide the current docking handshake; custom cargo containers and cargo pods are not used.

Easy Mode remains the active player-facing mode. Hard Mode is implemented in the codebase but its startup option is temporarily restricted while the mode is being tested and balanced.

## Stellar Station prototype

1. Research **Space platform** technology. This unlocks Stellar Orbit, the construction kit and the Station Core.
2. Craft one **Permanent Stellar Station Construction Kit**. It requires one Space Platform Starter Pack, 100 processing units, 100 low-density structures and 100 rocket fuel.
3. Build and launch an ordinary Space Age platform to **Stellar Orbit**.
4. When the platform arrives, Stellar Energy checks its vanilla hub inventory. If it finds the construction kit, it consumes the kit and creates a separate platform named **Stellar Station** directly at Stellar Orbit.
5. The new Stellar Station is paused and visible in remote view. Its vanilla hub is intentionally preserved. Deliver the **Stellar Station Core** to this hub using vanilla platform logistics.
6. Place the Station Core on an empty spot on the Stellar Station surface. The small placement marker is removed, and the script replaces the station's vanilla hub with the dedicated full-size Station Core at the hub's original position. The old hub inventory is transferred to the new core. The dedicated Station Core opens a custom hub-style GUI. The main window shows only the station inventory on the left and construction requests, grouped logistic requests and orbital drop slots on the right. Player inventory, player trash slots and the option to provide resources to other platforms are omitted. Circuit network settings open in a separate window beside the main GUI and can be toggled without closing it. Route scheduling is intentionally absent. The GUI omits the 'read moving from/to' and 'read speed' circuit options and forces those three travel-state outputs off. Ordinary platform hubs retain the untouched vanilla GUI.

The visiting platform is only the carrier for the construction kit; it is not converted into Stellar Station. The separate station is created by the original scripted construction flow. Cargo ports, cargo chests and custom cargo pods are not used.

## Docking test

1. After the Station Core has replaced the hub, craft and place a **Station docking clamp** on Stellar Station.
2. On an ordinary visiting platform, craft and place a **Ship docking clamp**.
3. Bring the ship to Stellar Orbit and make it wait at the stop.
4. When both clamps are present, Stellar Energy pauses and hides the visiting platform.
5. Mine either clamp to release the ship. A ship that was already manually paused before docking remains paused.

Materials are transferred by vanilla Space Age platform-to-platform logistics while the station still has its hub. Physical cloning of the ship layout, reserved-footprint enforcement and reverse synchronization on undocking remain in development.

## Features

- Four technology and equipment tiers: **MK1–MK4**.
- Tier-specific plasma reactors, fuel cells, cold plasma and hot plasma.
- A closed hot/cold plasma loop between each reactor and its heater.
- Plasma heaters that transfer plasma energy to water and produce tier-temperature steam.
- Industrial generators that consume the corresponding steam and return water to the heater.
- Separate graphics and icons for the four equipment tiers.
- A unified device GUI for reactors, heaters and generators.
- English and Russian localization.
- Centralized gameplay balance configuration in `config/balance.lua`.
- Stellar Orbit destination connected to Nauvis, plus a Station Core workflow for converting a normal platform into a permanent station.
- Automatic visibility of platforms stopped at Stellar Orbit in the remote-view surface list.
- A separate permanent Stellar Station created by the delivered construction kit and fitted with a dedicated Space Age hub core.
- Docking handshake: station and ship clamps lock the visitor platform at Stellar Orbit.

## How Plasma Power works

A power block uses three connected fluid paths:

```text
                 matching fuel cell
                        |
Cold plasma ---------->|
                        v
                 Plasma reactor
                        |
                    Hot plasma
                        |
                        v
                  Plasma heater <------ Water (15 °C)
                    |       |
             Cold plasma   Steam
                    |       |
                    |       v
                    |  Industrial generator
                    |       |
                    |   Electricity
                    |       |
                    |   Water (15 °C)
                    |       |
                    +-------+----> back to the heater
                    |
                    +------------> back to the reactor
```

- **Reactor:** consumes a matching fuel cell and cold plasma, then supplies hot plasma to the heater.
- **Heater:** uses hot plasma and water to produce steam at the temperature assigned to its tier. It returns cooled plasma to the reactor.
- **Generator:** consumes the tier's steam to produce electricity and returns water at 15 °C to the heater.
- Plasma is the circulating working fluid. Fuel cells are consumed by the reactor.

Each tier has its own plasma fluids, fuel chain and recipes. A separate seed recipe creates the initial cold-plasma charge needed to start the loop.

## Balance modes

### Easy Mode — currently available

Easy Mode preserves the original native fusion-reactor implementation and the established per-tier plasma throughput. The visible reactor handles the native fuel and plasma behavior; no hidden reactor core is required.

Easy Mode is the default and currently the only selectable mode in the startup settings.

### Hard Mode — implemented, temporarily unavailable

Hard Mode is present in the project but is temporarily hidden from player selection while its balance is being tested. The startup setting currently allows only `easy`.

When re-enabled for the pre-release balance pass, Hard Mode uses a hidden recipe-driven core attached to the visible reactor:

- One cycle consumes **2,000 units of matching cold plasma** and **1 matching fuel cell**.
- The cycle takes **15 seconds** and produces **10 units of matching hot plasma**.
- The heater consumes **10 units of hot plasma over 10 seconds**.
- The visible MK1–MK4 reactor remains the player-facing building. The hidden core handles the fixed recipe and fluid conversion.
- The visible shell retains an inserter-compatible fuel buffer; runtime code transfers fuel cells to the hidden core.

Hard Mode does not replace or overwrite Easy Mode's balance. Its implementation and balance values remain in the project; only the player-facing startup selection is restricted for now.

## Equipment balance

| Tier | Plasma temperature | Steam temperature | Reactor electrical input | Heater thermal power | Generator electrical output |
|---|---:|---:|---:|---:|---:|
| MK1 | 12,000 °C | 500 °C | 25 MW | 2 GW | 5 GW |
| MK2 | 14,000 °C | 700 °C | 100 MW | 10 GW | 10 GW |
| MK3 | 16,000 °C | 1,000 °C | 250 MW | 50 GW | 50 GW |
| MK4 | 18,000 °C | 1,500 °C | 500 MW | 250 GW | 500 GW |

These are configured prototype ratings. Actual operation depends on the required fluids, fuel cells, connected pipe networks and available output capacity. Generator steam consumption is derived from its configured electrical output and the steam energy values.

### Building footprints

| Building | Footprint |
|---|---:|
| Plasma reactor MK1–MK4 | 20×20 |
| Plasma heater MK1–MK4 | 15×10 |
| Industrial generator MK1–MK4 | 15×7 |

Buildings cannot be rotated. Pipe connection positions are fixed, so plan pipe routing around the building footprints.

## Device GUI

Opening a supported device displays the Stellar Energy device interface.

The GUI provides:
- Device name and current operating status.
- A status message explaining why a device is not operating.
- Input and output fluid rows with icons, amounts, capacities and temperatures.
- Reactor fuel inventory and fuel-burn progress.
- Current and maximum electrical output for generators.
- Automatic interface refresh every 15 game ticks.

The GUI is organized into shared components, device-specific views and data providers. In Hard Mode, reactor fuel and fluid information is read from the hidden recipe core where applicable.

## Technology progression

- **MK1** requires Nuclear Power.
- **MK2** requires MK1 and Space Science.
- **MK3** requires MK2 and discovery of Vulcanus, Fulgora and Gleba.
- **MK4** requires MK3 and discovery of Aquilo.

Each tier has its own reactor, heater, generator, fuel-cell and plasma recipes. Higher tiers use advanced Space Age materials.

## Requirements

- Factorio **2.1.7 or later**.
- **Space Age** expansion.
- Space Age planets and technologies are used by the MK3 and MK4 progression.

No third-party mods are required for the core functionality.

## Balance configuration

Gameplay balance values are centralized in:

```text
config/balance.lua
```

Prototype definitions and runtime systems read their values from this file. It contains the shared fluid settings, per-tier temperatures and throughput, reactor/heater/generator ratings, fuel values, recipes, technologies and Hard Mode cycle parameters.

Important sections:

| Section | Controls |
|---|---|
| `steam` | Steam temperatures, reference temperature and heat capacity |
| `water` | Water temperature and heater input limit |
| `plasma` | Cold-plasma temperature, heat capacity and fluid buffer volumes |
| `tiers` | Per-tier plasma temperature and Easy Mode throughput |
| `reactors` | Reactor electrical input and health |
| `heaters` | Heater thermal power and health |
| `generators` | Generator electrical output, health and informational turbine count |
| `fuel` | Fuel-cell energy values and shared fuel settings |
| `recipes` | Ingredient amounts, results and craft times |
| `technologies` | Research costs and science-pack composition |
| `modes.hard` | Fixed Hard Mode reactor/heater cycle quantities and heater effectivity |

Derived values such as generator power in watts and steam energy per unit are calculated automatically. Edit the source values rather than the derived fields.

## Installation

1. Download the mod archive from the repository's **Releases** section when a release is published.
2. Place the archive in Factorio's mods directory, or install it through the in-game mod portal if published there.
3. Enable **Stellar Energy** and **Space Age** in the mod list.
4. Restart the game.

Source repository:  
https://github.com/skallistey-factorio/Stellar-Energy

## Project scope

The current implementation includes the completed **Plasma Power** system and the first operational **Stellar Station** workflow.

The `stellar-orbit` location is a platform-only destination close to the central star. It is connected to Nauvis and unlocked together with the standard `space-platform` technology. Existing saves with that technology already researched are handled by a runtime unlock check. Platforms stopped at Stellar Orbit are made visible in remote view.

A normal Space Age platform becomes Stellar Station when the player builds the Stellar Station Core on it. The vanilla hub is retained for construction and native platform-to-platform logistics. Docking clamps currently provide the docking handshake. Physical cloning of the ship layout, reserved-footprint enforcement, reverse synchronization on undocking, stellar-light collection, beam transmission and planetary plasma conversion remain **in development**.
