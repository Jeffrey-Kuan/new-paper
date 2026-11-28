#!/bin/bash
# compile.sh FILE
#
# Compiles one document with latexmk, for the workflows in this folder.
# TeX Live here has only the packages listed in .github/tl_packages. When
# LaTeX stops because a file is missing ("File `tikz-cd.sty' not found"),
# this finds the TeX Live package that contains it, installs it, and
# compiles again; up to five packages per compile. Each one is reported as
# a warning on the run, and written to out/github-pdf-notes.txt, which the
# GitHub-PDF engine in TeXShop shows in its console.
#
# Exit status: that of the last latexmk.

FILE="$1"
base="${FILE%.tex}"
log="$base.log"
notes="out/github-pdf-notes.txt"
mkdir -p out
# Style files kept in the folder "styles" are found from anywhere.
export TEXINPUTS="$PWD/styles//:"

added=""
for attempt in 1 2 3 4 5 6; do
  status=0
  # -g: compile again even if latexmk thinks nothing changed.
  latexmk -g -r latexmkrc -cd -interaction=nonstopmode -file-line-error "$FILE" || status=$?
  [ "$status" = 0 ] && break
  [ "$attempt" = 6 ] && break
  # The first missing file, if that is what stopped LaTeX.
  missing=$(grep -o -m1 "File \`[^']*' not found" "$log" 2>/dev/null | sed "s/^File \`//; s/' not found\$//")
  [ -n "$missing" ] || break
  # Which package has it: tlmgr lists each package ("name:") followed by its
  # matching files, one per line, indented.
  pkg=$(tlmgr search --global --file "/$missing" 2>/dev/null | awk -v want="/$missing" '
    /^[^ \t].*:$/ { p = substr($0, 1, length($0) - 1); next }
    /^[ \t]/ { f = $1; if (substr(f, length(f) - length(want) + 1) == want) { print p; exit } }')
  if [ -z "$pkg" ]; then
    echo "::error::No TeX Live package contains $missing."
    break
  fi
  case " $added " in *" $pkg "*) echo "::error::$pkg was installed but $missing is still missing."; break ;; esac
  echo "::warning::$FILE needs $missing, from the TeX Live package \"$pkg\", which is not in .github/tl_packages. Installing it for this compile."
  tlmgr install "$pkg" || { echo "::error::Could not install $pkg."; break; }
  added="$added $pkg"
done

if [ -n "$added" ]; then
  list=$(echo $added | sed 's/ /, /g')
  msg="Installed for this compile only: $list. To make it permanent (and these compiles faster), add each name on a line of its own to .github/tl_packages."
  echo "::warning::$msg"
  echo "$msg" >> "$notes"
fi
exit "$status"
