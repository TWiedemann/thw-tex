# thw-notes.cwl
#include:etoolbox
#include:babel
#include:xcolor
#include:setspace
#include:makeidx
#include:fancyhdr
#include:tikz
#include:pgfornament
#include:titlesec
#include:thw-math
#include:booktabs
#include:ragged2e
#include:csquotes
#include:enumitem
#include:idxlayout
#include:geometry
#include:thw-theorems

# Class options; backend settings belong in backlinksetup.
#keyvals:\documentclass/thw-notes#c
backlinks
backlinks=#true,false
backlinks-inside-box=
cleveref
cleveref=#true,false
thmbreak=#true,false
theoremlevel=
additional-environments=
italic-environments=
base-class=#article,report
mode=#paper,boxes
private-comments
private-comments=#true,false
thmtoc=#thmlemdef,thmdef
#endkeyvals

\frontpage
\semester{semester}
\logo{logo}
\basedon{text}
\lectureend{key}{lecture}{date}
\showlectureend{keys}
\lectureendfont

\printallthmtocs

\defemph{text}
\defemph*{text}
\privatecomment{text}
\begin{privatecomments}#\env
\end{privatecomments}

\allthmtocaddchapter{chapter-name}
\allthmtocaddsection{section-name}
