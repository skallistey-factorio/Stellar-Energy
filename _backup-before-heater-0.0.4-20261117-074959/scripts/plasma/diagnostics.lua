local diagnostics = {}

function diagnostics.register()
  if remote.interfaces["stellar-energy"] then return end
  remote.add_interface("stellar-energy", {
    plasma_prototypes = function()
      local result = {}
      for level = 1, 4 do
        local suffix = "mk" .. level
        result[#result + 1] = {
          reactor = "stellar-plasma-reactor-" .. suffix,
          heater = "stellar-plasma-heater-" .. suffix,
          turbine = "stellar-plasma-turbine-" .. suffix,
          cold = "stellar-plasma-cold-" .. suffix,
          hot = "stellar-plasma-hot-" .. suffix
        }
      end
      return result
    end
  })
end

return diagnostics
