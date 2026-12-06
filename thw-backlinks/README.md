The following is a documentation of the package options and commands defined by the thw-backlinks package.

This package provides an interface for printing backlinks below "target" environments such as theorems.
These backlinks show in which "source" environments the target environment is referenced:
> **Theorem 1.1.** We have that... <br>
> Referenced in: 1.2, 1.6, 1.7, 2.1.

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

## The type of a label

Each label that may potentially appear as a source or target for backlinks must
have a *type*.
A *type* can be any identifier, but usually it is the name of the environment
associated to `label`.
The *type* of a label X determines the backlink list of X as follows:
- If the *type* of X does not appear in the list `backlinks-for`, then the backlink
list of X is always empty. Thus the *type* of X serves as its *target type*.
- If a reference to a label X occurs within the context (see below) of a label Y,
then Y appears in the backlink list of X if the *type* of Y appears in the list 
`backlinks-from/type_of_X` (or in the default list `backlinks-from` if
`backlinks-from/type_of_X` does not exist).
Thus the *type* of Y serves as its *source type*.

#### `\backlinkregister{type}{label}`

Globally sets the *type* of `label` to `type`.
If this command is called a second time with the same label, then it is ignored
and a warning is given if the new `type` conflicts with the stored one.
Label and type arguments may be macros; their values are expanded when supplied.

Note that this command does not define a new label: it receives an already
existing label.

## The current context

#### `\backlinksetcontext{type}{label}`

Sets the *current context* to `label` and also calls `\backlinkregister{type}{label}`.
If the label in the *current context* is `Y`, then all references to a label `X`
made with `\ref{X}`, `\cref{X}`, `\Cref{X}` and
`\hyperref[X]{text}` are considered to have source `Y`,
and this information is stored in the aux file.
This does not require the label `X` to be associated with a type:
Backlinks to typeless labels are also recorded in the aux file,
and can be printed
(see the discussion of the optional `type` argument of `\backlinkprint` below).

The argument `type` is ignored unless `label` is empty.
With an empty `label`argument,
the command `\backlinksetcontext{type}{}` signifies that there is
is a *current context* of type `type`, but that this context has no label.
A warning is given if a backlink from a source without a label is needed.
The purpose of the `type` argument is to ensure that the warning is only given
when it is truly needed; that is, if the `type` appears in the `backlinks-from`
list of the target type.
These warnings can be turned off with the package option
`warn-unlabelled-sources=false`.

The *current context* is local to the current TeX group.
An inner environment which sets a *current context* overrides it;
at its end the outer *current context* is restored.

Note that this command does not define a new label: it receives an already
existing label.

#### `\backlinkclearcontext`

Locally clears the type and label of the *current context*.

## Remembering context (for proofs)

The context of a label which belongs to an environment should usually end when
the corresponding environment ends.
However, it is sometimes desirable to reuse an earlier context:
For example, the proof of a lemma should have the same context as the lemma itself.
This can, of course, be achieved by repeating `\backlinksetcontext`
in the proof environment:
```latex
\begin{lemma}
    \label{lemma-label}%
    \backlinksetcontext{lemma}{lemma-label}%
    We have that...
\end{lemma}
...
\begin{proof}
    \backlinksetcontext{lemma}{lemma-label}%
    It holds that...
\end{proof}
```
(As the *current context* is local to the current TeX group, it is not necessay
to clear the context at the end of the proof environment.)
However, this approach requires the user to repeat the label whose context should be
used.
The following commands provide a convenient interface for repeating the last
context, which is sufficient for proofs which come immediately after the
environment that they belong to.
For proofs that come later, `backlinksetcontext` has to be used as in the
example above.


#### `\backlinkremember{type}{label}`

Globally stores `type` and `label` for later use.
This also calls `\backlinkregister{type}{label}`.
A new call to `\backlinkremember` will override the previous values,
so the stored values "remember" the most recent context
(for which `\backlinkremember` was called).
This macro should be called at the end of every context.

Calling `\backlinkremember` with an empty `label` is useful to override the
remembered label:
```latex
\begin{lemma}
    \label{lemma-label}%
    \backlinksetcontext{lemma}{lemma-label}%
    ...
    \backlinkremember{lemma}{lemma-label}
\end{lemma}

\begin{theorem}% Theorem without a label
    \backlinksetcontext{theorem}{}
    ...
    % The following call to \backlinkremember ensures that the following proof
    % does not use the context of the previous lemma
    \backlinkremember{theorem}{}
\end{theorem}
\begin{proof}
    \backlinkuseremember
    ...
\end{proof}
```

#### `\backlinkuseremember`

Calls `\backlinksetcontext` with the currently remembered `type` and `context`
from the last call of `\backlinkremember`.


# Printing backlinks

#### `\backlinkprint[type]{label}`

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
For example, the output may be "2, 4, 7, 9."

The command `\backlinkseparator` separates groups when cleveref is enabled (default: semicolon and space) or individual references otherwise (default: comma and space).
It may be changed with
```latex
\renewcommand{\backlinkseparator}{;\space}
```

The command `\backlinkterminator` is printed once at the end of each nonempty backlink list, with a period as its default value.
To omit the final punctuation, use
```latex
\renewcommand{\backlinkterminator}{}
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

# Further commands

#### `\backlinksuspend`

Locally (that is, in the current TeX group) suspends the collection of references.
In other words, references from the current group will not be recorded in the
aux file, and hence will not appear in backlink lists.
This command does not clear the current context.

The package automatically suspends collection while printing backlinks
(so that a "Lemma X was referenced in Theorem Y" backlink below Lemma X
is not registered as a reference from X to Y), 
while calling the original `\ref`, `\cref` and `\Cref` commands internally,
and while reading standard tables of contents/lists via LaTeX's internal `starttoc` command.

#### `\backlinkrecord{target label}{source label}`

For the purposes of recording backlinks, this command has the same effect as 
an appeareance of `\ref{target label}` in the context of the `source label`:
It records a reference from `source label` to `target label` in the aux file
(unless `backlinksuspend` is active).
Hence `source label` will appear in the backlink list of `target label` if it
the types of the labels allow this (as specified by `backlinks-for` and `backlinks-from`)

This command does not create labels or change the context.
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
\AddToHook{env/proof/begin}{\backlinkuseremember}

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

