#!/bin/bash
# install.sh: instal·la els programes i configura cron i l'arrencada automàtica (antiX)
# Ús: bash install.sh      (es pot repetir sense problema)

DIR="$(cd "$(dirname "$0")" && pwd)"
START="$HOME/.desktop-session/startup"

echo "== Programes =="
sudo apt update && sudo apt install -y curl libxml2-utils cron xdotool fonts-roboto \
	|| { echo "!! error instal·lant els programes" >&2; exit 1; }
command -v firefox >/dev/null || echo "!! no hi ha Firefox: cal instal·lar-lo (start.sh l'utilitza)" >&2
[ -f "$DIR/font.svg" ] || echo "?? falta font.svg (codi QR) a $DIR" >&2

echo "== Cron (cada hora, al minut 1) =="
pgrep -x cron >/dev/null || echo "?? cron no està actiu: sudo service cron start" >&2
( crontab -l 2>/dev/null | grep -vF "$DIR/update.sh"; echo "1 * * * * /bin/bash $DIR/update.sh" ) | crontab -
crontab -l

echo "== Arrencada automàtica =="
if [ -f "$START" ]; then
	if ! grep -qF "$DIR/start.sh" "$START"; then
		[ -n "$(tail -c1 "$START")" ] && echo >> "$START"
		echo "(sleep 60 && /bin/bash $DIR/start.sh) &" >> "$START"
	fi
	tail -2 "$START"
else
	echo "!! no existeix $START: afegeix-hi a mà: (sleep 60 && /bin/bash $DIR/start.sh) &" >&2
fi

echo "== Primera actualització =="
bash "$DIR/update.sh"
tail -5 "$DIR/cron.log"

echo "Fet. Tanca la sessió i torna-hi (o reinicia) per provar l'arrencada."
