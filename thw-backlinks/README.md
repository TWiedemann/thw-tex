The following is a documentation of the package options and commands defined by the thw-backlinks package.

This package provides an interface for printing backlinks below "target" environments such as theorems.
These backlinks show in which "source" environments the target environment is referenced:
> **Theorem 1.1.** We have that... <br>
> Referenced in: 1.2, 1.6, 1.7, 2.1

With the cleveref package, the same list of backlinks may be printed as follows:
> Referenced in: Theorem 1.6; Lemmas 1.2, 2.1; Example 1.7.



However, this package only provides the interface for storing and using the required
information about backlinks in the aux file.
It does not define any theorem environments, and loading it will not automatically cause backlinks to appear.
This package is intended for authors of classes/packages;
the end user may want to use the thw-theorems package, which integrates thw-backlinks.

# Requirements

LaTeX 2023-11-01 or newer is required.

# Loading the package and package options

In the following, "types" are identifiers that are chosen by the user.
In practice, they will usually coincide with the names of environments which may
appear as source or target environments, but in principle they can be any strings (not containing commas or slashes).

| Option | Permissible values | Default | Description |
| ------ | ------ | ------- | ----------- |
| `cleveref` | bool | `false` | Use cleveref references (grouped by source type) instead of individual ref references. Requires cleveref to be loaded separately. |
| `backlinks-for` | list of type names | empty | The target types for which backlinks may be printed. |
| `backlinks-from` | ordered list of type names | empty | Default source types; their order controls grouping only if cleveref is enabled. |
| `backlinks-from/name` | ordered list of type names | not set | Source types for target type `name`; replaces the default list. |
| `warn-unlabelled-sources` | bool | `true` | Throw warning when a backlink cannot be printed because its source context has no label. |

All list arguments should be enclosed in braces.


Options can also be changed in the middle of the document with with `backlinksetup`,
for example:
```latex
\backlinksetup{
  backlinks-for={definition,theorem},
  backlinks-from={lemma,theorem},
  backlinks-from/definition={theorem,lemma,example}
}
```
This affects all backlinks that are printed afterwards.

# Context and labels

The "current context" identifies the source label of references made with `\ref`, `\cref`, `\Cref` and `\hyperref[label]{text}`.
Each registered label has a single type, regardless of whether it is used as a source or a target.
The backlink list of a label X consists of all permitted source labels Y for which a reference from Y to X was recorded.
For an unlabelled context, only its type is retained, allowing the package to diagnose missing source labels.

### `\backlinkregister{type}{label}`

Globally associates the `label` with `type`.
A "type" can be any identifier, but usually it is the name of the environment
associated to `label`.
The type of a label X determines the backlink list of X as follows:
- If the type of X does not appear in the list `backlinks-for`, then the backlink
list of X is always empty. Thus the type of X serves as its *target type*.
- If a reference to a label X occurs within the context (see below) of a label Y,
then Y appears in the backlink list of X if the type of Y appears in the list 
`backlinks-from/type_of_X` (or in the default list `backlinks-from` if
`backlinks-from/type_of_X` does not exist).
Thus the type of Y serves as its *source type*.

If this command is called a second time with the same label, then it is ignored
and a warning is given if the new registration conflicts with the old one.

Label and type arguments may be macros; their values are expanded when supplied.


### `\backlinksetcontext{type}{label}`

Sets the context to which subsequent reference occurrences belong.
It also registers the association between label and type.
For a labelled context, the type is taken from the label's registration, not stored separately in the context.
An empty type is sufficient if the label has already been registered in the current compilation.
For an unlabelled context, the supplied type is retained only for missing-label warnings.
It does not create a LaTeX label or step a counter: the caller must do that separately, as in the following example.

```latex
\begin{lemma}
  \label{lem:compact}
  \backlinksetcontext{lemma}{lem:compact}
  By \cref{thm:continuity}, ...
\end{lemma}
```

The occurrence of thm:continuity is attributed to lem:compact, with source type lemma.
The context change is local to the current TeX group.
An inner tracked environment overrides it; at its end the outer context is restored.
Ordinary subenvironments, such as enumerate, leave the context unchanged.

Every tracked statement should set a context, even if its type is not currently allowed by the options.
This prevents references in an inner statement from being attributed to an outer statement.
The package records all contexts and filters them at output time.

A context with an empty label records no references.
If the source type is nonempty but its label is empty, a reference generates a warning only if the registered target type is in backlinks-for and the source type is in that target's effective backlinks-from list.
The warning contains the source type, target label and input line.
Its source location uses LaTeX's standard "on input line N." format so editors can extract the line number for navigation.
This also applies to proofs which inherit an unlabelled statement's context.
The current filters are applied when the reference occurs, including target-specific overrides and empty source lists.
Excluded source or target types and targets without a registered type do not generate these warnings.
Target types are obtained from registrations in the current run or from the previous run; a forward target may therefore first generate a warning on the next compilation.
Starred statements follow the same rules if they have a nonempty context type.
No warning is issued outside a typed context, after backlinkclearcontext, during suspended collection or in amsmath measuring passes.
Disable these warnings globally with `warn-unlabelled-sources=false` as a package option or with:

