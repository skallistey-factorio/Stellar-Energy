# Changelog — Stellar Energy

Все заметные изменения проекта **Stellar Energy** фиксируются в этом файле.

Формат версий: `MAJOR.MINOR.PATCH`.

## [0.0.5] — 2026-11-17

### Русский
- Добавлены промышленные генераторы MK1–MK4 на базе `generator`.
- Размер корпуса — 15×7 клеток при графике 480×224 и масштабе 1.0.
- Пар 500 °C подключается слева, вода 15 °C после конденсации выходит справа.
- Добавлена предоставленная графика генератора 480×224; боковые трубные подключения выровнены по фактической оси патрубков (Y = +0.203125).
- Мощность генераторов: 2 / 10 / 50 / 250 GW; расход рассчитан из теплоёмкости пара Factorio.
- Промышленный генератор заменяет соответствующий банк из 172 / 430 / 1 074 / 2 685 малых турбин; малые турбины оставлены.
- Добавлены рецепты, предметы, технологии, локализация и отдельная GUI-панель генератора.
- Минимальная зависимость base повышена до 2.1.7 из-за `GeneratorPrototype.output_fluid_box` и `spent_fluid`.
- В архиве 0.0.4 отсутствовал `graphics/entities/generator/generator.png`; исходник 480×224 требуется добавить перед игровым запуском.

### English
- Added MK1–MK4 industrial generators using the `generator` prototype.
- Building footprint is 15×7 tiles with 480×224 artwork at scale 1.0.
- 500°C steam enters on the left; condensed 15°C water exits on the right.
- Generator outputs are 2 / 10 / 50 / 250 GW, with steam usage calculated from Factorio steam heat capacity.
- Each industrial generator replaces the corresponding bank of 172 / 430 / 1,074 / 2,685 small turbines; the small turbines remain available.
- Added recipes, items, technology unlocks, localization and a dedicated generator GUI panel.
- Raised the minimum base dependency to 2.1.7 for `GeneratorPrototype.output_fluid_box` and `spent_fluid`.
- Added the supplied 480×224 generator artwork and aligned both side pipe connections to the visible port centerline (Y = +0.203125).

---

## [0.0.2] — 2026-11-11

### Русский

- Реализована первая рабочая ветка Plasma Power с четырьмя реакторами, нагревателями и турбинами.
- Использован исходный Reactor MK1 из `Stellar_Energy_Reactor_MK1`; слои сохранены в порядке корпуса, плазмы и передних катушек.
- Добавлен замкнутый жидкостный цикл холодной/горячей плазмы через реальные трубы.
- Нагреватель реализован как `boiler` с жидкостным energy source, возвратом `spent_fluid` и производством пара 500 °C.
- Steam Turbine скопирована через `table.deepcopy` и увеличена до промышленного footprint 6×6.
- Размеры: реактор 10×10, нагреватель 8×8, турбина 6×6.
- Добавлены четыре топлива, стартовые рецепты плазмы, рецепты оборудования и технологии с прогрессией по Space Age.
- Качество не масштабирует производительность; для оборудования Plasma Power различается только максимальная прочность зданий.
- Добавлены русская и английская локализации, расчёты баланса и документация Plasma Power.
- Stellar Power оставлена будущей спецификацией и исключена из рабочей части и релизного архива.
- Исправлена совместимость с Factorio 2.1.20+: устаревшее одиночное поле категории топлива заменено массивом `fuel_categories`.
- Исправлена совместимость рецептов с Factorio 2.1: одиночная категория заменена массивом `categories`.
- Обновлена графика Plasma Power: реактор разделён на слои `base-back`, `auxiliary-tanks` и `base-front`, добавлены отдельные иконки горячей и холодной плазмы.
- Переработана графика нагревателя 8×8 и выровнены четыре трубных подключения: hot plasma слева, water сверху, steam справа, cold plasma снизу.
- Добавлена двуязычная статусная панель для реакторов, нагревателей и турбин без замены стандартного GUI; обновление выполняется раз в 15 тиков.
- Удалены четыре пустые прямоугольные панели вокруг реактора; вместо них добавлены компактные цистерны, трубопроводы и технические индикаторы.
- Добавлена отдельная иконка твёрдой плазменной топливной ячейки `graphics/icons/plasma-fuel-cell-mk1.png`.
- GUI переведён на уникальные имена `se_*`, добавлены настоящие progressbar-ы для жидкостей и топлива, а значения читаются из FluidBox и fuel inventory.
- Исправлена ошибка открытия GUI `Invalid name "entity"`.
- Интегрирован готовый пакет графики из `reactor-mk1` для всех реакторов MK1–MK4.
- Добавлены три визуальных состояния реактора: пустая камера, idle-плазма и активная генерация.
- Анимации плазмы и свечения катушек переключаются по фактическому состоянию LuaEntity; игровая механика и FluidBox не изменены.
- Реактор переведён на один абсолютный вход холодной плазмы слева и один абсолютный выход горячей плазмы справа; остальные FluidBox-соединения удалены, вращение запрещено.
- Подправлены видимые патрубки реактора: левый вход поднят и выведен к левому краю, правый выход вытянут к правому краю; абсолютные подключения синхронизированы с графикой.
- Подготовлена графика платформы из исходного JPG: обрезан внешний холст, создан PNG 640×640 без растяжения платформы; реактор переведён на 20×20 и нижние конекты выставлены по фактическим отверстиям.
- Добавлено центральное плазменное ядро из 64 кадров 128×128; оно размещается по центру камеры и проигрывается отдельным runtime-анимационным слоем.
- Ядро поднято на 30 пикселей; при отсутствии топлива его рендер-объект скрывается, а при наличии топлива снова появляется.

