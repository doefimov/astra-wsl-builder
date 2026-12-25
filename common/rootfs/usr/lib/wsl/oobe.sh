#!/bin/bash
set -euo pipefail

DEFAULT_UID=1000

echo "Astra Linux · Первый запуск / First launch"

if ! username=$(getent passwd "$DEFAULT_UID" | cut -d: -f1); then
  while true; do
    IFS= read -rp "Имя пользователя / Username: " username
    if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
      echo "До 32 символов / Up to 32 characters (a-z, 0-9, _, -)"
      echo "Начните с буквы или _ / Start with a lowercase letter or _"
    elif id "$username" >/dev/null 2>&1 || getent group "$username" >/dev/null; then
      echo "Имя занято / Name already in use"
    else
      break
    fi
  done

  # Astra's adduser invokes pdpl-file, which is absent from the UBI images.
  useradd --uid "$DEFAULT_UID" --create-home --key HOME_MODE=0700 \
    --user-group --shell /bin/bash "$username"
fi

# Resume interrupted setup without resetting a password that was already set.
if [[ $(passwd -S "$username" | cut -d' ' -f2) != P ]]; then
  echo "Введите пароль дважды. Ввод не отображается."
  echo "Enter your password twice. Typing is hidden."
  until passwd "$username"; do
    read -rp "Enter — повторить / Press Enter to retry "
  done
fi

usermod -aG sudo "$username"
visudo -c >/dev/null
echo "Для команд администратора используйте sudo / Use sudo for administrative commands."