```latex
\backlinksetup{warn-unlabelled-sources=false}
```

Set the value to true to enable the warnings again; this setting does not affect other package warnings or change which backlinks are recorded.
For an unlabelled or unnumbered statement, use e.g.
```latex
\backlinksetcontext{lemma}{}
```

Do not invent labels for unnumbered statements unless you also provide meaningful LaTeX/cleveref reference data for them.

```latex
\backlinkclearcontext
```

Locally clears both context fields.



# Proofs

```latex
\backlinkremember{type}{label}
```

Globally remembers the most recently completed statement.
Call this macro at the end of every tracked statement, including statements excluded by the options and those without labels.
An empty label deliberately replaces an older remembered label.
If the label is nonempty and has not already been registered, it is registered using the supplied type.
Otherwise, the registered type is used; a separate type is remembered only for unlabelled statements.

```latex
\backlinkproofcontext
```

Locally selects the remembered statement (from `\backlinkremember`) as the current context.
References in the proof then have the type and label of that statement, not source type proof.
With no remembered statement, no references are recorded.

To apply this automatically to an existing proof environment, you may add
```latex
\AddToHook{env/proof/begin}{\backlinkproofcontext}
```

The package does not install this hook itself.
Remembering completed statements must also be implemented by the caller.
Proofs do not themselves change the remembered statement, so successive proofs can belong to the same statement.
The chosen context remains local to the proof even if nested statements change the global remembered statement.

For a delayed proof, override the context explicitly after beginning it:
```latex
\begin{proof}
  \backlinksetcontext{lemma}{lem:earlier}
  ...
\end{proof}
```

The caller controls which environments count as completed statements.
If, for example, claim environments are to be handled differently, their wrappers should not update the remembered statement in the same way as top-level statements.

# Printing backlinks

```latex
\backlinkprint[type]{label}
```

Prints backlinks to label, without a heading, paragraph break, font change or box.
The target type is obtained from registrations in the current run, or from the previous run if the label has not yet been registered.
The optional argument is only a fallback for a label without a registration; it never overrides a registered type.
If neither a registered nor a fallback type is known, the command gives a warning and produces no output.

Only target types in the target list (`backlinks-for`) produce output.
With the cleveref option enabled, the applicable source list is traversed in its specified order.
Each nonempty source group is printed with one `\cref{label1,label2,...}` call, so cleveref handles plural names, sorting, links and compression.
Within each group, references are separated by commas instead of conjunctions such as "and" or "und".
This change is local to the backlink list and does not affect ordinary cleveref references.
With cleveref's sort option, references are sorted without forming ranges; its default also compresses suitable consecutive references.

Without the cleveref option, each source is printed with an individual `\ref` call, without type names or range compression.
Sources are listed in document (registration) order, regardless of the order of the allowed source types or of the reference calls in their bodies or proofs.
For example, the output may be "2, 4, 7, 9".

The command `\backlinkseparator` separates groups when cleveref is enabled (default: semicolon and space) or individual references otherwise (default: comma and space).
It may be changed with
```latex
\renewcommand{\backlinkseparator}{;\space}
```

Repeated references from the same source to the same target appear only once.
Self-references are omitted.
A source type is used for filtering and, if cleveref is enabled, grouping, while the actual reference name comes from that source label's cleveref metadata.
Consequently, correctly typed labels are still the caller's responsibility.

## Conditional output

```latex
\ifbacklinkexists[type]{label}{code if present}{code if absent}
```

Uses exactly the same filtering as `\backlinkprint`.
The chosen branch executes in the caller's scope, so it may contain structural commands such as `\tcblower`.

For a classical statement, call this before closing its internal environment:
```latex
\ifbacklinkexists[lemma]{lem:compact}{
  \par\nopagebreak\smallskip
  {\normalfont\small
   Referenced in: \backlinkprint[lemma]{lem:compact}\par}
}{}
```

For a tcolorbox, call this before closing the box:
```latex
\ifbacklinkexists[lemma]{lem:compact}{
  \tcblower
  Referenced in: \backlinkprint[lemma]{lem:compact}
}{}
```

Use tcolorbox's fontlower, collower, segmentation style and spacing options to style the lower part.
If the lower part is already used, tcbline is an alternative.
Neither tcolorbox nor a theorem package is loaded by thw-backlinks.
The caller also supplies and translates the heading, e.g. "Referenced in:".

# Suspending collection and explicit records

```latex
{\backlinksuspend
  Material whose references should not generate backlinks.
}
```

Locally suspends collection of references.
It does not affect printing or clear the current context.
At the end of the group, collection resumes with its previous state.

The package automatically suspends collection while printing backlinks, while calling the original ref, cref and Cref commands internally, and while reading standard tables of contents/lists via LaTeX's internal starttoc command.
References in custom repeated material should be surrounded by backlinksuspend as above.

Special reference commands can register a relation explicitly:
```latex
\backlinkrecord{target label}{source label}
```

