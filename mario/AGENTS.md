# Mario — заметки по проекту

Файл для возвращения к разработке. 

## Общее

- Движок: **Godot 4.7.2** (forward_plus, D3D12, Jolt Physics).
- Проект: `C:\Projects\godot\mario` (`project.godot`, main scene — `res://scenes/main.tscn`).
- Работать только в папке `mario`, остальные папки (`dude`, `ui_dude`) не трогать.
- `window/stretch/mode="viewport"`, опорное разрешение сцены — 1152×648.
- Исполняемый файл Godot на машине:
  `C:\Users\Vanya\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`

## Управление и input actions (`project.godot`)

| Действие | Клавиши |
| --- | --- |
| `left` / `right` | A/D, стрелки влево/вправо |
| `up` / `down` | W/S, стрелки вверх/вниз |
| `run` | Shift |
| `pause` | Esc |
| `toggle_fullscreen` | F11 |

## Сцена `scenes/main.tscn` (корень `Main`, `scripts/main.gd`, `class_name Main`)

Дерево:

- `Main` — `process_mode = ALWAYS (3)`. Обрабатывает глобальный ввод (`_input`), поэтому Esc и F11 работают на паузе.
  - `Level` — `Node`, `process_mode = PAUSABLE (1)`. Сюда `load_level()` добавляет текущий уровень.
  - `Player` — инстанс `scenes/characters/player.tscn`, `process_mode = PAUSABLE (1)`, `scale = 2`.
  - `UI` — `CanvasLayer` (наследует ALWAYS от `Main`):
    - `Hud` — `HBoxContainer`, скрипт `scripts/ui/hud.gd` (`GameHud`), позиция (16, 16).
    - `Menu` — `Control`, скрипт `scripts/ui/menu.gd` (`PauseMenu`), изначально скрыто. Содержит затемнение, панель с заголовком «Пауза» и кнопками `%ContinueButton` («Продолжить») и `%MainMenuButton` («Главное меню»).
    - `MainMenu` — `Control`, скрипт `scripts/ui/main_menu.gd` (`MainMenu`). Центрированная панель с кнопками `%StartGameButton` («Начать игру») и `%MainMenuQuitButton` («Выйти из игры»).

> Важно: `Main` всегда активен, а `Level` и `Player` — `PAUSABLE`. Если добавлять новые игровые ноды напрямую в `Main`, им нужно ставить `process_mode = PAUSABLE`, иначе они не будут вставать на паузу. Ноды внутри `Level` наследуют паузу от него.

### Логика `main.gd`

- `levels`: `"menu"` → `scenes/levels/menu.tscn`, `"training"` → `scenes/levels/training.tscn`.
- `_ready()`: `hud._set_player(player)`, `menu.main = self`, `main_menu.main = self`, `_open_main_menu()`, `load_settings()`.
- `load_level(name)`: освобождает `current_level`, инстанцирует сцену, назначает `current_level.player = player` до `add_child` (уровни используют `player` в своём `_ready`).
- `_open_main_menu()`: показывает `MainMenu`, скрывает HUD и игрока, ставит игроку `PROCESS_MODE_DISABLED`, грузит уровень `"menu"`.
- `_close_main_menu()`: скрывает `MainMenu`, показывает HUD и игрока, возвращает игроку `PROCESS_MODE_PAUSABLE`.
- `start_game()`: `_close_main_menu()`, затем `load_level("training")`.
- `return_to_main_menu()`: снимает `paused`, скрывает меню паузы, вызывает `_open_main_menu()`.
- `toggle_pause()`: в главном меню игнорируется; иначе переключает `get_tree().paused` и `menu.visible`.
- `quit()`: снимает паузу и вызывает `get_tree().quit()`.
- `_input(event)`: action `pause` → `toggle_pause()`, `toggle_fullscreen` → `toggle_fullscreen()` (без echo).
- `save_settings()` / `load_settings()` — заготовки через `ConfigFile` (`user://mario.cfg`). `menu.get_settings()` / `menu.load_settings()` пока не реализованы, вызовы закомментированы.
- Комментарии-заготовки: `menu.update_levels(...)`, `menu.level_changed`.

## UI-скрипты

