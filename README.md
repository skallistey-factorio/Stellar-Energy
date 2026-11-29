# Stellar Energy 0.1.0

**Stellar Energy** is a Factorio **2.1 + Space Age** mod that adds a four-tier plasma power system: plasma reactors, plasma heaters, fuel cells and industrial steam generators.

Version **0.1.0** marks the first release after completion of the core Plasma Power implementation and the transition to a unified device GUI.

## Features

- Four technology and equipment tiers: **MK1–MK4**.
- Plasma reactors with tier-specific fuel categories and fuel cells.
- Separate hot and cold plasma fluids for each tier, circulating in a closed pipe loop.
- Plasma heaters that convert water into **500 °C steam** and return cold plasma.
- Industrial generators that consume 500 °C steam to produce electricity and return **15 °C water**.
- Tier-specific building graphics and icons.
- Unified GUI for reactors, heaters and generators, showing operating state and fluid information.
- English and Russian localization.

## How Plasma Power works

The power block consists of three connected fluid loops:

```text
Cold plasma + matching fuel cell + electrical startup power
                         |
                         v
                    Plasma reactor
                         |
                     Hot plasma
                         |
                         v
                     Plasma heater <--- Water at 15 °C
                       |       ^
                 Cold plasma   |
                       |       |
                       v       |
                 back to reactor
                               |
                         Steam at 500 °C
                               |
                               v
                    Industrial generator
                               |
                          Electricity
                               |
                         Water at 15 °C
                               |
                               +---- back to the heater
```

- **Reactor:** consumes a matching fuel cell, cold plasma and electrical startup power, then outputs hot plasma.
- **Heater:** uses hot plasma and water to produce 500 °C steam and return cold plasma to the loop.
- **Generator:** consumes 500 °C steam to generate electricity. Its spent fluid output is water at 15 °C, which can be returned to the heater.
- Plasma is the working fluid in a closed loop; it is not consumed like solid fuel. Fuel cells are consumed by the reactor.

Each tier has a separate recipe for creating the initial cold-plasma charge required to start the loop.

## Equipment tiers

| Tier | Plasma temperature | Reactor electrical input | Heater thermal power | Generator output | Fuel cell energy |
|---|---:|---:|---:|---:|---:|
| MK1 | 12,000 °C | 25 MW | 2 GW | 2 GW | 1 GJ |
| MK2 | 14,000 °C | 100 MW | 10 GW | 10 GW | 5 GJ |
| MK3 | 16,000 °C | 250 MW | 50 GW | 50 GW | 25 GJ |
| MK4 | 18,000 °C | 500 MW | 250 GW | 250 GW | 100 GJ |

These are prototype configuration values. Actual output depends on continuous plasma, water and steam supply and on unobstructed fluid outputs.

### Building footprints

| Building | Footprint |
|---|---:|
| Plasma reactor MK1–MK4 | 20×20 |
| Plasma heater MK1–MK4 | 15×10 |
| Industrial generator MK1–MK4 | 15×7 |

Buildings cannot be rotated. Plan pipe routing around the fixed connection positions: reactors connect to the cold/hot plasma loop; heaters accept water and hot plasma and output steam and cold plasma; generators accept steam and return water.

## Device GUI

Opening a supported device displays the Stellar Energy unified GUI in place of the standard entity window.

The interface provides:
- Device name and current status.
- A reason/status message when required input is missing.
- Input and output fluid rows with icons, amounts, capacities and temperatures.
- For reactors, the native fuel inventory slot and a fuel burn progress bar.
- For generators, current and maximum electrical output.
- Automatic refresh every 15 game ticks.

The GUI is organized into shared components, device-specific views and data providers, allowing each device interface to evolve independently while retaining a common layout.

## Technology progression

- **MK1** requires Nuclear Power.
- **MK2** requires MK1 and Space Science.
- **MK3** requires MK2 and discovery of Vulcanus, Fulgora and Gleba.
- **MK4** requires MK3 and discovery of Aquilo.

Each tier has its own reactor, heater, generator, fuel-cell and plasma-seed recipes. Higher tiers use advanced Space Age materials.

## Requirements

- Factorio **2.1.7 or later**.
- **Space Age** expansion.
- Space Age planets and technologies are used by the MK3 and MK4 progression.

No third-party mods are required for the core mod functionality.

## Installation

1. Download `stellar-energy_0.1.0.zip` from the repository's **Releases** section.
2. Place the archive in Factorio's mods directory, or install it through the in-game mod portal if the release is published there.
3. Enable **Stellar Energy** and **Space Age** in the mod list.
4. Restart the game.

Source repository:  
https://github.com/skallistey-factorio/Stellar-Energy

## Scope of this release

Version 0.1.0 implements the **Plasma Power** branch.

**Stellar Power** is a separate future direction for the project. Its planned features include stellar energy collection, orbital transmission and planetary infrastructure. These systems are not implemented in this release and are not available as gameplay features.