This does not create labels or change the context.
The source label must have been registered in the current compilation, either with backlinkregister or with backlinksetcontext.
An unregistered nonempty source label produces a warning and the relation is ignored.
Empty labels are ignored.
The source type is always obtained from the registration.
It observes backlinksuspend and the same duplicate/self-reference rules as automatic collection.

# Complete example

This example uses standard amsthm environments.
The tracked wrapper supplies the integration which a theorem package would normally provide.
```latex
\documentclass{article}
\usepackage{amsthm}
\usepackage[
  cleveref,
  backlinks-for={definition},
  backlinks-from={lemma},
  backlinks-from/definition={theorem,lemma}
]{thw-backlinks}
\usepackage{hyperref}
\usepackage[sort]{cleveref}

\newtheorem{definition}{Definition}
\newtheorem{theorem}{Theorem}
\newtheorem{lemma}{Lemma}

% Arguments: internal environment name, label.
\NewDocumentEnvironment{tracked}{m m}{
  \begin{#1}
  \label{#2}
  \backlinksetcontext{#1}{#2}
  \def\trackedtype{#1}
  \def\trackedlabel{#2}
}{
  \ifbacklinkexists{\trackedlabel}{
    \par\nopagebreak\smallskip
    {\normalfont\small
     Referenced in: \backlinkprint{\trackedlabel}\par}
  }{}
  \backlinkremember{\trackedtype}{\trackedlabel}
  \expandafter\end\expandafter{\trackedtype}
}
\AddToHook{env/proof/begin}{\backlinkproofcontext}

\begin{document}
\begin{tracked}{definition}{def:compact}
  A definition.
\end{tracked}

\begin{tracked}{lemma}{lem:first}
  A first lemma.
\end{tracked}
\begin{proof}
  Use \cref{def:compact}.
\end{proof}

\begin{tracked}{lemma}{lem:second}
  Another consequence of \ref{def:compact}.
\end{tracked}

\begin{tracked}{theorem}{thm:main}
  A theorem using \cref{def:compact}.
\end{tracked}
\end{document}
```

Compile at least twice.
The definition's backlinks list the theorem first, followed by the two lemmas, even though the theorem occurs later in the document.
Without the cleveref option, the two lemmas would be listed before the theorem using only their reference numbers.

# Auxiliary files and compatibility

- Backlinks are printed from the previous run.
  New records are collected separately and replace the old records on the next run, so deleted references disappear.
  A warning requests another run whenever registrations or relations change.
  Further runs may be needed until ordinary references and pagination stabilize.
- Records are written immediately to the normal .aux file, without page numbers.
  Each relation stores only the target and source labels, while the label registrations store their types.
  Older three-argument relation records are read as label pairs, ignoring their redundant source types, and are automatically rewritten in the new format on recompilation.
  The public commands backlinkAuxLabel and backlinkAuxRecord are reserved for that file format; documents should not call them directly.
- The instrumented commands are ref, cref, Cref, and the label form of hyperref, whenever these commands are available, independently of the cleveref output option.
  A link written as `\hyperref[label]{text}` records its label as a target.
  References inside the link text are also collected.
  The four-argument hyperref form does not itself record a target.
  Their starred forms are preserved when supported by the original command (normally with hyperref).
  pageref, crefrange, Crefrange and other reference variants are not instrumented.
  A custom command that calls an instrumented command is normally captured too.
- The wrappers are protected commands intended for typeset references, not for extracting reference numbers in an edef or other expandable calculations.
  The underlying reference packages remain responsible for PDF-string support.
- Collection is skipped in amsmath measuring passes.
  For other packages that replay or measure content, use backlinksuspend where necessary.
- Context attribution follows TeX execution and grouping.
  Material typeset later in a header or another delayed context needs explicit integration.
  No source-file parsing or automatic inference from arbitrary environments takes place.
- With nofiles, no backlink data is written and no backlink rerun warning is emitted.
  Existing .aux data may still be used for printing.
- When using includeonly, the excluded files' .aux data can be read and used, but changes to their references need a full compilation.
  A partial compilation can give a backlink rerun warning because not all previous events are recollected.
- Labels must obey cleveref's usual restrictions (in particular, no commas).
  Use the same consistent, expandable label spelling for contexts and references.
- Loading thw-backlinks alone does not activate backlinks in thw-theorems.
  Enable that package's backlinks option to use its built-in context, proof and output integration, and configure the backend with backlinksetup.

# Tests

The tests directory contains regression fixtures and a PowerShell runner.
Run
```powershell
powershell -ExecutionPolicy Bypass -File .\tests\run-tests.ps1
```

The runner uses a temporary directory and requires pdflatex and pdftotext on PATH.
It checks grouped output, proof contexts, filtering, auxiliary file stability, removed references, suspension, use with/without hyperref, a breakable tcolorbox and configurable warnings for missing source labels.
Pass -LuaLaTeX to additionally run the reference tests with lualatex; this requires a working LuaLaTeX installation, including its font cache.