- `scripts/ui/hud.gd` (`GameHud extends HBoxContainer`):
  - `preload("res://assets/ui/heart.png")` (28×26, сгенерирована, лежит в `assets/ui/`).
  - `_set_player(player)` подключает `player.health_changed` и `player.max_health.value_changed`.
  - `_refresh(current, max_value)` пересоздаёт сердца как `TextureProgressBar`: `texture_under = texture_progress = HEART_TEXTURE`, `tint_under = EMPTY_TINT`, `max_value = 1`, дробное здоровье обрезает сердце слева направо; `reset_size()` подгоняет контейнер.
- `scripts/ui/menu.gd` (`PauseMenu`): использует `var main: Main`; «Продолжить» → `main.toggle_pause()`, «Главное меню» → `main.return_to_main_menu()`; при показе фокус на «Продолжить». Esc здесь не обрабатывается — только в `main.gd`.
- `scripts/ui/main_menu.gd` (`MainMenu`): использует `var main: Main`; «Начать игру» → `main.start_game()`, «Выйти из игры» → `main.quit()`; при показе фокус на «Начать игру».

## Уровни

### `scenes/levels/menu.tscn` + `menu.gd` (главное меню / фон)

- Не игровой уровень, используется как фон главного меню.
- Скрипт: получает `player.camera`, ставит `camera.enabled = false`; игрок сюда не спавнится и в главном меню скрыт/отключён.
- Содержит `Background` (3 `Parallax2D`), `Spawn`, `BonusBox`, `AudioStreamPlayer` (музыка, шина `Music`, autoplay), `Tiles` (`Ground`, `Grass`, `Decorations`). Планировка сцены редактировалась вручную.

### `scenes/levels/training.tscn` + `training.gd`

- Обучающий/игровой уровень. Скрипт:
  - в `_ready`: `camera = player.camera`, `camera.enabled = true`, лимиты `left = 0`, `bottom = 648`, `top = 0`, `player.position = $Spawn.global_position`;
  - в `_physics_process`: определяет тайл под ногами в `$Tiles/Grass`, применяет `apply_tile_effects(td)`;
  - эффекты тайла: custom data `isSliding` → `player.sliding_speed.modify(&"surface_sliding", 40, ADD, 0.1)`, `speed > 0` → `player.speed.modify(&"surface_speed", speed, MULT, 0.1)`.
- Содержит `Background` (3 `Parallax2D`), `Spawn` (609, 381), `StaticBody2D` с коллизией пола, `BonusBox`, `AudioStreamPlayer`, `Tiles` (`Ground`, `Grass`, `Decorations`, `TileMapLayer`, scale 3.7, nearest filter).

### Добавление нового уровня

1. Сцена-корень `Node2D` со скриптом, у которого есть поле `var player: Player` (назначается из `Main.load_level` до `add_child`).
2. Добавить `preload("res://scenes/levels/....tscn")` в `Main.levels`.
3. Загрузить через `load_level("имя")`; при необходимости учесть камеру (`player.camera`), спавн и UI.

## Игрок (`scenes/characters/player.gd`, `scenes/characters/player.tscn`)

- `CharacterBody2D`, `class_name Player`.
- Сигналы: `health_changed(current: float, max_val: float)`, `died`.
- Характеристики — `Stat` через `StatManager` (`sm`): `speed` 300, `sliding_speed` 1, `jump_velocity` 400, `gravity_scale` 1, `wall_slide_speed` 70, `stun_time` 0.5, `max_jumps` 2, `pickup_distance` 40, `throw_force` 400, `max_health` 5 (мин. 1).
- `current_health` (старт 5): сеттер клампит `0..max_health.value`, эмитит `health_changed`, при 0 эмитит `died`. Методы `take_damage(amount)`, `heal(amount)`, `heal_full()`.
- `_physics_process`: `run` (Shift) временно умножает `speed` на 1.5; гравитация; `sm.tick(delta)`; `move_and_slide()`. Логика состояний вынесена в FSM.
- FSM-узел `fsm` (`scripts/fsm/fsm.gd`): состояния-дети `idle`, `walk`, `jump`, `air_jump`, `fall`, `fly`, `slide` (`scripts/fsm/player/*.gd`), `State` (`scripts/fsm/state.gd`) с сигналом `transition(old_state, new_state_name)`; имена состояний — имена нод в нижнем регистре.
- Анимации: `AnimatedSprite2D` + `play_animation()` (незацикленные анимации доигрываются), `_on_sprite_animation_finished()`.
- В сцене также `Area2D` (хитбокс), `Camera2D`, `StepPlayer`, `JumpPlayer`, `LandPlayer`.
- `scripts/fsm/slime/idle.gd` — заготовка FSM для слизня; врагов в сценах пока нет.

