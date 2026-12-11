#!/bin/bash
# web-copy.sh SOURCE.tex DEST.tex
#
# Makes the copy of a paper that Ximera's web build (tex4npm) compiles.
# The paper itself is written for LuaLaTeX, as a tagged PDF; the web build
# compiles with pdfLaTeX and tex4ht. This leaves out what only LuaLaTeX or
# the PDF needs, and loads the web versions of the paper's commands:
#   \DocumentMetadata{...}           (tagging: PDF only)
#   \RequirePackage{TailorSwiftBot...}  (any version, e.g. _Nov_2026 or
#                                       _Dec_2026) -> xmintent.sty (same commands
#                                       for web pages) and ximera-components
#   \pdfvariable ...                  (LuaTeX only)
#   \usepackage{fontspec}, \usepackage{unicode-math}, \setmainfont{...},
#   \setmathfont{...}                 (LuaTeX/XeTeX only; fonts are the
#                                       web page's own)
# \arXmaketitle becomes Ximera's \maketitle, which web pages understand,
# and a line break in \author becomes a comma.
#
# The page's text gets the paper's font from CSS (web/fonts.sh). The words
# in TikZ pictures are drawn by TeX, so for a TeX Gyre font set with
# \setmainfont the copy loads the same font for pdfLaTeX (TeX Gyre Heros ->
# tgheros) and makes it the text font, as LuaLaTeX does in the PDF. Labels
# in math mode keep the math font, as in the PDF.
set -e
src="$1"; dest="$2"
font=$(perl -ne 'if (/^\s*\\setmainfont\s*(?:\[[^]]*\])?\s*\{([^}]+)\}/) { print lc $1; exit }' "$src" | tr -d ' ')
font=${font%.otf}; font=${font%-regular}
fontpkg=""
case "$font" in
  texgyreheros|texgyreadventor)
    fontpkg="\\usepackage[T1]{fontenc}\\usepackage{tg${font#texgyre}}\\renewcommand{\\familydefault}{\\sfdefault}%" ;;
  texgyretermes|texgyrepagella|texgyrebonum|texgyreschola)
    fontpkg="\\usepackage[T1]{fontenc}\\usepackage{tg${font#texgyre}}%" ;;
esac
export FONTPKG="$fontpkg"
perl -ne '
  next if /^\s*\\DocumentMetadata\b/;
  next if /^\s*\\RequirePackage\{TailorSwiftBot[^}]*\}/;
  next if /^\s*\\pdfvariable\b/;
  next if /^\s*\\usepackage(\[[^]]*\])?\{(fontspec|unicode-math)\}\s*(%.*)?$/;
  next if /^\s*\\set(main|sans|mono|math)font\b/;
  # A line break in \author (an affiliation line) would break the web
  # page'"'"'s author field: write a comma instead.
  s/\s*\\\\\s*/, /g if /^\s*\\author\{/;
  # MathJax does not break a line that is too wide inside a multline, but
  # it does inside an equation (web/intent.cfg turns line breaking on).
  # An equation keeps the one number of a multline, and its \\ still
  # starts a new line.
  s/\\(begin|end)\{multline(\*?)\}/\\$1\{equation$2\}/g;
  print;
  print "\\xmpapertitle%\n" if /^\s*\\begin\{document\}/;
  if (/^\s*\\documentclass(\[[^]]*\])?\{ximera\}/) {
    print "\\usepackage{xmintent}\\usepackage{ximera-components}%\n";
    print "$ENV{FONTPKG}\n" if $ENV{FONTPKG};
    # Ximera hides the title of a page (it is shown in course lists); a
    # paper shows its title and author(s) at the top: \xmpapertitle, put
    # right after \begin{document} (below), before an abstract that comes
    # first in the source, as \arXmaketitle does in the PDF.
    print "\\makeatletter\\newcommand{\\xmpapertitle}{\\ifdefined\\HCode\\ifvmode\\IgnorePar\\fi\\EndP\\HCode{<h1 class=\"paper-title\">}\\\@title\\HCode{</h1>}\\ifx\\\@author\\\@empty\\else\\HCode{<p class=\"paper-author\">}\\\@author\\HCode{</p>}\\fi\\ShowPar\\fi}\\makeatother%\n";
    print "\\providecommand{\\arXmaketitle}{\\maketitle}%\n";
  }
' "$src" > "$dest"
