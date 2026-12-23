%% This is a document class for creating notes in mathematics, such as
%% lecture notes.

% ----- Identification part ----

\ProvidesPackage{thw-notes}
% We use the LaTeX 3 syntax for key/value package options, which was introduced to
% the LaTeX kernel in 2020,
% and possibly also \UseName, which according to the LaTeX Companion 3, page 528,
% was added in 2022.
\NeedsTeXFormat{LaTeX2e}[2022/06/02]

%%% ----- Package options -----

\DeclareKeys{
	%% Options passed on to thw-theorems
	backlinks.code = {\PassOptionsToPackage{backlinks=#1}{thw-theorems}},
	backlinks.default:n = true, % A bare backlinks option means backlinks=true.
	backlinks-inside-box.code = {
		\PassOptionsToPackage{backlinks-inside-box={#1}}{thw-theorems}
	},
	backlinks-inside-box.value_required:n = true,
	theoremlevel.code = {\PassOptionsToPackage{theoremlevel=#1}{thw-theorems}},
	additional-environments.code = {
		\PassOptionsToPackage{additional-environments={#1}}{thw-theorems}
	},
	italic-environments.code = {
		\PassOptionsToPackage{italic-environments={#1}}{thw-theorems}
	},
	thmbreak.if = @thwnotes@thmbreak,
	cleveref.if = @thwnotes@cleveref,
	% Base class
	base-class.store = \@thwnotes@baseclass,
	% Mode of class
	mode.store = \@thwnotes@mode,
	private-comments.if = @thwnotes@private,
	% thmtoc settings
	thmtoc.store = \@thwnotes@thmtoc,
}

\DeclareUnknownKeyHandler{
	\PassOptionsToClass{\CurrentOption}{article}
	\PassOptionsToClass{\CurrentOption}{report}
}

\SetKeys{
	thmbreak=false,
	theoremlevel=section,
	cleveref=false,
	thmtoc=thmlemdef,
	base-class=article,
	mode=paper,
	private=false,
	backlinks=true
}

\ProcessKeyOptions

%%% ----- Package loading -----

%% Load base document class and choose thmtoc-head
\RequirePackage{etoolbox} % \ifbool etc.
\ifdefstring{\@thwnotes@baseclass}{article}{
	\PassOptionsToPackage{thmtoc-head=section}{thw-theorems}
	\LoadClass{article}
}{}
\ifdefstring{\@thwnotes@baseclass}{report}{
	\PassOptionsToPackage{thmtoc-head=chapter}{thw-theorems}
	\LoadClass{report}
}{}

%% Packages needed for the document class to work
%% thw-theorems is loaded further below
\PassOptionsToPackage{english,german}{babel}
\RequirePackage{babel}
\RequirePackage{xcolor}
\RequirePackage{setspace} % for \setstretch
\RequirePackage{makeidx} % Indexing
\RequirePackage{tikz,pgfornament} % For frontpage
\RequirePackage[pagestyles]{titlesec} % Customise section titles

%% Convenience packages: Not necessary for the class to work, but I usually want them
%% to be included.
\RequirePackage{thw-math}
\RequirePackage{booktabs}
\RequirePackage{ragged2e} % \RaggedRight
\RequirePackage[autostyle=true, german=quotes, english=american]{csquotes}
\RequirePackage[shortlabels]{enumitem}
\RequirePackage[unbalanced,totoc]{idxlayout}
\RequirePackage[left=2.5cm,right=2.5cm,top=2.5cm,bottom=3cm]{geometry}


%%% ----- Pass package options to thw-theorems -----

%% Boolean options
\ifbool{@thwnotes@thmbreak}{
	\PassOptionsToPackage{thmbreak=true}{thw-theorems}
}{
	\PassOptionsToPackage{thmbreak=false}{thw-theorems}
}
\ifbool{@thwnotes@cleveref}{
	\PassOptionsToPackage{cleveref=true}{thw-theorems}
}{
	\PassOptionsToPackage{cleveref=false}{thw-theorems}
}

%% Mode of thw-notes
% boxes mode (uses tcolorboxes)
\ifdefstring{\@thwnotes@mode}{boxes}{
	\PassOptionsToPackage{tcb-default}{thw-theorems}
}{}
% In mode "paper", there is nothing to actually do

\RequirePackage{thw-theorems}

%% thmtoc settings

% thmtoc: Theorems, Lemmas, Definitions, Algorithms
\ifdefstring{\@thwnotes@thmtoc}{thmlemdefalgo}{
	\setthmtocenvs{thm}{theorem,corollary}
	\setthmtocenvs{lem}{lemma,proposition,lemcorollary}
	\setthmtocenvs{def}{definition,notation}
	\setthmtocenvs{algo}{algorithm}
	\newcommand{\printallthmtocs}{
		\newpage
		\pdfbookmark{\GetTranslation{Theorem-List}}{thmtoc-thm}
		\printthmtoc[thm]{\GetTranslation{Theorem-List}}
		\newpage
		\pdfbookmark{\GetTranslation{Lemma-Proposition-List}}{thmtoc-lem}
		\printthmtoc[lem]{\GetTranslation{Lemma-Proposition-List}}
		\newpage
		\pdfbookmark{\GetTranslation{Definition-List}}{thmtoc-def}
		\printthmtoc[def]{\GetTranslation{Definition-List}}
		\newpage
		\pdfbookmark{\GetTranslation{Algorithm-List}}{thmtoc-algo}
		\printthmtoc[algo]{\GetTranslation{Algorithm-List}}
	}
}{}

% thmtoc: Theorems, Lemmas, Definitions
\ifdefstring{\@thwnotes@thmtoc}{thmlemdef}{
	\setthmtocenvs{thm}{theorem,corollary}
	\setthmtocenvs{lem}{lemma,proposition,lemcorollary}
	\setthmtocenvs{def}{definition,notation}
	\newcommand{\printallthmtocs}{
		\newpage
		\pdfbookmark{\GetTranslation{Theorem-List}}{thmtoc-thm}
		\printthmtoc[thm]{\GetTranslation{Theorem-List}}
		\newpage
		\pdfbookmark{\GetTranslation{Lemma-Proposition-List}}{thmtoc-lem}
		\printthmtoc[lem]{\GetTranslation{Lemma-Proposition-List}}
		\newpage
		\pdfbookmark{\GetTranslation{Definition-List}}{thmtoc-def}
		\printthmtoc[def]{\GetTranslation{Definition-List}}
	}
}{}

% thmtoc: Theorems and Lemmas, Definitions
\ifdefstring{\@thwnotes@thmtoc}{thmdef}{
	\setthmtocenvs{thm}{theorem,corollary,lemma,proposition,lemcorollary}
	\setthmtocenvs{def}{definition,notation}
	\newcommand{\printallthmtocs}{
		\newpage
		\pdfbookmark{\GetTranslation{Theorem-Lemma-List}}{thmtoc-thm}
		\printthmtoc[thm]{\GetTranslation{Theorem-Lemma-List}}
		\newpage
		\pdfbookmark{\GetTranslation{Definition-List}}{thmtoc-def}
		\printthmtoc[def]{\GetTranslation{Definition-List}}
	}
}{}

%%% ----- Private comments -----

\newcommand{\@thwnotes@privatefont}{}
\newcommand{\@thwnotes@privatebegin}{}
\newcommand{\@thwnotes@privateend}{}

\NewDocumentCommand{\privatecomment}{m}{%
	\ifbool{@thwnotes@private}{\begingroup\@thwnotes@privatefont\@thwnotes@privatebegin #1\@thwnotes@privateend\endgroup}{}%
}

\NewDocumentEnvironment{privatecomments}{+b}{%
	\ifbool{@thwnotes@private}{%
		\@thwnotes@privatefont\@thwnotes@privatebegin #1\@thwnotes@privateend
	}{}%
}{}

%%% ----- Lecture ends -----

\newcommand{\lectureendfont}{\footnotesize\itshape}

\ExplSyntaxOn
\bool_new:N \g_thwnotes_lectureend_all_bool % Show every lecture cycle.
\bool_gset_true:N \g_thwnotes_lectureend_all_bool
\seq_new:N \g_thwnotes_lectureend_ranges_seq % Inclusive ranges {first}{last}.
\seq_new:N \l_thwnotes_lectureend_match_seq % Captured endpoints of a filter entry.
\msg_new:nnn {thw-notes}{invalid-lectureend-filter}
	{Invalid~lecture~cycle~filter~'#1'.~Use~integers~or~ascending~integer~ranges.}

% #1: one filter entry; store an integer as a one-element range.
\cs_new_protected:Npn \__thwnotes_lectureend_filter:n #1 {
	\regex_extract_once:nnNTF
		{\A\s*([+\-]?[0-9]+)\s*(?:-\s*([+\-]?[0-9]+)\s*)?\Z}
		{#1}\l_thwnotes_lectureend_match_seq {
		\tl_set:Ne \l_tmpa_tl {\seq_item:Nn \l_thwnotes_lectureend_match_seq {2}}
		\tl_set:Ne \l_tmpb_tl {\seq_item:Nn \l_thwnotes_lectureend_match_seq {3}}
		\tl_if_empty:NT \l_tmpb_tl {\tl_set_eq:NN \l_tmpb_tl \l_tmpa_tl}
		\int_compare:nNnTF {\l_tmpa_tl} > {\l_tmpb_tl}
			{\msg_error:nnn {thw-notes}{invalid-lectureend-filter}{#1}}
			{
				\seq_gput_right:Ne \g_thwnotes_lectureend_ranges_seq
					{{\int_eval:n {\l_tmpa_tl}}{\int_eval:n {\l_tmpb_tl}}}
			}
	}{
		\msg_error:nnn {thw-notes}{invalid-lectureend-filter}{#1}
	}
}

% Replace the global selection; "all" enables all keys, an empty list none.
\NewDocumentCommand{\showlectureend}{m}{
	\group_begin:
		\seq_gclear:N \g_thwnotes_lectureend_ranges_seq
		\str_if_eq:eeTF {\tl_trim_spaces:n {#1}} {all}
			{\bool_gset_true:N \g_thwnotes_lectureend_all_bool}
			{
				\bool_gset_false:N \g_thwnotes_lectureend_all_bool
				\clist_map_inline:nn {#1}{\__thwnotes_lectureend_filter:n {##1}}
			}
	\group_end:
}

% #1: key, #2/#3: inclusive range endpoints.
\prg_new_conditional:Npnn \__thwnotes_lectureend_in_range:nnn #1#2#3 {T} {
	\int_compare:nNnTF {#1} < {#2}
		{\prg_return_false:}
		{
			\int_compare:nNnTF {#1} > {#3}
				{\prg_return_false:}{\prg_return_true:}
		}
}

% #1: lecture number, #2: date; keep font changes local to the note.
\cs_new_protected:Npn \__thwnotes_lectureend_print:nn #1#2 {
	\marginpar{\lectureendfont\GetTranslation{Lecture-End}~#1\GetTranslation{Lecture-End-Suffix}\\#2}
}

% #1: cycle key, #2: lecture number, #3: date.
\NewDocumentCommand{\lectureend}{m m m}{
	\bool_if:NTF \g_thwnotes_lectureend_all_bool
		{\__thwnotes_lectureend_print:nn {#2}{#3}}
		{
			\seq_map_inline:Nn \g_thwnotes_lectureend_ranges_seq {
				\__thwnotes_lectureend_in_range:nnnT {#1} ##1 {
					\__thwnotes_lectureend_print:nn {#2}{#3}
					\seq_map_break:
				}
			}
		}
}
\ExplSyntaxOff

%%% ----- Global settings -----

% No page break right before the beginning of a list
\@beginparpenalty=10000
% Equations may break over pages
\allowdisplaybreaks[1]
% Boldface transfers to math mode
\g@addto@macro\bfseries{\boldmath}
% Slightly increase distance between lines
\setstretch{1.1}
% Enumeration of equations
\numberwithin{equation}{section}
\renewcommand{\theequation}{\thesection.\Alph{equation}}

%%% ----- Frontpage -----

%% Comands storing document information
\newcommand{\@thwnotes@semester}{}
\newcommand{\semester}[1]{\renewcommand{\@thwnotes@semester}{#1}}
\newcommand{\@thwnotes@logo}{}
\newcommand{\logo}[1]{\renewcommand{\@thwnotes@logo}{#1}}
\newcommand{\@thwnotes@basedon}{}
\newcommand{\basedon}[1]{\renewcommand{\@thwnotes@basedon}{#1}}
%% Fonts used on front page
\newcommand{\@thwnotes@front@titlefont}{\fontsize{28}{28}\bfseries}
\newcommand{\@thwnotes@front@semesterfont}{\fontsize{18}{18}}
\newcommand{\@thwnotes@front@datefont}{\fontsize{16}{16}}
\newcommand{\@thwnotes@front@authorfont}{\fontsize{14}{14}}
\newcommand{\@thwnotes@front@basedonfont}{\fontsize{12}{12}\itshape}
% Front page command
\newcommand{\frontpage}{%
	\thispagestyle{empty}%
	% Logo in top-left corner
	\ifdefempty{\@thwnotes@logo}{}{%
		\smash{\@thwnotes@logo}%
	}%

	\vspace*{0.2\textheight}
	\begin{center}
		% Title
		\normalfont\@thwnotes@front@titlefont\selectfont%
		\@title
		
		% Semester
		\ifdefempty{\@thwnotes@semester}{}{%
			\vspace{0.5cm}%
			\normalfont\@thwnotes@front@semesterfont\selectfont%
			\@thwnotes@semester%
		}

		% Date
		\ifdefempty{\@date}{}{%
			\vspace{0.5cm}%
			\normalfont\@thwnotes@front@datefont\selectfont%
			\@date%
		}
		
		% Ornament
		\vspace{0.6cm}
		\begin{tikzpicture}
			\path (0,0) to[ornament=83] (10,0);
		\end{tikzpicture}
		
		\vspace{0.5cm}%
		\ifdefempty{\@thwnotes@basedon}{%
			\normalfont\@thwnotes@front@authorfont\selectfont%
			\@author%
		}{%
			\normalfont\@thwnotes@front@authorfont\selectfont%
			\GetTranslation{WrittenBy} \@author
			
			\vspace{0.3cm}%
			\normalfont\@thwnotes@front@basedonfont\selectfont%
			\GetTranslation{BasedOn} \@thwnotes@basedon
		}
	\end{center}
	\newpage
}

%%% ----- Header and footer -----

\newpagestyle{normal}{%
	\setheadrule{.4pt}%
	\sethead{
		\firsttitlemarks\normalfont\itshape
		\ifdefempty{\sectiontitle}
			{\ifthechapter{\thechapter\ }{}\chaptertitle}
			{\ifthesection{\thesection\ }{}\sectiontitle}
		}{}{\thepage}%
}
\renewpagestyle{plain}{%
  \setheadrule{.4pt}%
  \sethead{}{}{\thepage}%
}
\newpagestyle{plain-foot}{%
  \setheadrule{.4pt}%
  \setfoot{}{\thepage}{}%
}

\pagestyle{normal}
\setlength{\headheight}{13.69pt}


%%% ----- titlesec -----

\newcommand{\chapformat}[1]{%
	\parbox[c]{0.75\textwidth}{\filright\bfseries\fontsize{30}{30}\selectfont #1}%
	\parbox[c]{0.25\textwidth}{\filleft\fontsize{100}{0}\bfseries\selectfont\thechapter}%
}
\titleformat{\chapter}[block]{\thispagestyle{empty}\filright\normalfont}
	{}{0pt}{\chapformat}[\vspace{5pt}\hrule height 1.5pt]
\titleformat{name=\chapter,numberless}[block]{\filright\normalfont}{}{0pt}
	{\filright\bfseries\Huge\usefont{T1}{ppl}{b}{n}}
\titlespacing{\chapter}{0pt}{0pt}{25pt}

\titleformat{\section}{\bfseries\sffamily\Large}{\thesection}{5pt}{}{}

\titleformat{\part}[display]
	{\thispagestyle{empty}\centering\usefont{T1}{ppl}{m}{n}\bfseries\LARGE}
	{\partname\ \thepart}{15pt}{\Huge}

%% ----- Indexing commands -----

% \defemph{#1} prints #1 (in \emph and orange) and puts it into the index.
% \defemph*{#1} does not put #1 into the index.
\definecolor{defemph}{named}{orange}
\NewDocumentCommand{\defemph}{s m}{%
	\IfBooleanTF{#1}{%
		% Starred version
		\emph{\color{defemph}#2}%
	}{%
		\emph{\color{defemph}#2}\index{#2}%
	}%
}