## Статистика (`scripts/stats/`)

- `StatManager` (`RefCounted`): массив `stats`, `new_stat(base, min, max)`, `tick(delta)`, `remove_modifier_by_id(id)`, `clear_all_modifiers()`.
- `Stat`: `base_value`, `value`, `min_value`, `max_value`, модификаторы по `id`; `modify(id, value, op, duration = -1.0)`, `remove_modifier(id)`, `tick(delta)` для временных модификаторов, пересчёт с клампом.
- `StatModifier`: `id`, `value`, `op` (`ADD` / `MULT`), `duration` (`-1` — постоянный, `> 0` — временный).

## Объекты

- `scenes/objects/bonus_box.tscn` + `bonus_box.gd`: при касании игроком `activate(player)` даёт `jump_velocity` ×2 на 5 сек (`modify(&"jump_bonus", 2, MULT, 5)`) и наносит `player.take_damage(1.5)`, после чего `queue_free()`. (Урон добавлен пользователем.)

## Ассеты

- `assets/player/` — спрайты игрока 32×32 (Idle, Run, Jump, Fall, Double Jump, Wall Jump, Hit).
- `assets/tiles/` — тайлы земли/травы и `ground_tile_set.tres`.
- `assets/parallax/` — фоны параллакса.
- `assets/objects/` — `bonus_box` текстуры, `decorations.png`, `items.png`, `coin_.png`, папка `fruits/`.
- `assets/enemies/` — новые ассеты (пока не используются в сценах).
- `assets/audio/` — музыка и SFX (`background.ogg`, `background_2.ogg`, `jump.ogg`, `step.ogg`, `landing.ogg`, `hit.ogg`, `attack.ogg`, `flame*.ogg`).
- `assets/ui/heart.png` — сгенерированное сердечко для HUD (28×26, прозрачный фон, красное с контуром и бликом).

## Реализованный функционал

- Главное меню на фоне уровня `menu`: кнопки «Начать игру» (переход на `training`) и «Выйти из игры».
- Пауза по Esc в игре: меню с кнопками «Продолжить» и «Главное меню»; `get_tree().paused`.
- HUD с сердцами, привязанный к `health` и `max_health` игрока.
- Система характеристик с временными/постоянными модификаторами.
- FSM игрока (idle/walk/jump/air_jump/fall/fly/slide).
- Уровень `training`: параллакс, тайлмап, спавн, музыка, эффекты скользких/ускоряющих тайлов, бонус-бокс.

## Известные заготовки / возможные следующие шаги

- Настройки: `save_settings()`/`load_settings()` в `main.gd` не доделаны, у `menu.gd` нет `get_settings()`/`load_settings()`, уровни в меню не выбираются (`menu.level_changed` закомментирован).
- Обработка `player.died` в `main.gd` не подключена; здоровье не сбрасывается при старте новой игры/возврате в меню.
- Враги: есть `assets/enemies/` и заготовка `scripts/fsm/slime/idle.gd`, но сцен врагов и полноценного взаимодействия нет (`_on_hitbox_area_entered` в `player.gd` пока только `print`/`pass`).
- HUD пересоздаёт все сердца при каждом обновлении — работает, но при желании можно оптимизировать.
- Отладочные `print("change state: ...")` в `fsm.gd` и `print(area)` в `player.gd`.

## Как проверять

Импорт/проверка парсинга:

```powershell
& "C:\Users\Vanya\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Projects\godot\mario" --import
```

Быстрый запуск main-сцены на несколько кадров:

```powershell
& "C:\Users\Vanya\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\Projects\godot\mario" --quit-after 10
```

Для функциональных проверок удобно временно создавать в `mario/` скрипт `extends SceneTree`:

- `_initialize()` вызывает `_run.call_deferred()`;
- в `_run()`: `var scene = load("res://scenes/main.tscn").instantiate(); root.add_child(scene); await process_frame`;
- эмуляция Esc: `InputEventAction` с `action = &"pause"`, `pressed = true`, `Input.parse_input_event(ev)`;
- не забывать удалять временные скрипты и их `.uid` после проверки.

Скриншот (без `--headless`): после `await RenderingServer.frame_post_draw` сохранить `root.get_texture().get_image().save_png(...)`.
Принудительный `quit()` в тестовом скрипте может давать предупреждения об утечках ObjectDB — это нормально для такого способа запуска.
