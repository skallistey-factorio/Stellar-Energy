require("prototypes.categories")
require("prototypes.space.stellar-orbit")
require("prototypes.fluids.plasma-fluids")
require("prototypes.fuel.plasma-fuel")
require("prototypes.items")
-- Recipes are registered before reactor prototypes because Hard Mode's
-- hidden assembling-machine cores use a fixed_recipe reference.
require("prototypes.recipes.plasma-recipes")
require("prototypes.recipes.stellar-station")
require("prototypes.reactors.plasma-reactor-animations")
require("prototypes.reactors.plasma-reactors")
require("prototypes.heaters.plasma-heaters")
require("prototypes.generators.plasma-generators")
require("prototypes.technologies.plasma-technologies")
