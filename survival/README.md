# Шаблон проекта «Выживание на поле» (Godot 4)

Шаблон для задачи «Выживание на поле». Студенту достаточно реализовать метод `choose_action(observation)` в файле `controllers/controller.gd`.

## Быстрый старт

Требуется Godot 4.8 (проект использует `TileMapLayer`; для Godot 4.2 и ниже потребуется заменить его на `TileMap`).

```text
godot --path . -- --mode=play --seed=42
godot --path . -- --mode=play --seed=42 --record=user://records/m42.json
godot --path . -- --mode=replay --replay=user://records/m42.json
godot --headless --path . -- --mode=tournament --config=res://tournament/default_tournament.json --output=user://results
godot --headless --path . --script res://tests/run_tests.gd
```

В режиме `play` запускается визуализация матча со студенческим контроллером и тестовыми ботами. В режиме `replay` матч воспроизводится по JSON-записи. В режиме `tournament` выполняется headless-серия матчей, сохраняются CSV и записи матчей.

## Структура проекта

```text
res://
├── project.godot
├── assets/                         # тайлы и изображения
├── config/
│   └── default_config.tres         # конфигурация матча по умолчанию
├── core/                           # модель матча, не зависит от сцен
│   ├── survival_config.gd
│   ├── grid.gd
│   ├── agent_state.gd
│   ├── rng_streams.gd
│   ├── game_state.gd
│   ├── map_generator.gd
│   ├── observation_builder.gd
│   ├── action_validator.gd
│   ├── turn_resolver.gd
│   ├── match_session.gd
│   ├── match_runner.gd
│   ├── match_recorder.gd
│   └── match_result.gd
├── controllers/
│   ├── survival_controller.gd      # базовый класс для студентов
│   ├── controller.gd               # заглушка студента
│   ├── bot_random.gd
│   ├── bot_greedy.gd
│   ├── bot_cautious.gd
│   └── replay_controller.gd
├── scenes/
│   ├── main.tscn / main.gd
│   ├── arena.tscn / arena.gd
│   ├── agent_view.tscn / agent_view.gd
│   ├── food_view.tscn / food_view.gd
│   └── hud.tscn / hud.gd
├── tournament/
│   ├── tournament_config.gd
│   ├── tournament_runner.gd
│   ├── tournament_results.gd
│   └── default_tournament.json
├── tools/
│   └── cli_args.gd
└── tests/
    └── run_tests.gd
```

## Архитектура

- **Модель и представление разделены.** `core/` реализовано на `RefCounted` и не зависит от сцен. Матчи и турниры запускаются в headless-режиме через `MatchRunner` / `MatchSession`.
- **Наблюдение вместо состояния мира.** Контроллер получает только словарь наблюдения из `ObservationBuilder.build`. Ссылки на `GameState`, `Grid` и сцены не передаются. Наблюдение строится после списания базового расхода энергии.
- **Раздельные потоки случайности.** `RngStreams` создаёт отдельные генераторы для карты, спавна, еды и разрешения столкновений. Контроллер получает собственный `RandomNumberGenerator` в `reset`, поэтому его случайные вызовы не влияют на симуляцию.
- **Детерминизм.** Одинаковые `seed`, конфигурация, состав группы, стартовые позиции и действия дают одинаковый результат. Запись матча сохраняет `seed`, конфигурацию, состав группы, стартовые позиции, действия, события и результат.
- **Одновременность хода.** Порядок фаз в `TurnResolver.resolve_tick`: базовый расход энергии → снимок и наблюдения → сбор действий → атаки по снимку → перемещения выживших → еда → голод → восстановление еды → `tick += 1`.

### Формат наблюдения

```gdscript
{
    "tick": 42,
    "self": {
        "position": Vector2i(10, 8),
        "health": 80,
        "energy": 35
    },
    "visible_cells": [
        {
            "position": Vector2i(11, 8),
            "terrain": "floor",
            "has_food": true,
            "agent": null
        },
        {
            "position": Vector2i(10, 9),
            "terrain": "floor",
            "has_food": false,
            "agent": {
                "id": 3,
                "health": 60
            }
        }
    ]
}
```

### Возможные действия

```gdscript
{"type": "move", "direction": Vector2i(1, 0)}
{"type": "attack", "target_id": 3}
{"type": "wait"}
```

Некорректное действие (не тот тип, недопустимое направление, невидимая или не соседняя цель) заменяется на `wait` и фиксируется событием `invalid_action` с причиной.

## Как добавить свою стратегию

1. Открыть `controllers/controller.gd`.
2. Реализовать `choose_action(observation: Dictionary) -> Dictionary`, возвращая одно из допустимых действий.
3. При необходимости хранить память между ходами в полях класса. Перед каждым матчем симулятор создаёт новый экземпляр контроллера и вызывает `reset(agent_id, seed_value)`; используйте унаследованный `rng` для случайности.
4. Запустить матч и турнир:

```text
godot --path . -- --mode=play --seed=42
godot --headless --path . -- --mode=tournament --config=res://tournament/default_tournament.json --output=user://results
```

После турнира сводка сохраняется в `results.csv` в каталоге `--output`, записи матчей — в `<output>/matches/match_<seed>_<index>.json`. Для своей учебной работы заполните `README.md` и `report.md` по требованиям условия задачи.

## Тестовые боты

- `bot_random.gd` — случайный выбор среди `wait`, допустимых перемещений и атак на видимого более слабого соседа.
- `bot_greedy.gd` — идёт к ближайшей видимой еде по манхэттенскому расстоянию, атакует более слабого соседа.
- `bot_cautious.gd` — как `bot_greedy`, но штрафует клетки рядом с более здоровыми противниками.

## Турнир

`tournament/default_tournament.json` задаёт список контроллеров, `seed`, число матчей на `seed`, размер состава группы, лимит ходов и флаг сохранения записей. Турнир циклически сдвигает состав группы и заполняет свободные места тестовыми ботами, меняет порядок участников и стартовые позиции по отдельному потоку случайности, запускает матчи через `MatchRunner.run_headless` и агрегирует метрики в `TournamentResults`.

Метрики и сортировка:

- `avg_survival` — среднее число прожитых ходов (основная метрика);
- `full_limit_rate` — доля матчей, в которых персонаж дожил до `max_ticks`;
- `avg_remaining_health` — среднее оставшееся здоровье (для погибших — 0);
- `avg_attacks`, `avg_kills` — дополнительная статистика.

## Тесты

```text
godot --headless --path . --script res://tests/run_tests.gd
```

Скрипт проверяет конфигурацию, генератор карты, построение наблюдения, энергию и еду, атаки, перемещения, изоляцию контроллеров, воспроизведение матча и турнир.
