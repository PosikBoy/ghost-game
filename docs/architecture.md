# «Дом, которого нет» · Структура файлов Godot

Проект [первого эпизода](product-decisions/06-first-episode.md) использует [Godot 4.8](../project.godot) и типизированный GDScript.

**Одна комната — одна папка. Одна общая механика — одна папка.** Если меняется реакция Нины на неверный ответ, открываем `rooms/kitchen/`. Если меняется правило подсказок для всех жильцов, открываем `features/knock/`. Сцену, её скрипт, графику и звуки удобно видеть рядом в панели FileSystem. Такую группировку рекомендуют [Godot](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html) и [GDQuest](https://gdquest.gitbook.io/gdquests-guidelines/godot-gdscript-guidelines#file-naming-and-folder-conventions).

[GameState](../main/game_state.gd) сохраняет прогресс в формате v3. Он читает кухню v1 и v2, сохраняет дополнительные поля и переносит уже купленные улучшения. [SaveGame](../main/save_game.gd) защищает более новые версии от перезаписи.

Вариант «Следы в муке» включается в настройках. [FlourTrail](../features/flour/flour_trail.gd) хранит место и число отпечатков в необязательном поле `flour` сохранения v3. Main передаёт число автоматических вспышек на видимой кухне. Доход за время отсутствия и ручные касания дорожку не продвигают. [FlourArt](../rooms/kitchen/flour_art.gd) рисует её внутри Kitchen.

После третьего следа игрок может оставить печенье. [SaveGame.load_into](../main/save_game.gd) меняет `waiting` на `answered` и записывает результат до передачи состояния в игру, даже если с выхода не прошло ни миллисекунды. Обычное восстановление снимка, смена комнаты и возврат из паузы оставляют печенье на месте.

## С чего начать

Корень `res://` совпадает с каталогом `project.godot`. За первый игровой сценарий отвечают следующие файлы.

```text
res://
├── project.godot
├── main/
│   ├── main.tscn, main.gd             запуск, ввод, связи между сценами
│   ├── game_state.gd, game_clock.gd   прогресс и время
│   └── save_game.gd, debug_panel.gd   сохранение и отладка
├── rooms/
│   ├── kitchen/                      kitchen.tscn и kitchen.gd
│   └── workshop/                     отладочный просмотр мастерской
├── features/economy/
│   ├── balance.gd, balance.tres       схема и параметры баланса
│   └── economy.gd, purchase_panel.tscn
├── ui/
│   ├── action_button.gd, dialogue_bubble.tscn, room_header.gd
│   ├── settings/                     панель и настройки игрока
│   └── theme/                        тема, палитра, шрифт и лицензия
├── i18n/                             ru.po и en.po
└── tests/                            unit, functional, screenshots, fixtures
```

## Как проходит действие игрока

1. [GameMain](../main/main.gd) связывает кнопки, комнату и модель. [ActionButton](../ui/action_button.gd) передаёт `started` и `ended` для удержания. Покупка проходит по `confirmed` при отпускании. Свайп, отмена и потеря фокуса прерывают действие.
2. [GameState](../main/game_state.gd) принимает `press()`, `release()`, `advance(ms)` и `buy_lamp()`. Модель владеет изменяемым прогрессом. Правила общие для всех способов ввода. Цены и ставки меняем в [balance.tres](../features/economy/balance.tres) и сверяем с [прогрессией](product-decisions/03-progression.md).
3. [GameClock](../main/game_clock.gd) переводит время кадра в миллисекунды с сохранением дробной части. При паузе и возврате учитываем только ещё не оплаченный интервал, максимум 8 часов. Анимации комнат могут иметь свой ритм. Награду рассчитывает только модель. В тесте задаём `manual = true` до добавления Main в дерево и передаём время явно.
4. `render_state()` обновляет панели и вызывает у комнаты `present(stage, lit, solved, letter, reduced)`. Кухня возвращает локальный центр лампы через `lamp_center()`. После изменения размера комнаты Main совмещает с ним кнопку. Комнату можно открыть через F6 без сохранения и экономики.
5. [SaveGame](../main/save_game.gd) читает и пишет версионированный снимок `user://progress.json` с отметкой времени. Файл заменяем через временный, предыдущую рабочую версию храним в `.bak`. При более новой версии формата запись блокируется. Настройки храним отдельно в `user://settings.cfg`. При добавлении поля обнови `snapshot()`, `restore()`, проверку старых данных и тестовые состояния.

## Экран и ресурсы

Базовый портретный экран 360×800, режим `canvas_items`, аспект `expand`. На iOS и Android Main пересчитывает безопасные поля в координаты интерфейса. Для интерактивных элементов оставляем минимум 48×48 и промежуток 8. Сверяем короткий экран и крупный текст на [трёх размерах](testing.md).

Кухня рисуется кодом на целочисленной сетке. Для новых пиксельных PNG выбираем сжатие без потерь, отключаем mipmaps, используем фильтр nearest и проверяем края на целевом масштабе. Общие цвета определяет [Palette](../ui/theme/palette.gd). [Тема](../ui/theme/game_theme.tres) назначена на Main, включает Golos Text с кириллицей. Кнопки, шапку и диалог переиспользуем из `ui/`. Слова и цены выводим поверх рисунка. [Правила импорта](../.agents/skills/ghost-assets/SKILL.md).

## Интернационализация с первой сцены

[Решение по RU и EN](product-decisions/00a-i18n.md) относится ко всем пяти итерациям. Каталоги `res://i18n/ru.po` и `res://i18n/en.po` регистрируем в `project.godot`. Переводы находятся вне `docs/`, которую Godot исключает из импорта. Для работы используем [штатную локализацию Godot 4.8](https://docs.godotengine.org/en/4.8/tutorials/i18n/internationalizing_games.html).

Панель языка относится к `ui/`. При старте до первой реплики восстанавливаем из `user://` выбор System, ru или en. Выбор языка относится к настройкам игрока и не откатывается с сохранением дежурства. Все комнаты используют одни сцены и одни правила. В ресурсах храним ключи текстов. В прогрессе храним ID событий и параметры для отображения. При смене языка обновляем текущие подписи и открытые реплики без повторного запуска действий и списаний.

## Интернационализация с первой сцены

[Решение по RU и EN](product-decisions/00a-i18n.md) относится ко всем пяти итерациям. Каталоги `res://i18n/ru.po` и `res://i18n/en.po` регистрируем в `project.godot`. Переводы находятся вне `docs/`, которую Godot исключает из импорта. Для работы используем [штатную локализацию Godot 4.8](https://docs.godotengine.org/en/4.8/tutorials/i18n/internationalizing_games.html).

Панель языка относится к `ui/`. При старте до первой реплики восстанавливаем из `user://` выбор System, ru или en. Выбор языка относится к настройкам игрока и не откатывается с сохранением дежурства. Все комнаты используют одни сцены и одни правила. В ресурсах храним ключи текстов. В прогрессе храним ID событий и параметры для отображения. При смене языка обновляем текущие подписи и открытые реплики без повторного запуска действий и списаний.

## Как вырастет дерево к концу демо

Папки появляются вместе с первой задачей для них. В дереве показаны основные файлы. У сцен с отдельным скриптом подразумевается соседний `.gd` с тем же именем.

```text
res://
├── project.godot
├── main/                             запуск и переходы между экранами
│   ├── main.tscn
│   ├── main.gd
│   ├── game_state.gd                 прогресс игрока
│   └── save_game.gd                  чтение и запись сохранения
├── house/                            общий вид дома
│   ├── house.tscn
│   └── floor_strip.tscn              повторяемая полоса этажа
├── rooms/
│   ├── room_definition.gd            тип описания комнаты
│   ├── kitchen/
│   │   ├── kitchen.tscn
│   │   ├── kitchen.gd
│   │   ├── kitchen.tres              описание кухни и ссылки на её ресурсы
│   │   ├── kitchen_background.png
│   │   ├── kitchen_strip.png         миниатюра для общего вида
│   │   ├── lamp.png
│   │   ├── nina.tscn
│   │   ├── spoon.wav
│   │   ├── connection_check.tres     просьба Нины и реакции на ответы
│   │   └── nina_letter.tres
│   └── workshop/
│       ├── workshop.tscn
│       ├── workshop.gd
│       ├── workshop.tres
│       ├── workshop_background.png
│       ├── workshop_strip.png
│       ├── semyon.tscn
│       ├── wake_radio.tres
│       └── semyon_letter.tres
├── actors/
│   └── vera/                         Вера появляется в разных комнатах
│       ├── vera.tscn
│       └── vera.png
├── features/
│   ├── economy/
│   │   ├── economy.gd
│   │   ├── balance.gd
│   │   ├── balance.tres
│   │   └── purchase_panel.tscn
│   ├── knock/                        перестук
│   │   ├── knock_request.gd          тип просьбы
│   │   ├── knock_rules.gd
│   │   └── knock_panel.tscn
│   ├── echo/                         назначение эха и доставка писем
│   │   ├── echo_rules.gd
│   │   ├── letter.gd                 тип письма
│   │   └── echo_panel.tscn
│   └── journal/
│       ├── journal.tscn
│       └── letter_view.tscn
├── ui/                               оформление и общие элементы
│   ├── theme/
│   │   └── game_theme.tres
│   └── dialogue_bubble.tscn
├── Makefile                          команды разработки и тестов
├── tools/                            запуск проверок и их зависимости
├── tests/
│   ├── test_runner.gd
│   ├── unit/                         правила, экономика, расчёты
│   ├── functional/                   действия в сценах, сохранения
│   ├── fixtures/                     изолированные тестовые сцены
│   └── screenshots/
│       └── baselines/                эталонные PNG
└── docs/
    ├── architecture.md
    ├── testing.md
    ├── codex-skills.md
    └── product-decisions/
```

Для разработки фичи используй [ghost-game-feature](../.agents/skills/ghost-game-feature/SKILL.md). [Руководство по тестированию](testing.md) описывает команды, добавление тестов и разделение работы между субагентами. Обычный игровой путь независим от `tests/` и `tools/`. В отладочном режиме Main может загрузить копию ресурса из `tests/fixtures/states/` для временного профиля.

## Как выбрать место для файла

| Задача | Куда идти |
| --- | --- |
| Изменить шестой огонёк в отражении | `rooms/kitchen/kitchen.tscn`. Если у окна появятся собственные состояния и анимации, выделить `rooms/kitchen/window.tscn` |
| Изменить, как выглядят все этажи при прокрутке | `house/floor_strip.tscn`. Рисунок конкретной квартиры остаётся рядом с её крупным планом |
| Заменить пару «батарея → радио» | `rooms/workshop/wake_radio.tres`. Формат всех просьб описывает `features/knock/knock_request.gd` |
| Изменить клавиши перестука | `features/knock/knock_panel.tscn`. Панель нужна только этой механике, даже когда открывается в разных комнатах |
| Изменить письмо Нины, время его доставки или вид бумаги | Текст в `rooms/kitchen/nina_letter.tres`, доставка в `features/echo/echo_rules.gd`, отображение в `features/journal/letter_view.tscn` |
| Поменять шрифт и отступы во всех панелях | `ui/theme/game_theme.tres` и файлы шрифтов рядом |
| Исправить потерю черновика после перезапуска | `main/game_state.gd`, `main/save_game.gd` и проверка в `tests/functional/test_save.gd` |

**Граница между папками.** Кухня и мастерская запускаются отдельно через «Запустить текущую сцену». Каждая обращается только к своим узлам. Связи с соседними сценами, панелями и состоянием игры устанавливает `Main`. Так можно проверить анимацию ложки без загрузки журнала и прохождения обучения. См. [рекомендации Godot по организации сцен](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html).

**Когда выносить общее.** Пока Нина появляется только на кухне, держим её там. Если Нина появится в самостоятельной сцене собрания, переносим её вместе со спрайтами в `actors/nina/`. Если в комнате накопятся десятки кадров одного персонажа, сначала собираем их в локальную папку `rooms/kitchen/nina/`. По тому же принципу группируем звуки и эффекты.

## Как добавить следующий этаж

После проверки демо первой кандидаткой станет Лида с [двумя вариантами ответа](product-decisions/02-mechanics.md).

1. Создать `rooms/piano_room/`. Положить туда `piano_room.tscn`, фон, миниатюру этажа, Лиду и ресурс просьбы.
2. Собрать ссылки на сцену, миниатюру и просьбу в `piano_room.tres` типа `RoomDefinition`. Добавить ресурс в список комнат на `Main` через инспектор. Имя папки остаётся стабильным при изменении порядка этажей.
3. Добавить цену доступа в `features/economy/balance.tres`. Для первого ветвления расширить `features/knock/` и `tests/unit/test_knock.gd`. Оба конкретных исхода Лиды описать в её папке.

Так новая квартира подключается без правок в кухне и мастерской. При повторном визите в ту же комнату используем прежнюю сцену. Если у неё накопятся просьбы разных дежурств, соберём их в локальной папке `requests/`.

Для демо достаточно [одной валюты](product-decisions/03a-currencies.md). Если дойдём до [магазина и оформления](product-decisions/03b-monetization.md), витрина получит свою папку `features/shop/`, а сменные обои кухни останутся в `rooms/kitchen/`. Постоянные покупки профиля тогда стоит хранить в `main/profile.gd` отдельно от прогресса текущего дежурства, чтобы перемотка не отменяла покупки.

## Договорённости для редактора и Git

- **Имена.** Для игровых файлов и папок используем английский `snake_case`, для узлов и классов — `PascalCase`. Например, `knock_panel.tscn`, `knock_panel.gd` и корневой узел `KnockPanel`. По имени сцены легко найти её скрипт. [Соглашения Godot](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html#style-guide).
- **Перемещения.** Переносим и переименовываем игровые ресурсы через панель FileSystem в Godot. Затем проверяем строковые пути в коде и открываем зависимые сцены. Сохранения пишем в `user://`, комнаты в них обозначаем стабильными идентификаторами вроде `kitchen`. [Файловая система Godot](https://docs.godotengine.org/en/stable/tutorials/scripting/filesystem.html).
- **Версионирование.** Храним вместе с исходниками [настройки импорта `*.import`](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/import_process.html#files-generated) и [файлы `*.uid`](https://godotengine.org/article/uid-changes-coming-to-godot-4-4/). Кеш `.godot/` и сгенерированные из CSV `*.translation` [исключаем из Git](https://docs.godotengine.org/en/stable/tutorials/best_practices/version_control_systems.html#files-to-exclude-from-vcs).
- **Рабочие материалы.** Для документации добавлен пустой `docs/.gdignore`. Когда появятся исходники рисунков, можно хранить их в `art_source/` с собственным `.gdignore`, повторяя пути комнат. Готовые PNG экспортируем рядом со сценой. Godot [пропускает такие каталоги](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html#ignoring-specific-folders), поэтому в них нельзя класть ресурсы, которые загружает игра.
- **Расширения.** Сторонние плагины, в том числе тестовый плагин, если он понадобится, устанавливаем в корневой `addons/`. Собственные тесты остаются в `tests/`.
