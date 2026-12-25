#!/bin/bash
set -euo pipefail

DEFAULT_UID=1000

echo "Первичная настройка Astra WSL"
echo "Для административных задач будет доступен sudo."

if ! username=$(getent passwd "$DEFAULT_UID" | cut -d: -f1); then
  while true; do
    read -rp "Имя пользователя: " username
    if [[ ! "$username" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
      echo "До 32 символов. Начните с латинской буквы в нижнем регистре или _, далее допустимы также цифры и дефис."
    elif id "$username" >/dev/null 2>&1 || getent group "$username" >/dev/null; then
      echo "Это имя уже занято"
    else
      break
    fi
  done

  useradd --uid "$DEFAULT_UID" --create-home --user-group --shell /bin/bash "$username"
fi

# После прерванной настройки учётная запись уже есть, но пароль ещё не задан.
if [[ $(passwd -S "$username" | cut -d' ' -f2) != P ]]; then
  while true; do
    IFS= read -rsp "Новый пароль для $username: " password1
    echo
    IFS= read -rsp "Повторите пароль: " password2
    echo
    if [[ -z "$password1" || "$password1" != "$password2" ]]; then
      echo "Пароли пусты или не совпадают, попробуйте ещё раз."
    elif printf '%s:%s\n' "$username" "$password1" | chpasswd; then
      break
    fi
  done
fi

usermod -aG sudo --shell /bin/bash "$username"
visudo -c >/dev/null

cat > /etc/wsl.conf <<EOF
[boot]
systemd=false

[user]
default=$username
EOF

echo "Открываю сессию пользователя $username."
exec /bin/su - "$username"
