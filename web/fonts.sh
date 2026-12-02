#!/bin/bash
# fonts.sh SOURCE.tex SITE-FOLDER
#
# Gives the web page the paper's text font. The PDF sets it with
#   \setmainfont{TeX Gyre Heros}
# which web-copy.sh has to leave out (it works only with LuaLaTeX). This
# reads the font's name from that line, finds the font's files in TeX Live
# (regular, bold, italic, bold italic), puts them on the site in fonts/,
# converted to WOFF2 when fontTools is there (smaller), and adds CSS that
# makes the page's text use them. Formulas keep MathJax's fonts, as the
# PDF keeps its math font.
#
# A font is found by its name written as TeX Live names the files: "TeX
# Gyre Heros" -> texgyreheros-regular.otf, and so on. A name ending in
# .otf (\setmainfont{texgyreheros-regular.otf}) works too. When the files
# are not found, the CSS still asks for the font by name, which works on a
# computer that has it installed, and says so.
set -e
src="$1"; site="$2"

name=$(perl -ne 'if (/^\s*\\setmainfont\s*(?:\[[^]]*\])?\s*\{([^}]+)\}/) { print $1; exit }' "$src")
[ -n "$name" ] || { echo "No \\setmainfont in $src: the page keeps Ximera's font."; exit 0; }

stem=$(printf '%s' "$name" | tr 'A-Z' 'a-z' | tr -d ' ')
stem=${stem%.otf}; stem=${stem%.ttf}; stem=${stem%-regular}

# Sans or serif, for the fallback fonts while the file loads or if it does not.
case "$stem" in
  *sans*|*heros*|*adventor*|*helvet*|*arial*|*biolinum*|*fira*|*inter*|*roboto*|*opensans*|*sourcesans*)
    fallback='Helvetica, Arial, sans-serif' ;;
  *) fallback='Georgia, "Times New Roman", serif' ;;
esac

mkdir -p "$site/fonts"
css=""
found=0
for style in "regular 400 normal" "bold 700 normal" "italic 400 italic" "bolditalic 700 italic"; do
  set -- $style
  file=$(kpsewhich "$stem-$1.otf" 2>/dev/null || true)
  [ -n "$file" ] || continue
  out="$site/fonts/$stem-$1"
  if python3 -c 'import fontTools.ttLib, brotli' 2>/dev/null \
     && python3 -c 'import sys; from fontTools.ttLib import TTFont; f=TTFont(sys.argv[1]); f.flavor="woff2"; f.save(sys.argv[2])' "$file" "$out.woff2"; then
    url="fonts/$stem-$1.woff2"; format=woff2
  else
    cp "$file" "$out.otf"; url="fonts/$stem-$1.otf"; format=opentype
  fi
  css="$css@font-face { font-family: \"$name\"; src: url(\"$url\") format(\"$format\"); font-weight: $2; font-style: $3; font-display: swap; }
"
  found=$((found + 1))
done

if [ "$found" = 0 ]; then
  echo "::warning::The font \"$name\" (\\setmainfont) was not found in TeX Live as $stem-regular.otf; the page asks for it by name, which works only where it is installed."
  rmdir "$site/fonts" 2>/dev/null || true
fi

{
  printf '\n/* ---- the paper'"'"'s text font, from \\setmainfont (web/fonts.sh) ---- */\n'
  printf '%s' "$css"
  printf ':root { --ximera-font-serif: "%s", %s; }\n' "$name" "$fallback"
} >> "$site/ximera.css"
echo "Text font: $name ($found of 4 files$( [ "$found" -gt 0 ] && echo ", as $format"))."
ls -l "$site/fonts" 2>/dev/null | awk 'NR>1 {print "  " $5 "  " $9}'