### English

- Implemented the first working Plasma Power branch with four reactors, heaters and turbines.
- Reused the supplied Reactor MK1 artwork and preserved the body/plasma/front-coil layer order.
- Added a real closed cold/hot plasma fluid loop using Factorio pipes.
- Implemented the heater as a `boiler` with a fluid energy source, `spent_fluid` return and 500°C steam output.
- Cloned the Steam Turbine with `table.deepcopy` and enlarged it to a 6×6 industrial footprint.
- Building sizes are 10×10 for reactors, 8×8 for heaters and 6×6 for turbines.
- Added four fuels, plasma seed recipes, equipment recipes and Space Age progression technologies.
- Quality does not scale production; Plasma Power equipment differs by quality only through maximum building health.
- Added Russian and English localization, balance calculations and Plasma Power documentation.
- Stellar Power remains a future specification and is excluded from the working code and release archive.
- Fixed Factorio 2.1.20+ compatibility by replacing the obsolete single fuel-category field with `fuel_categories`.
- Fixed Factorio 2.1 recipe compatibility by replacing the obsolete single category field with `categories`.
- Updated Plasma Power graphics with `base-back`, `auxiliary-tanks` and `base-front` reactor layers plus separate hot/cold plasma icons.
- Reworked the 8×8 heater artwork and aligned four pipe connections: hot plasma left, water top, steam right, cold plasma bottom.
- Added a bilingual status panel for reactors, heaters and turbines without replacing the standard GUI; it updates every 15 ticks.
- Removed the four empty rectangular reactor panels and replaced them with compact tanks, pipework and technical indicators.
- Added a separate solid plasma fuel-cell icon at `graphics/icons/plasma-fuel-cell-mk1.png`.
- Switched the GUI to unique `se_*` names and added real progress bars for fluids and fuel, reading values from FluidBox and the fuel inventory.
- Fixed the `Invalid name "entity"` GUI opening error.
- Integrated the supplied `reactor-mk1` graphics package for all MK1–MK4 reactors.
- Added three reactor visual states: empty chamber, idle plasma and active generation.
- Plasma and coil-glow animations switch from actual LuaEntity state; gameplay mechanics and FluidBox definitions remain unchanged.
- Reactors now use one absolute cold-plasma input on the left and one absolute hot-plasma output on the right; all other FluidBox connections were removed and rotation is disabled.
- Adjusted the visible reactor ports: the left input is raised and extended toward the left edge, the right output is extended toward the right edge, and the absolute connections are synchronized with the artwork.
- Prepared the platform artwork from the source JPG: removed the outer canvas, created a 640×640 PNG without stretching the platform, switched the reactor to 20×20, and aligned the bottom connections to the actual openings.
- Added the 64-frame 128×128 plasma core; it is centered in the chamber and played as a separate runtime animation layer.
- Raised the core by 30 pixels; its render object is hidden without fuel and restored when fuel is present.

---

## [0.0.1] — 2026-11-07

### Создано
- Создан проект мода **Stellar Energy** для Factorio 2.1 с дополнением Space Age.
- Создана начальная структура каталогов мода для прототипов, скриптов, графики, локализаций и совместимости.
- Добавлены начальные служебные файлы проекта и точки входа для будущего кода.
- Подготовлена проектная документация `Stellar-Energy-Documentation.md`.
- Подготовлен файл `README.md` с описанием назначения и планов развития мода.
- Зафиксирована общая архитектура двух направлений: **Plasma Power** и **Stellar Power**.

### Запланировано
- Первой в разработку поступает ветка **Plasma Power**: четыре технологических уровня плазменных реакторов и соответствующих генераторов.
- Предусмотрена совместимость с Factorio 2.1, Space Age и установленной в сборке системой из 20 уровней качества.
- В документации описана будущая ветка **Stellar Power**: сбор энергии возле звезды, передача энергетическим лучом через орбитальные станции, приём планетарными зеркалами и преобразование энергии в тепло.

### Известные ограничения
- Это начальный каркас проекта, а не функциональный релиз мода.
- Игровые прототипы, рецепты, технологии, графика, анимации и рабочая Lua-логика пока не реализованы.
- Созданные файлы кода пока являются пустыми файлами или начальными заготовками структуры.
- Plasma Power и Stellar Power пока не добавляют работающую генерацию энергии в игру.

---

[0.0.1]: https://github.com/

## 0.0.3

- Зарегистрированы обработчики runtime-событий при загрузке `control.lua`, а не только в `on_init` и `on_configuration_changed`.
- Инициализировано постоянное хранилище в lifecycle-обработчиках.
- Добавлена диагностика переходов условий видимости плазменного ядра.

### English

- Register runtime event handlers during `control.lua` loading, not only during `on_init` and `on_configuration_changed`.
- Initialize persistent storage in lifecycle callbacks.
- Add transition-only diagnostics for plasma-core visibility conditions.

## 0.0.4

### Русский

- Добавлена новая графика теплообменника `heat_exchanger_480x320.png` размером 480×320 пикселей.
- Теплообменник переведён на footprint 15×10 клеток с `scale = 1.0`.
- Определены четыре внешних патрубка по изображению: два слева и два справа.
- Для игрового теста все четыре патрубка подключены как входы воды; внешние соединения плазмы и пара временно отключены.

### English

- Added the supplied 480×320 heat-exchanger artwork.
- Switched the exchanger footprint to 15×10 tiles with `scale = 1.0`.
- Mapped four external terminals from the artwork: two on the left and two on the right.
- For the gameplay alignment test, all four terminals are water inputs; external plasma and steam connections are temporarily disabled.
