#!/bin/bash
# uninstall.sh: treu l'actualització automàtica i l'arrencada d'aquest ordinador.
# No esborra la carpeta del projecte ni els programes instal·lats.

DIR="$(cd "$(dirname "$0")" && pwd)"
START="$HOME/.desktop-session/startup"

# cron: es treuen totes les línies d'aquest projecte (hora i @reboot)
crontab -l 2>/dev/null | grep -vF "$DIR/update.sh" | crontab -

# arrencada automàtica
[ -f "$START" ] && sed -i "\|$DIR/start.sh|d" "$START"

# perfil propi de Firefox del quiosc
rm -rf "$HOME/.agenda-firefox"

echo "== Tasques de cron que queden =="
crontab -l 2>/dev/null || echo "(cap)"
echo "== Línies amb start.sh a $START =="
grep -c "start.sh" "$START" 2>/dev/null || echo 0
echo "Si el quiosc està obert, tanca'l amb Alt+F4."
echo "Programes (opcional): sudo apt remove xdotool fonts-roboto"
