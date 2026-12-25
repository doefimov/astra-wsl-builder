# Astra Linux for WSL 2

**Русский** · [English](README.en.md)

[Релизы](https://github.com/doefimov/astra-wsl-builder/releases) · [Сборки и тесты](https://github.com/doefimov/astra-wsl-builder/actions/workflows/astra.yml)

Запустите Astra Linux 1.7 или 1.8 в WSL 2 на Windows x86-64. Сборщик использует [образы Astra Linux UBI](https://registry.astralinux.ru/) и добавляет Bash, настройку пользователя при первом входе и доступ к `sudo`.

## Установка

Для установки из файла `.wsl` нужен [WSL версии 2.4.4 или новее](https://learn.microsoft.com/windows/wsl/build-custom-distro). Проверьте версию в PowerShell командой `wsl --version`.

1. Откройте [последний выпуск](https://github.com/doefimov/astra-wsl-builder/releases/latest) и скачайте **один** файл `.wsl`. Для старого выпуска `v1.0.0` сначала распакуйте ZIP.
2. Если в выпуске есть `SHA256SUMS`, выполните в PowerShell `Get-FileHash .\имя-файла.wsl` и сравните SHA-256 со строкой своего файла. При несовпадении остановитесь.
3. Дважды щёлкните по файлу `.wsl`. Для установки через PowerShell откройте папку загрузки и подставьте имя скачанного файла в команду ниже.

```powershell
wsl --install --from-file .\AstraSE18-1.8.7-amd64.wsl --version 2
```

При первом входе задайте имя пользователя и дважды введите пароль. Подсказки выводятся на русском и английском. При вводе пароля символы не отображаются. Если WSL не распознаёт `--from-file`, выполните `wsl --update`.

| Версия | Пример имени файла | Повторный запуск |
| --- | --- | --- |
| Astra Linux 1.7 | `AstraSE17-1.7.11-amd64.wsl` | `wsl -d AstraSE17` |
| Astra Linux 1.8 | `AstraSE18-1.8.7-amd64.wsl` | `wsl -d AstraSE18` |

Обе версии можно установить одновременно. Установка нового образа не обновляет существующий дистрибутив.

### WSL 1

Для работы в терминале можно установить тот же файл с `--version 1`, если в Windows включён [компонент WSL 1](https://learn.microsoft.com/windows/wsl/basic-commands#install). Рекомендуем WSL 2 для графических приложений и полной совместимости системных вызовов Linux. В [WSL 1](https://learn.microsoft.com/windows/wsl/compare-versions) нет WSLg и поддержки systemd. В образах systemd по умолчанию выключен и для WSL 2.

## Графические приложения (WSLg)

Для проверки откройте терминал Astra Linux в WSL 2 и запустите простое окно X11.

```bash
sudo apt-get update
sudo apt-get install -y --no-install-recommends x11-utils
xmessage "Hello from Astra Linux"
```

Если окно не появляется, проверьте `wsl --version` в PowerShell и наличие WSLg. [Руководство Microsoft](https://learn.microsoft.com/windows/wsl/tutorials/gui-apps).

## Сборка из исходников

Нужны GNU Make и Docker с Buildx, поддержкой Linux/amd64 и [COPY --exclude](https://docs.docker.com/reference/dockerfile/#copy---exclude). Для автоматического выбора версий также нужны Bash, curl и jq. Из корня репозитория выполните нужную команду.

```bash
make latest                    # последние стабильные версии 1.7 и 1.8
make all                       # фиксированные версии из Makefile
make build17 ASTRA17=1.7.11    # только 1.7
make build18 ASTRA18=1.8.7     # только 1.8
make clean                     # удалить каталог dist/
```

Локальная сборка создаёт несжатые файлы в `dist/`, например `dist/AstraSE18-1.8.7.wsl`. Для выпуска сборщик сжимает их с помощью gzip и добавляет `-amd64` к имени. WSL открывает оба варианта напрямую.

## Проверки и выпуски

[GitHub Actions](.github/workflows/astra.yml) в основной ветке ежедневно в 05:37 UTC сравнивает теги `1.7.N` и `1.8.N` с последним выпуском. Теги `latest`, варианты `uu` и `mg` пропускаются. Если обновилась одна серия, собираются обе. При откате версии проверка завершается ошибкой.

[Тест на Windows](.github/test-wsl.ps1) проверяет установку обоих файлов в WSL 1 и WSL 2, создание пользователя, повторный вход, доступ к диску C, DNS и `sudo`. В WSL 2 тест также открывает окно X11 через WSLg и получает его снимок. Тестовые программы не входят в образы. В выпуск попадают те же файлы, их контрольные суммы и `BUILDINFO.txt` с коммитом, дайджестами UBI и версиями пакетов.

- Тег `wsl-ГГГГ.ММ.ДД.N` содержит дату UTC и номер сборки за день.
- Ветки `ci/**` запускают проверку без создания релиза. В разделе **Artifacts** на странице запуска можно скачать каждый `.wsl` отдельно в течение трёх дней. Переменная репозитория `DISTRIBUTE_IMAGES=true` включает передачу файлов в Windows и открывает возможность выпуска из `master`.
- Ручной запуск с `publish` из `master` позволяет выпустить исправление для тех же версий Astra. Без этого параметра ручной запуск только проверяет сборки.
- Тест выбора версий можно запустить локально командой `bash .github/test-versions.sh`. Нужны Bash и jq.

Проверить происхождение файла из автоматического выпуска можно через [GitHub CLI](https://cli.github.com/manual/gh_attestation_verify).

```powershell
gh attestation verify .\AstraSE18-1.8.7-amd64.wsl --repo doefimov/astra-wsl-builder
```

[Защита опубликованных файлов от изменений](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases) включается отдельно в настройках репозитория.
