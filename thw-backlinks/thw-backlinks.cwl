# thw-backlinks.cwl

# Configuration; custom source/target types are allowed, so keys are completion-only.
\backlinksetup{options%keyvals}
\backlinksetup{backlinks-from/%<type%>={%<source types%>}}#M
#keyvals:\backlinksetup,\usepackage/thw-backlinks#c
cleveref
cleveref=#true,false
backlinks-for=
backlinks-from=
warn-unlabelled-sources=#true,false
backlinks-from/definition=
backlinks-from/notation=
backlinks-from/theorem=
backlinks-from/lemma=
backlinks-from/corollary=
backlinks-from/lemcorollary=
backlinks-from/proposition=
backlinks-from/algorithm=
backlinks-from/remark=
backlinks-from/example=
backlinks-from/examples=
backlinks-from/convention=
backlinks-from/secconvention=
backlinks-from/counterexample=
backlinks-from/counterexamples=
backlinks-from/exercise=
backlinks-from/observation=
backlinks-from/fact=
backlinks-from/reminder=
backlinks-from/construction=
backlinks-from/note=
backlinks-from/warning=
backlinks-from/goal=
backlinks-from/miscthm=
#endkeyvals

# Contexts use existing labels; these commands do not define LaTeX labels.
\backlinkregister{type}{label%ref}
\backlinksetcontext{type}{label%ref}
\backlinkclearcontext
\backlinksuspend
\backlinkremember{type}{label%ref}
\backlinkproofcontext

# Explicit relations and output
\backlinkrecord{target%ref}{source type}{source%ref}
\ifbacklinkexists{target%ref}{code if present}{code if absent}
\ifbacklinkexists[type]{target%ref}{code if present}{code if absent}
\backlinkprint{target%ref}
\backlinkprint[type]{target%ref}
\backlinkseparator

# Auxiliary-file commands: recognised, but not offered for insertion.
\backlinkAuxLabel{label%ref}{type}#S
\backlinkAuxRecord{target%ref}{source type}{source%ref}#S

