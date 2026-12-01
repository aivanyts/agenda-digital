#!/bin/bash
# start.sh: espera el rellotge, actualitza les dades i obre index.html al Firefox en mode quiosc

DIR="$(cd "$(dirname "$0")" && pwd)"
PERFIL="$HOME/.agenda-firefox"

# la bateria de la CMOS és gastada: s'espera (màx. 3 min) que el rellotge es posi en hora per xarxa
n=0
while [ "$(date +%Y)" -lt 2026 ] && [ "$n" -lt 36 ]; do sleep 5; n=$((n+1)); done

# actualització abans d'obrir la pàgina (màxim 2 minuts), només amb el rellotge en hora
if [ "$(date +%Y)" -ge 2026 ]; then timeout 120 bash "$DIR/update.sh"; fi

# perfil propi de Firefox, independent del navegador normal
mkdir -p "$PERFIL"
cat > "$PERFIL/user.js" << 'UJS'
user_pref("browser.aboutwelcome.enabled", false);
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("browser.sessionstore.resume_from_crash", false);
user_pref("browser.sessionstore.max_resumed_crashes", 0);
user_pref("toolkit.startup.max_resumed_crashes", -1);
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("datareporting.policy.dataSubmissionEnabled", false);
UJS

# esborra la sessió desada: així Firefox mai ofereix restaurar pestanyes
rm -rf "$PERFIL/sessionstore.jsonlz4" "$PERFIL/sessionstore-backups"

firefox --kiosk --new-instance --profile "$PERFIL" "file://$DIR/index.html" &
FF=$!

# cursor a la cantonada (0,0): un cop la pàgina el rep, el CSS l'amaga
if command -v xdotool >/dev/null; then
	for i in 1 2 3 4 5 6; do
		sleep 5
		xdotool mousemove 0 0 2>/dev/null
	done
fi

wait "$FF"
