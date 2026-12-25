# Astra Linux for WSL 2

**Русский** · [English](README.en.md)

[Релизы](https://github.com/doefimov/astra-wsl-builder/releases) · [Сборки и тесты](https://github.com/doefimov/astra-wsl-builder/actions/workflows/astra.yml)

Образы Astra Linux 1.7 и 1.8 для WSL 2 на Windows x86-64. В основе — [Astra Linux UBI](https://registry.astralinux.ru/) с Bash и `sudo`. По умолчанию systemd выключен.

## Установка

Для файлов `.wsl` нужен [WSL 2.4.4 или новее](https://learn.microsoft.com/windows/wsl/build-custom-distro). Проверить версию можно командой `wsl --version`, обновить — `wsl --update`.

1. Скачайте образ `.wsl` для нужной версии Astra Linux из [последнего выпуска](https://github.com/doefimov/astra-wsl-builder/releases/latest).
2. В PowerShell выполните `Get-FileHash .\имя-файла.wsl` и сверьте SHA-256 с `SHA256SUMS`. Если суммы не совпадают, не устанавливайте образ.
3. Дважды щёлкните по файлу или установите образ через PowerShell.

```powershell
wsl --install --from-file .\имя-файла.wsl --version 2
```

При первом входе задайте имя пользователя и дважды введите пароль. Для повторного запуска используйте `wsl -d AstraSE17` или `wsl -d AstraSE18`.

Обе версии можно установить одновременно. Установка нового образа не обновляет существующий дистрибутив.

<details>
<summary>Проверка графических приложений (WSLg)</summary>

Запустите тестовое окно из терминала Astra Linux.

```bash
sudo apt-get update
sudo apt-get install -y --no-install-recommends x11-utils
xmessage "Hello from Astra Linux"
```

Если окно не появилось, проверьте наличие WSLg в выводе `wsl --version` в PowerShell. [Руководство Microsoft](https://learn.microsoft.com/windows/wsl/tutorials/gui-apps).

</details>

## Сборка из исходников

Нужны GNU Make и Docker Buildx с поддержкой `linux/amd64` и [COPY --exclude](https://docs.docker.com/reference/dockerfile/#copy---exclude). Для `make latest` также нужны Bash, curl и jq.

```bash
make latest                   # последние стабильные версии 1.7 и 1.8
make all                      # версии из Makefile
make build17                  # только 1.7
make build18                  # только 1.8
make clean                    # удалить dist/
```

Версии из Makefile можно переопределить переменными `ASTRA17` и `ASTRA18`. Готовые образы `.wsl` находятся в `dist/`.

**Зачем переустанавливать пакеты?** В Astra UBI настройки `dpkg` исключают страницы `man` и переводы для экономии места. Снятие этих ограничений влияет только на будущие установки. Чтобы вернуть недостающие файлы, сборщик переустанавливает пакеты, в которых они есть. Если исходная версия недоступна, APT подбирает замену из репозиториев образа.

## Проверки и выпуски

[GitHub Actions](.github/workflows/astra.yml) ежедневно проверяет версии UBI и пересобирает оба образа, если вышло обновление. Перед загрузкой [валидатор Microsoft](https://github.com/microsoft/WSL/blob/master/distributions/validate-modern.py) проверяет оба архива. [Тест на Windows](.github/test-wsl.ps1) проверяет установку в WSL 2, первый вход и перезапуск, права на домашний каталог, доступ к диску C, DNS, `sudo` и запуск окна X11 через WSLg.

В выпуск входят проверенные образы, `SHA256SUMS` и `BUILDINFO.txt` с коммитом, дайджестами UBI и версиями пакетов.

<details>
<summary>Проверка происхождения образа через GitHub CLI</summary>

```powershell
gh attestation verify .\имя-файла.wsl --repo doefimov/astra-wsl-builder
```

</details>

<details>
<summary>Настройка автоматических выпусков</summary>

- `DISTRIBUTE_IMAGES=true` в переменных репозитория разрешает загрузку образов для тестов в Windows и публикацию из `master`.
- Ветки `ci/**` запускают тесты без публикации. Образы хранятся в **Artifacts** три дня.
- По расписанию учитываются только теги `1.7.N` и `1.8.N`. При откате версии проверка завершается ошибкой. Локальный тест — `bash .github/test-versions.sh`.
- Для выпуска исправлений без обновления UBI запустите сборку из `master` с параметром `publish`. Без него ручной запуск только проверяет сборки.
- Тег `wsl-ГГГГ.ММ.ДД.N` содержит дату UTC и номер выпуска за день.

</details>
