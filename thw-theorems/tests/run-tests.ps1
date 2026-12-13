# Compile integration fixtures in a fresh temporary directory.
$ErrorActionPreference = 'Stop'
$packageRoot = Split-Path $PSScriptRoot -Parent
$projectRoot = Split-Path $packageRoot -Parent
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('thw-theorems-tests-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
foreach ($relativeFile in @('thw-theorems\thw-theorems.sty','thw-theorems\thw-theorems-dict.sty','thw-backlinks\thw-backlinks.sty','thw-thmtoc\thw-thmtoc.sty','thw-notes\thw-notes.cls','thw-math\thw-math.sty')) {
 Copy-Item -LiteralPath (Join-Path $projectRoot $relativeFile) -Destination $testRoot
}
$fixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'backlinks.tex') -Raw
$options = 'backlinks,cleveref'
$backendSetup = 'backlinks-from/definition={theorem,lemma,example,custom},backlinks-from/lemma={},backlinks-for={definition,lemma,theorem},backlinks-from={lemma}'
$groupsExpected = @('thm:target','lem:a,lem:b','ex:a','custom:a','thm:target','lem:a','ex:nested','lem:b')
$recordsExpected = @(
 '\backlinkAuxRecord{def:b}{ex:nested}',
 '\backlinkAuxRecord{def:a}{lem:a}',
 '\backlinkAuxRecord{def:b}{lem:a}',
 '\backlinkAuxRecord{def:a}{lem:b}',
 '\backlinkAuxRecord{thm:target}{lem:b}',
 '\backlinkAuxRecord{def:a}{thm:target}',
 '\backlinkAuxRecord{def:b}{thm:target}',
 '\backlinkAuxRecord{def:a}{ex:a}',
 '\backlinkAuxRecord{def:a}{custom:a}',
 '\backlinkAuxRecord{def:a}{warn:a}'
)
function Assert-True([bool]$condition, [string]$message) {
 if (-not $condition) { throw "$message. Files: $testRoot" }
}
function Invoke-Compile([string]$name) {
 & pdflatex -interaction=batchmode -halt-on-error "$name.tex" | Out-Null
 if ($LASTEXITCODE -ne 0) {
  Get-Content -LiteralPath "$name.log" -Tail 45
  throw "Compilation failed for $name. Files: $testRoot"
 }
}
Push-Location $testRoot
try {
 foreach ($variant in @('classic','boxed','mixed','external','default-placement','empty-placement','no-hyperref','german','preloaded','quiet')) {
  $variantOptions = $options
  $variantSetup = $backendSetup
  if ($variant -eq 'boxed') { $variantOptions += ',tcb-default,backlinks-inside-box={definition,theorem,lemma}' }
  if ($variant -eq 'mixed') { $variantOptions += ',tcb-environments={definition,theorem}' }
  if ($variant -eq 'external') { $variantOptions += ',tcb-environments={definition,theorem},backlinks-inside-box={theorem}' }
  if ($variant -in @('default-placement','empty-placement')) { $variantOptions += ',tcb-environments={definition,theorem}' }
  if ($variant -eq 'empty-placement') { $variantOptions += ',backlinks-inside-box={}' }
  if ($variant -eq 'quiet') { $variantSetup += ',warn-unlabelled-sources=false' }
  $hyperref = if ($variant -eq 'no-hyperref') { '' } else { '\usepackage{hyperref}' }
  $stars = if ($variant -eq 'no-hyperref') { '' } else { '\ref*{def:a}; \cref*{def:a}; \Cref*{def:a}.' }
  $language = if ($variant -eq 'german') { '\usepackage[ngerman]{babel}' } else { '\usepackage[english]{babel}' }
  $preload = if ($variant -eq 'preloaded') { '\usepackage[cleveref,backlinks-from={exercise}]{thw-backlinks}' } else { '' }
  $longBox = if ($variant -eq 'mixed') { '\ExplSyntaxOn\prg_replicate:nn{48}{A~line~to~exercise~page~breaks.\par}\ExplSyntaxOff' } else { '' }
  $source = $fixture.Replace('% LANGUAGE',$language).Replace('% PRELOAD',$preload).Replace('% OPTIONS',$variantOptions).Replace('% HYPERREF',$hyperref).Replace('% STAR-REFERENCES',$stars).Replace('% LONG-BOX',$longBox)
  $source = $source.Replace('% BACKLINK-SETUP',('\backlinksetup{' + $variantSetup + '}'))
  if ($variant -in @('external','default-placement','empty-placement')) {
   $source = $source.Replace('% TRACK-LOWER','\tcbset{before upper={\let\testOriginalTcblower\tcblower\def\tcblower{\typeout{BOX-LOWER}\testOriginalTcblower}}}')
  }
  Set-Content -LiteralPath "$variant.tex" -Value $source -Encoding UTF8
  Invoke-Compile $variant
  Assert-True ((Get-Content -LiteralPath "$variant.log" -Raw).Contains('Backlinks have changed')) 'Missing initial rerun warning'
  Invoke-Compile $variant
  Invoke-Compile $variant
  $log = Get-Content -LiteralPath "$variant.log" -Raw
  if ($variant -eq 'external') {
   Assert-True (([regex]::Matches($log,'(?m)^BOX-LOWER')).Count -eq 1) 'External lists used tcblower or changed the internal theorem list'
  }
  if ($variant -in @('default-placement','empty-placement')) {
   Assert-True (([regex]::Matches($log,'(?m)^BOX-LOWER')).Count -eq 0) 'Default or empty placement used tcblower'
  }
  Assert-True (-not $log.Contains('Backlinks have changed')) 'Unstable backlink data'
  Assert-True (-not $log.Contains('FAIL:')) 'Conditional output failed'
  Assert-True (-not $log.Contains('There were undefined references')) 'Undefined references'
  $expectedWarnings = if ($variant -eq 'quiet') { 0 } else { 4 }
  Assert-True (([regex]::Matches($log,'Cannot record backlink')).Count -eq $expectedWarnings) 'Incorrect unlabelled-source diagnostics'
  $groups = @([regex]::Matches($log, '(?m)^BACKLINK-GROUP:([^\r\n]+)') | ForEach-Object { $_.Groups[1].Value })
  Assert-True (($groups -join '|') -ceq ($groupsExpected -join '|')) 'Incorrect backlink groups'
  $records = @(Get-Content -LiteralPath "$variant.aux" | Where-Object { $_.StartsWith('\backlinkAuxRecord') })
  Assert-True ($records.Count -eq $recordsExpected.Count) 'Unexpected records (context leak or self-reference)'
  foreach ($record in $recordsExpected) { Assert-True ($records -contains $record) "Missing $record" }
  $pdfText = (& pdftotext -layout "$variant.pdf" -) -join ' '
  $heading = if ($variant -eq 'german') { 'Referenziert in:' } else { 'Referenced in:' }
  Assert-True (([regex]::Matches($pdfText,[regex]::Escape($heading))).Count -eq 3) 'Missing or empty automatic footzones'
  if ($variant -ne 'german') {
   Assert-True ($pdfText -match 'Referenced in:\s*Theorem [0-9.]+; Lemmas [0-9.]+, [0-9.]+; Example [0-9.]+; Custom [0-9.]+\.') 'Incorrect automatic formatted list'
  }
  if ($variant -eq 'mixed') {
   Assert-True ($pdfText.Contains([char]12)) 'Box page-break fixture did not break'
  }
  Write-Output "PASS $variant"
 }
 Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'backlinks-disabled.tex') -Destination $testRoot
 Invoke-Compile 'backlinks-disabled'
 Invoke-Compile 'backlinks-disabled'
 $log = Get-Content -LiteralPath 'backlinks-disabled.log' -Raw
 Assert-True ($log.Contains('PASS:BACKLINKS-DISABLED')) 'Backlinks loaded without options'
 Assert-True (-not $log.Contains('FAIL:')) 'Default behaviour changed'
 Write-Output 'PASS disabled'
 # A display ending an unboxed statement must remain valid on the main vertical list.
 $displayFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'backlink-spacing.tex') -Raw
 foreach ($displayMode in @('plain','parskip','inner')) {
  $name = "display-$displayMode"
  $source = $displayFixture.Replace('mode=boxes','mode=paper').Replace('% PARSKIP', $(if ($displayMode -eq 'parskip') { '\usepackage{parskip}' } else { '' })).Replace('% FOLLOW','').Replace('% CUSTOM-GAP','').Replace('ENDMARK','\[ 1=1 \]')
  if ($displayMode -eq 'inner') { $source = $source.Replace('\begin{lemma}{}{lem:target}{}\[ 1=1 \]\end{lemma}', '\begin{minipage}{\linewidth}\begin{lemma}{}{lem:target}{}\[ 1=1 \]\end{lemma}\end{minipage}') }
  Set-Content -LiteralPath "$name.tex" -Value $source -Encoding UTF8
  Invoke-Compile $name
  Invoke-Compile $name
  $pdfText = (& pdftotext -layout "$name.pdf" -) -join ' '
  Assert-True ($pdfText.Contains('Referenced in:')) "Missing backlinks after display: $displayMode"
  Write-Output "PASS display $displayMode"
 }
 # Compare actual PDF positions with/without parskip and following text.
 $spacingFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'backlink-spacing.tex') -Raw
 foreach ($spacingLayout in @('boxed','unboxed')) {
 $layoutFixture = if ($spacingLayout -eq 'unboxed') { $spacingFixture.Replace('mode=boxes','mode=paper').Replace('ENDMARK','\begin{lemenumerate}\item ENDMARK\end{lemenumerate}') } else { $spacingFixture }
 $spacingGaps = @{}
 $spacingAfterGaps = @{}
 $spacingModes = @('plain-box','plain-text','parskip-box','parskip-text','custom-gap','after-gap-text','after-parskip-text','no-list-text','no-list-after-text','internal-text','internal-after-text')
 if ($spacingLayout -eq 'boxed') {
  $spacingModes += @('plain-proof','parskip-proof','after-gap-proof','after-parskip-proof','no-list-proof','no-list-parskip-proof','no-list-parskip-text')
 }
 foreach ($spacingMode in $spacingModes) {
  $name = "spacing-$spacingLayout-$spacingMode"
  $parskip = if ($spacingMode -like '*parskip*') { '\usepackage{parskip}' } else { '' }
  $follow = if ($spacingMode.EndsWith('-text')) { 'FOLLOWMARK' } elseif ($spacingMode.EndsWith('-proof')) { '\begin{proof}FOLLOWMARK\end{proof}' } else { '' }
  $customGap = if ($spacingMode -eq 'custom-gap') { '\makeatletter\setlength{\@thwthm@beforebacklinkspaceboxed}{7pt}\makeatother' } else { '\makeatletter\setlength{\@thwthm@beforebacklinkspaceboxed}{2pt}\makeatother' }
  if ($spacingLayout -eq 'unboxed') { $customGap = $customGap.Replace('beforebacklinkspaceboxed','beforebacklinkspaceunboxed') }
  $customGap += '\makeatletter\setlength{\@thwthm@afterbacklinkspaceboxed}{0pt}\setlength{\@thwthm@afterbacklinkspaceunboxed}{0pt}\makeatother'
  if ($spacingMode -like '*after*') { $customGap += '\makeatletter\setlength{\@thwthm@afterbacklinkspaceboxed}{7pt}\setlength{\@thwthm@afterbacklinkspaceunboxed}{7pt}\makeatother' }
  $currentFixture = $layoutFixture
  if ($spacingMode -like 'no-list-*') { $currentFixture = $currentFixture.Replace('Use \ref{lem:target}.','No reference.') }
  if ($spacingLayout -eq 'boxed' -and $spacingMode -like 'internal-*') { $currentFixture = $currentFixture.Replace('mode=boxes','mode=boxes,backlinks-inside-box={lemma}') }
  Set-Content -LiteralPath "$name.tex" -Value ($currentFixture.Replace('% PARSKIP',$parskip).Replace('% FOLLOW',$follow).Replace('% CUSTOM-GAP',$customGap)) -Encoding UTF8
  Invoke-Compile $name
  Invoke-Compile $name
  & pdftotext -bbox "$name.pdf" "$name.html"
  Assert-True ($LASTEXITCODE -eq 0) 'Could not extract PDF text positions'
  [xml]$bbox = Get-Content -LiteralPath "$name.html" -Raw
  $words = $bbox.SelectNodes('//*[local-name()="word"]')
  $endWord = @($words | Where-Object { $_.InnerText -eq 'ENDMARK' })[0]
  $backlinkWord = @($words | Where-Object { $_.InnerText -eq 'Referenced' })[0]
  if ($spacingMode -like 'no-list-*') {
   Assert-True ($null -eq $backlinkWord) 'Unexpected backlink list'
   $followWord = @($words | Where-Object { $_.InnerText -eq 'FOLLOWMARK' })[0]
   $spacingAfterGaps[$spacingMode] = [double]::Parse($followWord.yMin,[cultureinfo]::InvariantCulture) - [double]::Parse($endWord.yMax,[cultureinfo]::InvariantCulture)
   continue
  }
  Assert-True ($null -ne $endWord -and $null -ne $backlinkWord) 'Missing spacing markers'
  $spacingGaps[$spacingMode] = [double]::Parse($backlinkWord.yMin,[cultureinfo]::InvariantCulture) - [double]::Parse($endWord.yMax,[cultureinfo]::InvariantCulture)
  if ($spacingMode.EndsWith('-text') -or $spacingMode.EndsWith('-proof')) {
   $followWord = @($words | Where-Object { $_.InnerText -eq 'FOLLOWMARK' })[0]
   Assert-True ($null -ne $followWord) 'Missing following-text marker'
   $spacingAfterGaps[$spacingMode] = [double]::Parse($followWord.yMin,[cultureinfo]::InvariantCulture) - [double]::Parse($backlinkWord.yMax,[cultureinfo]::InvariantCulture)
  }
 }
 foreach ($spacingMode in @('plain-text','parskip-box','parskip-text')) {
  Assert-True ([Math]::Abs($spacingGaps[$spacingMode] - $spacingGaps['plain-box']) -lt 0.02) "Backlink spacing depends on $spacingMode"
 }
 Assert-True ([Math]::Abs($spacingGaps['custom-gap'] - $spacingGaps['plain-box'] - 5*72/72.27) -lt 0.02) 'Configured gap does not directly control spacing'
 foreach ($spacingMode in @('after-gap-text','after-parskip-text')) {
  $baseline = if ($spacingMode -eq 'after-parskip-text') { 'parskip-text' } else { 'plain-text' }
  Assert-True ([Math]::Abs($spacingAfterGaps[$spacingMode] - $spacingAfterGaps[$baseline] - 7*72/72.27) -lt 0.02) "Extra after-gap incorrect: $spacingLayout $spacingMode"
 }
 Assert-True ([Math]::Abs($spacingAfterGaps['no-list-after-text'] - $spacingAfterGaps['no-list-text']) -lt 0.02) 'Extra gap appeared without backlinks'
 if ($spacingLayout -eq 'boxed') {
  Assert-True ([Math]::Abs($spacingAfterGaps['internal-after-text'] - $spacingAfterGaps['internal-text']) -lt 0.02) 'Extra gap affected internal backlinks'
 }
 if ($spacingLayout -eq 'boxed') {
  Assert-True ([Math]::Abs($spacingAfterGaps['plain-text'] - $spacingAfterGaps['parskip-text']) -lt 0.02) 'Spacing after backlinks depends on parskip'
  # A proof must merge its pre-skip with the normal box after-skip, just as without backlinks.
  foreach ($mode in @('plain','parskip')) {
   $noListPrefix = if ($mode -eq 'plain') { 'no-list' } else { 'no-list-parskip' }
   $proofDelta = $spacingAfterGaps["$mode-proof"] - $spacingAfterGaps["$mode-text"]
   $noListDelta = $spacingAfterGaps["$noListPrefix-proof"] - $spacingAfterGaps["$noListPrefix-text"]
   Assert-True ([Math]::Abs($proofDelta - $noListDelta) -lt 0.02) "Proof pre-skip does not merge with the backlink after-skip: $mode"
   $extraMode = if ($mode -eq 'plain') { 'after-gap-proof' } else { 'after-parskip-proof' }
   Assert-True ([Math]::Abs($spacingAfterGaps[$extraMode] - $spacingAfterGaps["$mode-proof"] - 7*72/72.27) -lt 0.02) "Extra after-gap before proof incorrect: $mode"
  }
 }
 Write-Output "PASS fixed $spacingLayout backlink spacing"
 }
 # Without cleveref, the package and class must produce plain backlinks.
 foreach ($mode in @('plain-package','plain-notes')) {
  $header = if ($mode -eq 'plain-notes') {
   '\documentclass[backlinks,mode=boxes]{thw-notes}'
  } else {
   '\documentclass{article}\usepackage[english]{babel}\usepackage[backlinks]{thw-theorems}'
  }
  $source = $header + @'

\usepackage{hyperref}
\backlinksetup{backlinks-for={theorem},backlinks-from={example,lemma}}
\begin{document}
\selectlanguage{english}
\section{Test}
\begin{theorem}{}{thm:target}{}Target.\end{theorem}
\begin{lemma}{}{lem:first}{}Use \ref{thm:target}.\end{lemma}
\begin{example}{}{ex:second}{}Use \ref{thm:target}.\end{example}
\end{document}
'@
  Set-Content -LiteralPath "$mode.tex" -Value $source -Encoding UTF8
  Invoke-Compile $mode
  Invoke-Compile $mode
  $pdfText = (& pdftotext -layout "$mode.pdf" -) -join ' '
  Assert-True ($pdfText -match 'Referenced in:\s*1\.2, 1\.3\.') 'Incorrect plain theorem backlink list'
  Assert-True (-not ((Get-Content -LiteralPath "$mode.log" -Raw).Contains('Backlinks have changed'))) 'Plain theorem data did not stabilize'
  Write-Output "PASS $mode"
 }
 # Item references use cleveref sorting without changing ordinary references.
 $itemFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'thmitemcref.tex') -Raw
 foreach ($mode in @('item-hyperref','item-no-hyperref','item-nosort','item-no-cleveref','item-no-packages')) {
  $hasCleveref = $mode -notin @('item-no-cleveref','item-no-packages')
  $hasHyperref = $mode -notin @('item-no-hyperref','item-no-packages')
  $hyperref = if ($hasHyperref) { '\usepackage{hyperref}' } else { '' }
  $cleverOptions = if ($mode -eq 'item-nosort') { 'nosort' } else { 'sort&compress' }
  $cleverPackage = if ($hasCleveref) { "\usepackage[$cleverOptions]{cleveref}" } else { '' }
  $thwOptions = if ($hasCleveref) { ',cleveref' } else { '' }
  $source = $itemFixture.Replace('% HYPERREF',$hyperref).Replace('% CLEVERPACKAGE',$cleverPackage).Replace('% THWOPTIONS',$thwOptions)
  Set-Content -LiteralPath "$mode.tex" -Value $source -Encoding UTF8
  Invoke-Compile $mode
  Invoke-Compile $mode
  $pdfText = (& pdftotext -layout "$mode.pdf" -) -join ' '
  $expectedRefs = if ($hasCleveref) {
   @('Pair: Lemma 1.1 (a), (b).','Triple: Lemma 1.1 (a), (b), (c).','Single: Lemma 1.1 (b).','Starred: Lemma 1.1 (a), (c).','Plain pair: 1.1 (a), (b).','Plain triple: 1.1 (a), (b), (c).','Plain starred: 1.1 (a), (c).')
  } else {
   @('Plain pair: 1.1 (b), (a).','Plain triple: 1.1 (c), (a), (b).','Plain starred: 1.1 (c), (a).','Fallback: 1.1 (b), (a).','Fallback starred: 1.1 (c), (a).')
  }
  foreach ($expected in ($expectedRefs + 'Plain single: 1.1 (b).')) {
   Assert-True ($pdfText.Contains($expected)) "Incorrect item reference: $expected"
  }
  $log = Get-Content -LiteralPath "$mode.log" -Raw
  $expectedWarnings = if ($hasCleveref) { 0 } else { 2 }
  Assert-True ([regex]::Matches($log,'\\thmitemcref requires cleveref').Count -eq $expectedWarnings) 'Incorrect number of missing cleveref warnings'
  if ($hasCleveref) {
   $ordinary = if ($mode -eq 'item-nosort') { 'Ordinary: (b) and (a).' } else { 'Ordinary: (a) and (b).' }
   Assert-True ($pdfText.Contains($ordinary)) 'Ordinary cleveref formatting or sorting changed'
   $flag = if ($mode -eq 'item-nosort') { 'OFF' } else { 'ON' }
   Assert-True ($log.Contains("ITEM-SORT-$flag") -and $log.Contains("ITEM-COMPRESS-$flag")) 'Cleveref options changed'
  }
  $aux = Get-Content -LiteralPath "$mode.aux" -Raw
  Assert-True ($aux.Contains('\backlinkAuxRecord{lem:target}{thm:source}')) 'Theorem backlink was not recorded'
  if ($hasHyperref) {
   # The fixture disables PDF compression so link annotations can be checked.
   $pdf = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes((Join-Path $testRoot "$mode.pdf")))
   $links = @([regex]::Matches($pdf,'(?s)/Subtype /Link.*?endobj') | ForEach-Object Value)
   $expectedTheoremLinks = if ($hasCleveref) { 6 } else { 4 }
   $expectedItemLinks = if ($hasCleveref) { 2 } else { 0 }
   Assert-True (@($links | Where-Object { $_ -match '/D \(thmcounter\.1\.1\)' }).Count -eq $expectedTheoremLinks) 'Expected one theorem link per unstarred item reference'
   Assert-True (@($links | Where-Object { $_ -match '/D \(Item\.' }).Count -eq $expectedItemLinks) 'Item references created nested or starred hyperlinks'
  }
  Write-Output "PASS $mode"
 }
 # Activation must not configure filters, and false must not load the backend.
 foreach ($activation in @('package-empty','package-false','notes-empty','notes-false','preloaded-settings')) {
  $enabled = -not $activation.EndsWith('-false')
  $option = if ($enabled) { 'backlinks' } else { 'backlinks=false' }
  $header = if ($activation.StartsWith('notes-')) { "\documentclass[$option]{thw-notes}" } else { "\documentclass{article}`n\usepackage[$option]{thw-theorems}" }
  if ($activation -eq 'preloaded-settings') {
   $header = "\documentclass{article}`n\usepackage[backlinks-for={theorem},backlinks-from={lemma}]{thw-backlinks}`n\usepackage[backlinks]{thw-theorems}"
  }
  $check = if ($enabled) { '\@ifpackageloaded{thw-backlinks}{}{\errmessage{Backend not loaded}}' } else { '\@ifpackageloaded{thw-backlinks}{\errmessage{Backend unexpectedly loaded}}{}' }
  $filterCheck = ''
  if ($enabled) {
   $filterCheck = if ($activation -eq 'preloaded-settings') {
    '\ExplSyntaxOn\clist_if_in:NnF\g_thwbl_for_clist{theorem}{\errmessage{Targets reset}}\clist_if_in:NnF\g_thwbl_from_clist{lemma}{\errmessage{Sources reset}}\ExplSyntaxOff'
   } else {
    '\ExplSyntaxOn\clist_if_empty:NF\g_thwbl_for_clist{\errmessage{Targets not empty}}\clist_if_empty:NF\g_thwbl_from_clist{\errmessage{Sources not empty}}\ExplSyntaxOff'
   }
  }
  Set-Content -LiteralPath "$activation.tex" -Value ($header + "`n\makeatletter\AtBeginDocument{$check}\makeatother`n" + $filterCheck + "`n\begin{document}Activation test.\end{document}") -Encoding UTF8
  Invoke-Compile $activation
  Write-Output "PASS $activation"
 }
 Write-Output "All integration tests passed. Generated files: $testRoot"
}
finally { Pop-Location }

