-- Quality compatibility is intentionally declarative in 0.0.2.
-- Fusion reactors, boilers and generators do not expose crafting-machine
-- speed/module hooks; the engine therefore changes their health only.
return {affects = "health-only"}
