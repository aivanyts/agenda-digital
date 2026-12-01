#!/bin/bash
# fetch.sh: títol + cartell (2a foto) dels esdeveniments futurs, pàgines 1-2.
# La data de l'esdeveniment surt del títol (DD/MM/AA). Sense data al títol: es mostra igualment.

BASE="https://blogs.sindominio.net/lacinetika"
DIR="$(cd "$(dirname "$0")" && pwd)"
IMG="$DIR/img"
TMP="$DIR/.tmp"
OUT="$DIR/posts.tsv"
PAGES=(1 2)
TODAY=$(date +%F)
DEMA=$(date -d "$TODAY +1 day" +%F)

# Ordena per data (ascendent); sense data ("-") al final; empat: ordre del web
ordena() {
	awk -F'\t' -v OFS='\t' '{ k = ($3 == "-") ? "9999-99-99" : $3; print k, $0 }' | LC_ALL=C sort -s -t $'\t' -k1,1 | cut -f2-
}

# Prefix "Això és avui/demà:" segons la data real de l'esdeveniment
corregeix_titol() {
	local t="$1" d="$2"
	if [[ $d == "-" ]]; then printf '%s' "$t"; return; fi
	t="${t#"Això és avui: "}"; t="${t#"Això és demà: "}"
	# si el títol ja conté "Això" (p. ex. cancel·lacions), no s'hi afegeix prefix
	if [[ $t == *Això* ]]; then printf '%s' "$t"; return; fi
	if   [[ $d == "$TODAY" ]]; then printf 'Això és avui: %s' "$t"
	elif [[ $d == "$DEMA"  ]]; then printf 'Això és demà: %s' "$t"
	else printf '%s' "$t"
	fi
}


# Selectors XPath (si alguna cosa no es troba, es corregeix aquí)
XP_LINKS='//h3/a'
XP_IMG='//article//img'

for c in curl xmllint; do
	command -v "$c" >/dev/null || { echo "!! no està instal·lat: $c" >&2; exit 1; }
done

mkdir -p "$IMG" "$TMP"
: > "$TMP/rows.tsv"

fetch() { curl -fsSL --max-time 30 -A "agenda-digital/1.0" -o "$2" "$1"; }
xp()    { xmllint --html --xpath "$1" "$2" 2>/dev/null; }
trim()  { local s="$1"; s="${s#"${s%%[![:space:]]*}"}"; s="${s%"${s##*[![:space:]]}"}"; printf '%s' "$s"; }

for p in "${PAGES[@]}"; do
	if [ "$p" = 1 ]; then url="$BASE/"; else url="$BASE/page/$p/"; fi
	list="$TMP/list$p.html"
	fetch "$url" "$list" || { echo "!! la pàgina $p no s'ha pogut baixar" >&2; continue; }
	n=$(xp "count($XP_LINKS)" "$list"); n=${n:-0}
	echo "pàg. $p: enllaços trobats: $n"

	for ((i=1; i<=n; i++)); do
		href=$(xp "string(($XP_LINKS)[$i]/@href)" "$list")
		title=$(trim "$(xp "string(($XP_LINKS)[$i])" "$list")")
		[[ $href == "$BASE"/20* ]] || continue


		# data de l'esdeveniment al títol; si no n'hi ha, es mostra igualment ("-")
		if [[ $title =~ ([0-9]{1,2})/([0-9]{1,2})/(20)?([0-9]{2})([^0-9]|$) ]]; then
			ev=$(printf '20%02d-%02d-%02d' "$((10#${BASH_REMATCH[4]}))" "$((10#${BASH_REMATCH[2]}))" "$((10#${BASH_REMATCH[1]}))")
			if [[ $ev < $TODAY ]]; then echo "-- passat ($ev): $title"; continue; fi
		else
			ev="-"
		fi

		post="$TMP/post.html"
		fetch "$href" "$post" || { echo "!! xarxa: $href" >&2; continue; }

		src=$(xp "string(($XP_IMG)[2]/@src)" "$post")
		if [ -z "$src" ]; then echo "!! no hi ha 2a foto: $title" >&2; continue; fi

		orig="$src"   # traiem el sufix -AMPLExALT -> original
		if [[ $src =~ ^(.*)-[0-9]+x[0-9]+(\.[A-Za-z0-9]+)$ ]]; then
			orig="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"
		fi
		name="${orig##*/}"

		if [ ! -s "$IMG/$name" ]; then
			if fetch "$orig" "$IMG/$name.part"; then
				mv "$IMG/$name.part" "$IMG/$name"
			elif fetch "$src" "$IMG/$name.part"; then
				mv "$IMG/$name.part" "$IMG/$name"
				echo "?? original no disponible, s'ha usat $src" >&2
			else
				rm -f "$IMG/$name.part"; echo "!! la foto no s'ha pogut baixar: $title" >&2; continue
			fi
		fi

		printf '%s\t%s\t%s\n' "img/$name" "$(corregeix_titol "$title" "$ev")" "$ev" >> "$TMP/rows.tsv"
		echo "ok  $ev  $name  $title"
		sleep 1
	done
done

if [ -s "$TMP/rows.tsv" ]; then ordena < "$TMP/rows.tsv" > "$TMP/ordenat.tsv" && mv "$TMP/ordenat.tsv" "$OUT"; echo "desat: $OUT"; else echo "!! buit, el fitxer antic no s'ha tocat" >&2; fi
