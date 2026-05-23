# lid-awake

`lid-awake` - маленькая macOS-утилита для терминала, которая решает конкретную
задачу: ты запускаешь агента или долгую команду, закрываешь крышку MacBook,
убираешь ноутбук в рюкзак, а процессы и интернет продолжают работать.

Главный режим проекта - `closed-lid`: MacBook на батарее, крышка закрыта,
терминал/агенты/SSH/Docker продолжают жить.

## Быстрый старт

Установить:

```sh
./install.sh
```

Запустить режим закрытой крышки на 45 минут:

```sh
lid-awake closed-lid 45m
```

После сообщения `You can close the lid now` можно закрывать крышку.

Проверить статус:

```sh
lid-awake status
```

Остановить раньше таймера:

```sh
lid-awake stop
```

## Основной сценарий

Ты едешь в метро, работаешь над проектом, запускаешь агента в терминале, потом
надо выйти или пересесть. Обычный MacBook при закрытии крышки уходит в сон:
интернет отваливается, агент перестает работать.

С `lid-awake` сценарий такой:

```sh
lid-awake closed-lid 45m
```

Что происходит:

1. Утилита просит `sudo`.
2. Временно включает системный режим `pmset -a disablesleep 1`.
3. Запускает `caffeinate`, чтобы держать power assertions.
4. Пытается залочить экран.
5. Дает закрыть крышку.
6. Через 45 минут откатывает системные настройки назад.

## Команды

Режим закрытой крышки:

```sh
lid-awake closed-lid 15m
lid-awake closed-lid 45m
lid-awake closed-lid 1h30m
lid-awake closed-lid until 18:30
```

Не лочить экран автоматически:

```sh
lid-awake closed-lid 45m --no-lock
```

Попробовать погасить дисплей после запуска:

```sh
lid-awake closed-lid 45m --display-off
```

Обычный режим без гарантии закрытой крышки:

```sh
lid-awake 45m --lock --background
lid-awake 1h30m --lock --display-off --background
lid-awake until 18:30 --lock --background
```

## Как это работает внутри

Обычный `caffeinate` сам по себе не решает закрытую крышку на батарее. Он
предотвращает idle sleep, но macOS все равно может форсировать сон при закрытии
крышки.

Поэтому `closed-lid` делает больше:

1. Создает временный root LaunchDaemon:

   ```text
   /Library/LaunchDaemons/dev.fsociety.lid-awake.closed-lid.plist
   ```

2. Сохраняет текущее значение `disablesleep`.
3. Выполняет:

   ```sh
   pmset -a disablesleep 1
   ```

4. Запускает:

   ```sh
   caffeinate -i -m -s -t <seconds>
   ```

5. Ждет таймер.
6. Возвращает старое значение `disablesleep`.
7. Удаляет временный LaunchDaemon и state-файл.

Root LaunchDaemon нужен, чтобы откат не зависел от окна терминала. Даже если
терминал закроется, root-процесс должен вернуть настройки обратно после таймера.

## Формат времени

Поддерживаются секунды, минуты, часы и дни:

```sh
lid-awake closed-lid 30s
lid-awake closed-lid 15m
lid-awake closed-lid 2h
lid-awake closed-lid 1h30m
lid-awake closed-lid 1d
```

Можно указать время на часах:

```sh
lid-awake closed-lid until 18:30
```

Если это время сегодня уже прошло, оно считается завтрашним.

## Статус

```sh
lid-awake status
```

Пример активного режима:

```text
lid-awake is active: mode closed-lid, pid 16362, remaining 44m 26s.
```

`status` также показывает важные строки из `pmset` и активные power assertions:
`PreventSystemSleep`, `PreventUserIdleSystemSleep`, `caffeinate`.

## Как выключить

Обычный способ:

```sh
lid-awake stop
```

Проверить, что режим выключился:

```sh
pmset -g | grep disablesleep
```

Нормально, если `disablesleep` равен `0` или вообще не отображается. Плохо,
если он остался `1`.

## Аварийный откат

Если что-то пошло не так:

```sh
sudo launchctl bootout system/dev.fsociety.lid-awake.closed-lid
sudo pmset -a disablesleep 0
sudo rm -f /Library/LaunchDaemons/dev.fsociety.lid-awake.closed-lid.plist
sudo rm -f "/Library/Application Support/lid-awake/closed-lid.state"
```

Потом проверить:

```sh
pmset -g | grep disablesleep
```

## Логи и state

Логи closed-lid режима:

```text
/Library/Logs/lid-awake/closed-lid.out.log
/Library/Logs/lid-awake/closed-lid.err.log
```

Root state для отката:

```text
/Library/Application Support/lid-awake/closed-lid.state
```

State обычного режима:

```text
~/Library/Application Support/lid-awake/session
```

## Удаление

Сначала остановить активную сессию:

```sh
lid-awake stop
```

Удалить команду:

```sh
rm -f ~/.local/bin/lid-awake
```

Опционально удалить логи и state:

```sh
rm -rf ~/Library/Application\ Support/lid-awake
rm -rf ~/Library/Logs/lid-awake
sudo rm -rf "/Library/Application Support/lid-awake"
sudo rm -rf /Library/Logs/lid-awake
sudo rm -f /Library/LaunchDaemons/dev.fsociety.lid-awake.closed-lid.plist
```

## Требования

- macOS
- Bash
- `/usr/bin/caffeinate`
- `/usr/bin/pmset`
- `sudo` для режима `closed-lid`

Сторонних зависимостей нет.

## Важные ограничения

`closed-lid` специально держит закрытый MacBook включенным. Это полезно для
коротких переходов, но у режима есть цена:

- батарея садится быстрее;
- ноутбук может греться в рюкзаке;
- длинные сессии лучше не запускать;
- поведение может зависеть от версии macOS и конкретной модели Mac.

Используй короткие таймеры и останавливай режим, когда он больше не нужен.
