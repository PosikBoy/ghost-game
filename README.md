# Дом, которого нет

> В пятиэтажке звонит шестой этаж. Ты работаешь здесь привидением.

Сюжетный 2D-айдлер для телефона. В прототипе можно познакомиться с Ниной, подать знак светом и оставить лампу мигать самостоятельно. Остальные части [первого эпизода](docs/product-decisions/00-implementation.md) в разработке.

<img src="tests/screenshots/baselines/kitchen_ru_360x800.png" width="216" alt="Нина за столом в кухне с двумя чашками">

## Как поиграть

1. Открой [project.godot](project.godot) в Godot 4.8 и нажми **F5**. Для просмотра кухни отдельно открой [kitchen.tscn](rooms/kitchen/kitchen.tscn) и нажми F6.
2. Коснись лампы или удерживай «Мигнуть» шесть секунд. Нина пододвинет чашку. Потрать 12 единиц страха на «Мигать самой». Теперь лампа приносит одну единицу в секунду.
3. Шестерёнка открывает выбор языка, крупный текст и уменьшение движения. В отладочной сборке через настройки или **F3** доступны [тестовые профили](docs/testing.md#отладка).

## Для разработки

Понадобятся Godot 4.8, Python 3.11 и Make. Укажи путь к исполняемому файлу движка в `GODOT_BIN`, если он недоступен через PATH или Applications.

```sh
make setup
make check
make build
```

Для скриншотов нужен графический сеанс. Без окна можно запустить `make lint test`. Пакет данных запускается командой `godot --main-pack .artifacts/build/ghost-game.pck`. Готовый тестовый архив для Linux доступен в артефактах успешного [запуска GitHub Actions](https://github.com/PosikBoy/ghost-game/actions/workflows/check.yml).

- [Замысел, механики и прогрессия](docs/product-decisions/README.md)
- [Структура проекта и связи сцен](docs/architecture.md)
- [Тесты, отладка и сборка](docs/testing.md)
- [Навыки Codex](docs/codex-skills.md) и [работа с субагентами](AGENTS.md)

В интерфейсе используется [Golos Text](https://github.com/google/fonts/tree/main/ofl/golostext) по [SIL Open Font License 1.1](ui/theme/OFL.txt).
