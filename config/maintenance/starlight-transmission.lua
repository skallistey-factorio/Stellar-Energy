local function six(entity, names, materials)
  local result = {}
  for i = 1, 6 do result[i] = {names[i][1], names[i][2], materials[i]} end
  return {entity = entity, constructions = result}
end
local common = {
  {"receiver-antenna", "Приёмная оптическая антенна"},
  {"focusing-optics", "Фокусирующая линзовая система"},
  {"energy-absorber", "Поглотитель концентрированной энергии"},
  {"energy-stabilizer", "Энергетический стабилизатор"},
  {"heat-removal", "Система отвода избыточного тепла"},
  {"control-system", "Система управления"}
}
local receiver = {"Усиленные зеркальные панели","Фокусирующая линза","Фотонный поглотитель","Квантовый стабилизатор","Высокотемпературный теплообменник","Продвинутые процессоры"}
local tx = {
  {"emitter-array", "Излучающая оптическая матрица"},
  {"focusing-optics", "Фокусирующая линзовая система"},
  {"energy-storage", "Энергетический накопитель"},
  {"beam-guidance", "Система наведения луча"},
  {"radiation-stabilizer", "Система стабилизации излучения"},
  {"emitter-cooling", "Система охлаждения излучателя"}
}
local txmat = {"Усиленный лазерный блок","Фокусирующая линза","Высокоёмкостный аккумулятор","Прецизионный сервопривод","Квантовый стабилизатор","Высокотемпературный теплообменник"}
local orbit = {
  {"main-antenna", "Главная передающая антенна"},
  {"orbital-emitter", "Орбитальный излучатель"},
  {"interorbital-focuser", "Межорбитальный фокусировщик"},
  {"navigation-guidance", "Навигационная система наведения"},
  {"energy-distributor", "Энергетический распределитель"},
  {"thermal-protection", "Система термозащиты"}
}
local orbitmat = {"Усиленная зеркальная панель","Усиленный лазерный блок","Межорбитальная линза","Прецизионный сервопривод","Квантовый стабилизатор","Термостойкие керамические пластины"}
local planet = {
  {"reflector-matrix", "Приёмная отражающая матрица"},
  {"optical-filter", "Атмосферный оптический фильтр"},
  {"energy-concentrator", "Концентратор световой энергии"},
  {"energy-converter", "Энергетический преобразователь"},
  {"cooling-system", "Система охлаждения"},
  {"energy-transfer", "Система передачи энергии"}
}
local planetmat = {"Зеркальные панели","Спектральный фильтр","Призматический модуль","Фотонный кристалл","Криогенный теплообменник","Углеродные провода"}
return {
  six("stellar-concentrated-starlight-receiver", common, receiver),
  six("stellar-concentrated-starlight-transmitter", tx, txmat),
  six("stellar-orbit-starlight-transmitter", orbit, orbitmat),
  six("stellar-planet-starlight-receiver", planet, planetmat)
}
