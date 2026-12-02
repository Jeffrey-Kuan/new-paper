#!/bin/bash
# web-copy.sh SOURCE.tex DEST.tex
#
# Makes the copy of a paper that Ximera's web build (tex4npm) compiles.
# The paper itself is written for LuaLaTeX, as a tagged PDF; the web build
# compiles with pdfLaTeX and tex4ht. This leaves out what only LuaLaTeX or
# the PDF needs, and loads the web versions of the paper's commands:
#   \DocumentMetadata{...}           (tagging: PDF only)
#   \RequirePackage{TailorSwiftBot_Nov_2026}  -> xmintent.sty (same commands
#                                       for web pages) and ximera-components
#   \pdfvariable ...                  (LuaTeX only)
#   \usepackage{fontspec}, \usepackage{unicode-math}, \setmainfont{...},
#   \setmathfont{...}                 (LuaTeX/XeTeX only; fonts are the
#                                       web page's own)
# \arXmaketitle becomes Ximera's \maketitle, which web pages understand,
# and a line break in \author becomes a comma.
set -e
src="$1"; dest="$2"
perl -ne '
  next if /^\s*\\DocumentMetadata\b/;
  next if /^\s*\\RequirePackage\{TailorSwiftBot_Nov_2026\}/;
  next if /^\s*\\pdfvariable\b/;
  next if /^\s*\\usepackage(\[[^]]*\])?\{(fontspec|unicode-math)\}\s*(%.*)?$/;
  next if /^\s*\\set(main|sans|mono|math)font\b/;
  # A line break in \author (an affiliation line) would break the web
  # page'"'"'s author field: write a comma instead.
  s/\s*\\\\\s*/, /g if /^\s*\\author\{/;
  print;
  if (/^\s*\\documentclass(\[[^]]*\])?\{ximera\}/) {
    print "\\usepackage{xmintent}\\usepackage{ximera-components}%\n";
    # Ximera hides the title of a page (it is shown in course lists); a
    # paper shows its title and author(s) at the top.
    print "\\makeatletter\\providecommand{\\arXmaketitle}{\\ifdefined\\HCode\\ifvmode\\IgnorePar\\fi\\EndP\\HCode{<h1 class=\"paper-title\">}\\\@title\\HCode{</h1>}\\ifx\\\@author\\\@empty\\else\\HCode{<p class=\"paper-author\">}\\\@author\\HCode{</p>}\\fi\\fi\\maketitle}\\makeatother%\n";
  }
' "$src" > "$dest"
