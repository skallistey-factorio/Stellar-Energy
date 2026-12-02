# Stellar Energy 0.2.2

**Stellar Energy** is a beta mod for **Factorio 2.1 + Space Age**. It adds a four-tier plasma power system built around plasma reactors, plasma heaters, dedicated fuel cells and industrial steam generators.

The 0.2.2 development line includes a permanent hub-less Stellar Orbit station, docking clamps and a first cargo-transfer route. The station receives an automatically installed cargo port; a visiting ship uses a craftable ship cargo port. While the ship is docked, the mod sends real Space Age cargo pods from the ship hub to the station surface. The mod version intentionally remains **0.2.2** while physical layout transfer and undocking synchronization are developed.

Easy Mode remains the active player-facing mode. Hard Mode is implemented in the codebase but its startup option is temporarily restricted while the mode is being tested and balanced.

## Stellar Station prototype

1. Research the standard **Space platform** technology. This unlocks Stellar Orbit and the station construction-kit recipe.
2. Craft one **Permanent Stellar Station Construction Kit**. It consumes one Space Platform Starter Pack plus the classic satellite material cost (100 processing units, 100 low-density structures and 100 rocket fuel).
3. Deliver the kit to the hub inventory of an ordinary Space Age platform stopped at **Stellar Orbit**.
4. Within approximately one second, Stellar Energy consumes the kit and creates a second platform named **Stellar Station** at Stellar Orbit.
5. The mod applies the station starter pack and destroys its hub through the script API. The platform remains paused, independent and visible in remote view.

The visitor and station remain separate `LuaSpacePlatform` objects with separate surfaces. Docking locks and hides the visitor platform from remote view. The ship cargo port is the outbound staging inventory: place it on the ship, put construction materials into it, and the mod launches cargo pods to the station's automatically installed cargo port. The station port receives delivered items; if it fills, the remaining items stay in the cargo pod landing container. The cargo route is implemented, but copying the ship's platform footprint, construction on a cloned ship layout and safe reverse synchronization on undocking are still in development.

## Docking and cargo-transfer test

1. Craft `Station docking clamp` and place it on Stellar Station. Its cargo port is installed automatically when the station is created.
2. On an ordinary ship, craft and place `Ship docking clamp` and `Ship cargo port`.
3. Put the construction materials into the ship cargo port **before the ship arrives**. Once both clamps are present and the ship reaches Stellar Orbit, the mod pauses and hides the ship platform.
4. Bring the loaded ship to Stellar Orbit and make it wait at the stop.
5. The mod launches one cargo pod per scan cycle from the ship hub. The pod lands beside the station cargo port and its contents are moved into that port.
6. Open the station cargo port and take materials to build. If the port is full, the remaining cargo is left in the pod's landing container.
7. Mine either clamp to release the ship. A ship that was already manually paused before docking remains paused.

The clamp art is a temporary vanilla steel-chest placeholder. No Space Exploration artwork or code is bundled. This milestone does not yet create a reserved ship footprint or copy the ship onto the station.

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
- Stellar Orbit destination connected to Nauvis, plus a construction-kit workflow for deploying a permanent station.
- Automatic visibility of platforms stopped at Stellar Orbit in the remote-view surface list.
- A deployable permanent, hub-less Stellar Station platform.
- Docking handshake: station and ship clamps lock the visitor platform at Stellar Orbit.
- Station cargo port is automatically installed on station creation, so the hub-less station can receive its first building materials.
- Ship cargo port sends items through genuine Space Age cargo pods to the station surface.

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

The current implementation includes the completed **Plasma Power** system and the deployable **Stellar Power** station prototype with a working cargo-delivery path.

The new `stellar-orbit` location is a platform-only destination close to the central star. It is connected to Nauvis and unlocked together with the standard `space-platform` technology. Existing saves with that technology already researched are handled by a runtime unlock check. When a platform stops at Stellar Orbit, the mod explicitly sets its `LuaSpacePlatform.hidden` flag and its force's surface visibility to visible, so its automatically-created platform surface is available in remote view. Existing parked platforms are refreshed when the mod configuration changes. The test route currently has no asteroid spawns so its arrival and stopping behavior can be checked without adding another gameplay variable.

The station is a separate hub-less platform. Its initial cargo port is created automatically. A visiting ship can transfer materials through the ship cargo port and genuine Space Age cargo pods. Physical cloning of the ship layout, reserved-footprint enforcement, construction on the cloned layout, reverse synchronization on undocking, stellar-light collection, beam transmission and planetary plasma conversion remain **in development**.
