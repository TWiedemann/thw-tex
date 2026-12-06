# Run from any directory. Generated files stay in a new temporary directory.
param([switch]$LuaLaTeX)
$ErrorActionPreference = 'Stop'
$packageRoot = Split-Path $PSScriptRoot -Parent
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('thw-backlinks-tests-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
# Keep LuaTeX's generated font cache in the temporary test directory as well.
$previousCache = $env:TEXMFCACHE
$env:TEXMFCACHE = $testRoot
Copy-Item -LiteralPath (Join-Path $packageRoot 'thw-backlinks.sty') -Destination $testRoot
$fixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'backlinks.tex') -Raw
$options = 'cleveref,backlinks-for={definition,lemma,theorem},backlinks-from={lemma,theorem},backlinks-from/definition={theorem,lemma,example},backlinks-from/lemma={}'
$expectedGroups = @('BACKLINK-GROUP:thm:a','BACKLINK-GROUP:lem:a,lem:b','BACKLINK-GROUP:ex:a','BACKLINK-GROUP:thm:a','BACKLINK-GROUP:lem:a','BACKLINK-GROUP:lem:a','BACKLINK-GROUP:lem:b')
$expectedRecords = @(
 '\backlinkAuxRecord{def:a}{lem:a}',
 '\backlinkAuxRecord{def:b}{lem:a}',
 '\backlinkAuxRecord{def:c}{lem:a}',
 '\backlinkAuxRecord{def:a}{thm:a}',
 '\backlinkAuxRecord{def:b}{thm:a}',
 '\backlinkAuxRecord{def:a}{lem:b}',
 '\backlinkAuxRecord{thm:a}{lem:b}',
 '\backlinkAuxRecord{def:a}{ex:a}'
)
function Invoke-Compile([string]$engine, [string]$name) {
 & $engine -interaction=batchmode -halt-on-error "-output-directory=$testRoot" (Join-Path $testRoot "$name.tex") | Out-Null
 if ($LASTEXITCODE -ne 0) {
  Get-Content -LiteralPath (Join-Path $testRoot "$name.log") -Tail 45
  throw "$engine failed for $name. Files: $testRoot"
 }
}
function Assert-True([bool]$condition, [string]$message) {
 if (-not $condition) { throw "$message. Files: $testRoot" }
}
function Read-Log([string]$name) {
 Get-Content -LiteralPath (Join-Path $testRoot "$name.log") -Raw
}
Push-Location $testRoot
try {
 $variants = @('pdf-hyperref-before','pdf-hyperref-after','pdf-no-hyperref')
 if ($LuaLaTeX) { $variants += 'lua-hyperref' }
 foreach ($variant in $variants) {
  $engine = if ($variant -eq 'lua-hyperref') { 'lualatex' } else { 'pdflatex' }
  $backlinks = "\usepackage[$options]{thw-backlinks}"
  $hyperref = '\usepackage{hyperref}'
  $cleveref = '\usepackage[sort]{cleveref}'
  $packages = switch ($variant) {
   'pdf-hyperref-before' { "$backlinks`n$hyperref`n$cleveref" }
   'pdf-no-hyperref' { "$backlinks`n$cleveref" }
   default { "$hyperref`n$cleveref`n$backlinks" }
  }
  $stars = if ($variant -eq 'pdf-no-hyperref') { '' } else { '\ref*{def:a}; \cref*{def:a}; \Cref*{def:a}.' }
  $source = $fixture.Replace('% LOAD-PACKAGES', $packages).Replace('% STAR-REFERENCES', $stars)
  Set-Content -LiteralPath "$variant.tex" -Value $source -Encoding UTF8
  Set-Content -LiteralPath "$variant.testtoc" -Value '\ref{def:c}' -Encoding ASCII
  Invoke-Compile $engine $variant
  Assert-True ((Read-Log $variant).Contains('Backlinks have changed')) "Missing initial rerun warning"
  Invoke-Compile $engine $variant
  Invoke-Compile $engine $variant
  $log = Read-Log $variant
  Assert-True (-not $log.Contains('Backlinks have changed')) "Unstable auxiliary data"
  Assert-True (-not $log.Contains('FAIL:')) "Conditional output failed"
  Assert-True ($log.Contains('PASS:PROOF-CONTEXT')) "Missing proof context"
  $groups = @([regex]::Matches($log, '(?m)^BACKLINK-GROUP:[^\r\n]+') | ForEach-Object Value)
  Assert-True (($groups -join '|') -ceq ($expectedGroups -join '|')) "Incorrect source grouping/order"
  $auxPath = Join-Path $testRoot "$variant.aux"
  $aux = Get-Content -LiteralPath $auxPath -Raw
  $records = @(Get-Content -LiteralPath $auxPath | Where-Object { $_.StartsWith('\backlinkAuxRecord') })
  Assert-True ($records.Count -eq $expectedRecords.Count) "Unexpected number of records"
  foreach ($record in $expectedRecords) {
   Assert-True ($records -contains $record) "Missing record $record"
  }
  $pdfText = (& pdftotext -layout "$variant.pdf" -) -join ' '
  Assert-True ($pdfText -match 'Referenced in: theorem 1; lemmas 1, 2; example 2\.') "Incorrect printed backlink list"
  Assert-True ($pdfText -match 'Normal pair: lemmas 1 and 2') "Backlink punctuation leaked into ordinary references"
  Assert-True ($pdfText -match 'Normal list: definitions 1, 2 and 3') "Backlink punctuation leaked into ordinary reference lists"
  Set-Content -LiteralPath "$variant.tex" -Value ($source.Replace('\begin{document}', '\nofiles' + [Environment]::NewLine + '\begin{document}')) -Encoding UTF8
  Invoke-Compile $engine $variant
  Assert-True ((Get-Content -LiteralPath $auxPath -Raw) -ceq $aux) "nofiles changed auxiliary data"
  Assert-True (-not (Read-Log $variant).Contains('Backlinks have changed')) "nofiles emitted rerun warning"
  $removed = $source.Replace('Example: \ref{def:a}.', 'Example without a reference.')
  Set-Content -LiteralPath "$variant.tex" -Value $removed -Encoding UTF8
  Invoke-Compile $engine $variant
  Assert-True ((Read-Log $variant).Contains('Backlinks have changed')) "Missing removal rerun warning"
  Assert-True (-not (Get-Content -LiteralPath $auxPath -Raw).Contains('\backlinkAuxRecord{def:a}{ex:a}')) "Deleted reference survived in aux"
  Invoke-Compile $engine $variant
  Assert-True (-not (Read-Log $variant).Contains('Backlinks have changed')) "Removal did not stabilize"
  $log = Read-Log $variant
  Assert-True (-not $log.Contains('BACKLINK-GROUP:ex:a')) "Deleted reference survived in output"
  Write-Output "PASS $variant"
 }
 # Commas also replace the final conjunction in longer lists, in both languages.
 Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'punctuation.tex') -Destination $testRoot
 Invoke-Compile 'pdflatex' 'punctuation'
 Invoke-Compile 'pdflatex' 'punctuation'
 $pdfText = (& pdftotext -layout 'punctuation.pdf' -) -join ' '
 Assert-True ($pdfText -match 'English backlinks: [^0-9]+1, 2, 3\.') 'Incorrect English backlink punctuation'
 Assert-True ($pdfText -match 'English references: [^0-9]+1, 2 and 3') 'Ordinary English punctuation changed'
 Assert-True ($pdfText -match 'German backlinks: [^0-9]+1, 2, 3\.') 'Incorrect German backlink punctuation'
 Assert-True ($pdfText -match 'German references: [^0-9]+1, 2 und 3') 'Ordinary German punctuation changed'
 Write-Output 'PASS punctuation'
 # Plain output follows the source registrations, not the order of reference calls.
 $plainFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'plain.tex') -Raw
 foreach ($mode in @('plain-default','plain-hyperref','plain-cleveref-loaded')) {
  $packages = switch ($mode) {
   'plain-hyperref' { '\usepackage{hyperref}' }
   'plain-cleveref-loaded' { '\usepackage{hyperref}\usepackage{cleveref}' }
   default { '' }
  }
  $option = if ($mode -eq 'plain-default') { '' } else { 'cleveref=false,' }
  $references = switch ($mode) {
   'plain-hyperref' { '\hyperref[target:a]{A}, \ref*{target:b}.' }
   'plain-cleveref-loaded' { '\cref{target:a,target:b}.' }
   default { '\ref{target:a}, \ref{target:b}.' }
  }
  $source = $plainFixture.Replace('% REFERENCE-PACKAGES',$packages).Replace('% MODE',$option).Replace('% LATER-REFERENCES',$references)
  Set-Content -LiteralPath "$mode.tex" -Value $source -Encoding UTF8
  Invoke-Compile 'pdflatex' $mode
  Invoke-Compile 'pdflatex' $mode
  $log = Read-Log $mode
  Assert-True (-not $log.Contains('Backlinks have changed')) 'Plain backlink data did not stabilize'
  Assert-True ($log.Contains('PASS:PLAIN-PRESENT') -and $log.Contains('PASS:PLAIN-EMPTY')) 'Plain conditional output failed'
  $pdfText = (& pdftotext -layout "$mode.pdf" -) -join ' '
  Assert-True ($pdfText.Contains('Plain A: 3, 4, 5.')) 'Incorrect document order or filtering'
  Assert-True ($pdfText.Contains('Plain B: 3, 4.')) 'Incorrect target-specific filtering'
  Write-Output "PASS $mode"
 }
 # A label has one canonical type, including in conflicting contexts.
 $typeFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'types.tex') -Raw
 foreach ($mode in @('types-plain','types-cleveref')) {
  $cleverPackage = if ($mode -eq 'types-cleveref') { '\usepackage[sort]{cleveref}' } else { '' }
  $cleverOption = if ($mode -eq 'types-cleveref') { 'cleveref,' } else { '' }
  $source = $typeFixture.Replace('% CLEVER-PACKAGE',$cleverPackage).Replace('% CLEVER-OPTION',$cleverOption)
  Set-Content -LiteralPath "$mode.tex" -Value $source -Encoding UTF8
  Invoke-Compile 'pdflatex' $mode
  Invoke-Compile 'pdflatex' $mode
  $log = Read-Log $mode
  $diagnostics = $log -replace '\r?\n\(thw-backlinks\)\s+', ' '
  Assert-True ($diagnostics -match "already registered as 'lemma'") 'Missing conflicting type diagnostic'
  Assert-True ($diagnostics -match "unregistered source 'source:unknown'") 'Missing unregistered source diagnostic'
  Assert-True ($log.Contains('PASS:CANONICAL-TYPE') -and -not $log.Contains('FAIL:')) 'Conflicting source type was used'
  $aux = Get-Content -LiteralPath "$mode.aux" -Raw
  $records = @([regex]::Matches($aux,'(?m)^\\backlinkAuxRecord[^\r\n]+') | ForEach-Object Value)
  $expected = @('\backlinkAuxRecord{target:a}{source:a}','\backlinkAuxRecord{target:a}{source:b}','\backlinkAuxRecord{source:a}{source:b}')
  Assert-True (($records -join '|') -ceq ($expected -join '|')) 'Incorrect record pairs'
  $pdfText = (& pdftotext -layout "$mode.pdf" -) -join ' '
  $expectedTarget = if ($mode -eq 'types-cleveref') { 'Target list: lemmas 2, 3.' } else { 'Target list: 2, 3.' }
  $expectedSource = if ($mode -eq 'types-cleveref') { 'Source list: lemma 3.' } else { 'Source list: 3.' }
  Assert-True ($pdfText.Contains($expectedTarget) -and $pdfText.Contains($expectedSource)) 'Canonical target or source type was ignored'
  $expectedCustom = if ($mode -eq 'types-cleveref') { 'Custom: lemmas 2, 3!' } else { 'Custom: 2, 3!' }
  $expectedBare = if ($mode -eq 'types-cleveref') { 'No terminator: [lemma 3]' } else { 'No terminator: [3]' }
  Assert-True ($pdfText.Contains($expectedCustom) -and $pdfText.Contains($expectedBare)) 'Custom or empty terminator failed'
  Assert-True ($pdfText.Contains('Empty: []') -and -not $pdfText.Contains('..')) 'Terminator emitted for empty list or duplicated'
  # Simulate an old auxiliary file with redundant and conflicting relation types.
  $legacy = [regex]::Replace($aux,'(\\backlinkAuxRecord\{[^{}]+\})(\{[^{}]+\})','$1{theorem}$2')
  $legacy = $legacy.Replace('\backlinkAuxRecord{target:a}{theorem}{source:a}', "\backlinkAuxRecord{target:a}{theorem}{source:a}" + [Environment]::NewLine + '\backlinkAuxRecord{target:a}{lemma}{source:a}')
  Set-Content -LiteralPath "$mode.aux" -Value $legacy -NoNewline -Encoding ASCII
  Invoke-Compile 'pdflatex' $mode
  $pdfText = (& pdftotext -layout "$mode.pdf" -) -join ' '
  Assert-True ($pdfText.Contains($expectedTarget) -and $pdfText.Contains($expectedSource)) 'Legacy auxiliary data was not converted'
  $newAux = Get-Content -LiteralPath "$mode.aux" -Raw
  Assert-True ($newAux -ceq $aux) 'Legacy auxiliary file was not rewritten as pairs'
  Write-Output "PASS $mode and legacy migration"
 }
 # A conditional branch must permit tcblower outside its own temporary group.
 Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'layout.tex') -Destination (Join-Path $testRoot 'layout.tex')
 Invoke-Compile 'pdflatex' 'layout'
 Invoke-Compile 'pdflatex' 'layout'
 Invoke-Compile 'pdflatex' 'layout'
 $layoutText = (& pdftotext -layout 'layout.pdf' -) -join ' '
 Assert-True (([regex]::Matches($layoutText, 'Referenced in: lemma 1')).Count -eq 1) "Incorrect box footzone"
 Assert-True (-not (Read-Log 'layout').Contains('Backlinks have changed')) "Unstable box data"
 Assert-True (-not (Read-Log 'layout').Contains('There were undefined references')) "Undefined box references"
 Write-Output 'PASS breakable-tcolorbox'
 # Missing source labels warn by default; both option and setup can suppress them.
 $warningFixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'unlabelled.tex') -Raw
 foreach ($mode in @('default','package-off','setup-off','toggle')) {
  $name = "warnings-$mode"
  $packageOptions = if ($mode -eq 'package-off') { '[warn-unlabelled-sources=false]' } else { '' }
  $setup = if ($mode -in @('setup-off','toggle')) { '\backlinksetup{warn-unlabelled-sources=false}' } else { '' }
  $toggle = if ($mode -eq 'toggle') { '\backlinksetup{warn-unlabelled-sources=true}\backlinksetcontext{lemma}{}\ref{target:a}' } else { '' }
  $source = $warningFixture.Replace('% PACKAGE-OPTIONS',$packageOptions).Replace('% SETUP',$setup).Replace('% TOGGLE',$toggle)
  Set-Content -LiteralPath "$name.tex" -Value $source -Encoding UTF8
  Invoke-Compile 'pdflatex' $name
  Invoke-Compile 'pdflatex' $name
  $log = Read-Log $name
  $expectedCount = switch ($mode) { 'default' { 7 } 'toggle' { 1 } default { 0 } }
  Assert-True (([regex]::Matches($log,'Cannot record backlink')).Count -eq $expectedCount) "Incorrect missing-label warning count: $mode"
  Assert-True (-not ($log -match "(?s)Cannot record backlink to 'figure:ignored'")) 'Excluded figure produced a warning'
  Assert-True (-not ($log -match "(?s)Cannot record backlink to 'target:filtered'")) 'Target-specific source filter was ignored'
  Assert-True (-not ($log -match "(?s)Cannot record backlink[^\r\n]*(?:\r?\n[^\r\n]*)?context 'exercise'")) 'Excluded source produced a warning'
  if ($mode -eq 'default') {
   Assert-True ($log -match "(?s)Cannot record backlink.*?context 'theorem' has no label") 'Missing source type in warning'
   Assert-True ($log.Contains('target:a')) 'Missing target label in warning'
   Assert-True ($log -match "Cannot record backlink to 'target:forward'") 'Forward target was not checked against stored types'
   $warningPattern = '(?m)^Package thw-backlinks Warning: Cannot record backlink[^\r\n]*(?:\r?\n[^\r\n]+)*?\r?\n\(thw-backlinks\)[ \t]+on input line ([0-9]+)\.'
   $warnings = [regex]::Matches($log,$warningPattern)
   Assert-True ($warnings.Count -eq $expectedCount) 'Missing editor-readable input line in warning'
   $sourceLines = $source -split '\r?\n'
   $firstWarningLine = [int]$warnings[0].Groups[1].Value
   Assert-True ($sourceLines[$firstWarningLine - 1].Contains('Missing source:')) 'Warning points to the wrong source line'
  }
  $records = @(Get-Content -LiteralPath "$name.aux" | Where-Object { $_.StartsWith('\backlinkAuxRecord') })
  Assert-True ($records.Count -eq 2) 'Expected the labelled link and the distinct reference in its text'
  Assert-True ($records[0] -eq '\backlinkAuxRecord{target:b}{source:valid}') 'Incorrect labelled link record'
  Assert-True ($records[1] -eq '\backlinkAuxRecord{target:a}{source:valid}') 'Incorrect reference from link text'
  $pdfText = (& pdftotext -layout "$name.pdf" -) -join ' '
  Assert-True ($pdfText.Contains('Legacy link')) 'Four-argument hyperref lost its link text'
  Assert-True (-not $log.Contains('Backlinks have changed')) 'Warning data did not stabilize'
  Write-Output "PASS $name"
 }
 Write-Output "All tests passed. Generated files: $testRoot"
}
finally {
 $env:TEXMFCACHE = $previousCache
 Pop-Location
}

