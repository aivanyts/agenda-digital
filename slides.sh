#!/bin/bash
# slides.sh: genera slides.js a partir de posts.tsv (filtra per data i escriu via fitxer temporal)

DIR="$(cd "$(dirname "$0")" && pwd)"
IN="$DIR/posts.tsv"
OUT="$DIR/slides.js"
TMPF="$DIR/.slides.js.tmp"
TODAY=$(date +%F)

[ -s "$IN" ] || { echo "!! no hi ha $IN, slides.js no es toca" >&2; exit 1; }

{
	echo "const SLIDES=["
	while IFS=$'\t' read -r img title d || [ -n "$img" ]; do
		# esdeveniments passats: fora
		if [[ $d != "-" && $d < $TODAY ]]; then continue; fi
		[ -s "$DIR/$img" ] || { echo "!! falta la imatge: $img" >&2; continue; }
		title=${title%%🗓*}
		title="${title#"${title%%[![:space:]]*}"}"; title="${title%"${title##*[![:space:]]}"}"
		title=${title//\\/\\\\}; title=${title//\"/\\\"}
		printf '{img:"%s",title:"%s"},\n' "$img" "$title"
	done < "$IN"
	echo "];"
} > "$TMPF" || { echo "!! no s'ha pogut escriure $TMPF" >&2; rm -f "$TMPF"; exit 1; }

n=$(grep -c '^{img:' "$TMPF")
mv "$TMPF" "$OUT" && echo "desat: $OUT ($n diapositives)"
