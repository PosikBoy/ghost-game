# Скиллы Codex для «Дома, которого нет»

Открой проект в каталоге с `project.godot`. Codex подбирает [локальные скиллы](../.agents/skills/) по задаче. Для явного вызова напиши `$` перед именем. В одном запросе можно совместить несколько скиллов.

## С чего начать

| Скилл | Пример запроса |
| --- | --- |
| [ghost-product](../.agents/skills/ghost-product/SKILL.md) | `$ghost-product Что вырезать из первой пробы, чтобы всё ещё проверить желание вернуться к Нине?` |
| [ghost-pixel-art](../.agents/skills/ghost-pixel-art/SKILL.md) | `$ghost-pixel-art Подготовь задание художнику на кухню до стука и после ответа соседа.` |
| [ghost-touch-ux](../.agents/skills/ghost-touch-ux/SKILL.md) | `$ghost-touch-ux Проверь, поместятся ли подсказка и клавиши перестука на ширине 320 с крупным шрифтом.` |
| [ghost-narrative](../.agents/skills/ghost-narrative/SKILL.md) | `$ghost-narrative Напиши две реакции Семёна на ошибку без спойлеров.` |
| [ghost-economy](../.agents/skills/ghost-economy/SKILL.md) | `$ghost-economy Сравни два маршрута до покупки радио с учётом второй лампочки.` |
| [ghost-gameplay](../.agents/skills/ghost-gameplay/SKILL.md) | `$ghost-gameplay Реализуй касание лампы, реакцию Нины и первую покупку по архитектуре проекта.` |
| [ghost-qa](../.agents/skills/ghost-qa/SKILL.md) | `$ghost-qa Проверь повторное начисление после сворачивания и перезапуска.` |
| [ghost-playtest](../.agents/skills/ghost-playtest/SKILL.md) | `$ghost-playtest Подготовь карточки для первой пробы и отдельный лист наблюдений ведущего.` |
| [ghost-run](../.agents/skills/ghost-run/SKILL.md) | `$ghost-run Проверь окружение и запусти кухню отдельно, если сцена уже есть.` |

## Разработка целой фичи и автотесты

| Скилл | Пример запроса |
| --- | --- |
| `$ghost-game-feature` | Реализуй первую просьбу Нины. Параллельно поручай субагентам независимые части механики, сцены и тестов. Объедини результат и запусти `make check`. |
| `$ghost-game-testing` | Проверь кухню на трёх размерах экрана и покажи разницу с эталонами. |

[Команды и примеры тестов](testing.md) · [Правила параллельной работы](../AGENTS.md)

Для задачи от продуктового сценария до интеграции и документации в проекте есть [ghost-game-feature](../.agents/skills/ghost-game-feature/SKILL.md). Для запуска и добавления тестов через Makefile есть [ghost-game-testing](../.agents/skills/ghost-game-testing/SKILL.md). Для отдельной игровой механики подойдёт `ghost-gameplay`, а для выбора граничных сценариев — `ghost-qa`.

## Специализированные скиллы

| Задача | Скиллы |
| --- | --- |
| Типизация, сцены и взаимодействие узлов | `godot-gdscript`, `godot-nodes-scenes`, `godot-signals-groups` |
| Описания комнат, ветки диалога, прогресс | `godot-resources`, `dialogue-systems`, `save-systems` |
| Компоновка экранов и реализация в Godot | `game-ui-ux`, `godot-ui-control` |
| Движение, звук и эффекты | `godot-animation`, `godot-audio`, `godot-shaders` |
| Автотесты, профилирование и экспорт | `godot-gdscript-headless-testing`, `performance-optimization`, `godot-export` |

Скиллы `ghost-*` опираются на [продуктовые решения](product-decisions/README.md) и [архитектуру](architecture.md). Остальные 14 взяты без изменений из [awesome-gamedev-agent-skills, ревизия 47ad654](https://github.com/gamedev-skills/awesome-gamedev-agent-skills/tree/47ad654288b1dfa9056d8109af64e0e337e9e4d9/skills) из разделов `godot` и `disciplines`. Сохранены [лицензия Apache 2.0](../.agents/licenses/awesome-gamedev-agent-skills/LICENSE) и [сведения об авторах](../.agents/licenses/awesome-gamedev-agent-skills/NOTICE). Упоминания других скиллов в исходной коллекции относятся к полному каталогу.
