#!/bin/bash
# update.sh: actualitza dades i slides.js (pensat per a cron, cada hora)

DIR="$(cd "$(dirname "$0")" && pwd)"
LOG="$DIR/cron.log"
export PATH=/usr/local/bin:/usr/bin:/bin

# només una execució alhora
exec 9>"$DIR/.lock"
flock -n 9 || { echo "$(date '+%F %T') ja hi ha una execució en curs" >> "$LOG"; exit 0; }

{
	echo "=== $(date '+%F %T') ==="
	bash "$DIR/fetch.sh"
	bash "$DIR/slides.sh"
	# neteja dels cartells que ja no es fan servir
	if grep -q '^{img:' "$DIR/slides.js" 2>/dev/null; then
		for f in "$DIR"/img/*; do
			[ -e "$f" ] || continue
			grep -qF "img/${f##*/}\"" "$DIR/slides.js" || rm -f "$f"
		done
	fi
} >> "$LOG" 2>&1

# el log no creix indefinidament
tail -n 500 "$LOG" > "$LOG.tmp" && mv "$LOG.tmp" "$LOG"
