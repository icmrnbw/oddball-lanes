# Oddball Lanes (Godot 4.7)

Порт прототипа на Godot 4.7.2 (рендерер GL Compatibility, портретный 720×1280, Android).
Правила, состав бойцов, анимации по частям тела, расстановка по ролям и «сочность»
(хитстоп, тряска, пыль, искры) перенесены из HTML-прототипа один в один.

## Что внутри

| Папка / файл | Что это |
|---|---|
| `scripts/cv.gd` | Слой рисования в стиле HTML canvas (пути, заливки, обводки, клипы) поверх Godot |
| `scripts/critters.gd` | Все 15 бойцов (и дрон хакера) × 3 уровня и система анимаций |
| `scripts/frames.gd` | Кэш кадров: кадры запекаются в маленьких вьюпортах и читаются обратно в обрезанные текстуры (~4 МБ на бойца) |
| `scripts/critter_view.gd` | Боец на экране: тень, кольцо команды, свечение, кадр из кэша |
| `shaders/sticker.gdshader` | Белая высечка наклейки, тень и вспышка при ударе |
| `scripts/battle.gd` | Матч: драфт, линии, бой, бот (перенос `index.html`) |
| `scripts/save.gd` | Профиль и прогресс: кубки, арены, монеты, кристаллы, карты, прокачка, задания, магазин, история |
| `scripts/main.gd` | Оболочка: верхняя панель, нижние вкладки, переходы между экранами |
| `scripts/screens/*` | Экраны: главная, поиск соперника, результат, бойцы, магазин, задания, профиль, настройки, путь лиги |
| `scripts/sfx.gd` | Синтезированные звуки (заменяются файлами `res://audio/<имя>.ogg`) |
| `tools/balance.gd` | Симулятор матчей без отрисовки: процент побед каждого бойца и дуэли 1 на 1 |
| `tools/` | Служебное: генерация иконок, автопрогон экранов со скриншотами |

## Запуск на компьютере

1. Скачай Godot 4.7.2: https://godotengine.org/download (обычная версия, не .NET).
2. Открой Godot → Import → выбери `project.godot` из этой папки.
3. F5 — игра запустится в окне телефона.

## Тестовый APK

`oddball-lanes-godot.apk` в папке проекта собран здесь и подписан отладочным ключом.
Ставится на телефон как обычный APK (надо разрешить установку из неизвестных источников).
Если стоит старая версия-обёртка, сначала удали её: ключи подписи разные.

## Сборка AAB для Google Play (на твоём компьютере)

Google Play принимает только AAB, собранный через Gradle. Здесь Android SDK скачать нельзя,
поэтому этот шаг делается у тебя.

1. Установи **Android Studio** (https://developer.android.com/studio). При первом запуске
   она поставит Android SDK. В SDK Manager отметь: *Android SDK Platform 35*,
   *Android SDK Build-Tools 35*, *Android SDK Platform-Tools*, *Android SDK Command-line Tools*.
2. Установи **JDK 17** (например, Temurin 17).
3. В Godot: Editor → Editor Settings → Export → Android:
   * Java SDK Path → папка JDK 17;
   * Android SDK Path → папка SDK (Android Studio показывает её в SDK Manager).
4. Editor → Manage Export Templates → Download and Install.
5. Project → Install Android Build Template.
6. Создай ключ загрузки (один раз, храни файл и пароль в надёжном месте, без них не выпустить обновление):
   ```
   keytool -genkeypair -v -keystore oddball-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
   ```
   Не клади этот файл в проект и в общий доступ.
7. Project → Export → пресет **Google Play AAB (release)** → вкладка Options → Keystore → Release:
   путь к `oddball-upload.keystore`, пользователь `upload`, пароль.
8. Export Project → снять «Export With Debug» → сохранить `oddball-lanes.aab`.
9. Перед каждой новой загрузкой в Play увеличивай `version/code` в пресете.

В пресете уже стоят: пакет `com.oddball.lanes`, min SDK 24, target SDK 35, arm64-v8a + armeabi-v7a,
портрет, полноэкранный режим, иконки (обычная и адаптивная), разрешение на вибрацию.

## Что дальше

* Онлайн: сейчас соперник — бот, а поиск лишь изображает подбор. `screens/search.gd`
  (`make_opponent`) — место, где появится настоящий запрос к серверу матчмейкинга,
  а `save.gd` — профиль, который тогда будет храниться на сервере.
* Покупки: в магазине кнопки за реальные деньги выключены до подключения Google Play Billing.
* Музыка: переключатель в настройках есть, самой музыки пока нет.
