# Compile lecture-end fixtures in a fresh temporary directory.
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('thw-notes-tests-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot | Out-Null
foreach ($relativeFile in @('thw-notes\thw-notes.cls','thw-theorems\thw-theorems.sty','thw-theorems\thw-theorems-dict.sty','thw-backlinks\thw-backlinks.sty','thw-thmtoc\thw-thmtoc.sty','thw-math\thw-math.sty')) {
 Copy-Item -LiteralPath (Join-Path $projectRoot $relativeFile) -Destination $testRoot
}
$fixture = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'lectureend.tex') -Raw
function Assert-True([bool]$condition, [string]$message) {
 if (-not $condition) { throw "$message. Files: $testRoot" }
}
Push-Location $testRoot
try {
 foreach ($mode in @('article','report')) {
  $source = $fixture.Replace('% BASE', "base-class=$mode,mode=boxes")
  Set-Content -LiteralPath "$mode.tex" -Value $source -Encoding UTF8
  & pdflatex -interaction=batchmode -halt-on-error "$mode.tex" | Out-Null
  if ($LASTEXITCODE -ne 0) {
   Get-Content -LiteralPath "$mode.log" -Tail 45
   throw "Compilation failed for $mode. Files: $testRoot"
  }
  $pdfText = (& pdftotext -layout "$mode.pdf" -) -join ' '
  foreach ($date in @('11.01.2026','01.02.2026','02.02.2026','03.02.2026','05.02.2026','22.03.2026','11.05.2026','12.05.2026','13.05.2026','14.05.2026')) {
   Assert-True (([regex]::Matches($pdfText,[regex]::Escape($date))).Count -eq 1) "Missing or repeated note: $date"
  }
  foreach ($date in @('04.02.2026','25.03.2026','12.04.2026')) {
   Assert-True (-not $pdfText.Contains($date)) "Filtered note appeared: $date"
  }
  Assert-True ($pdfText -match 'End of lect\. 11') 'Incorrect English note heading'
  Assert-True ($pdfText -match 'Ende 43\. VL') 'Incorrect German note heading'
  Assert-True ($pdfText -match 'Fin du cours 44') 'Incorrect French note heading'
  & pdftotext -bbox "$mode.pdf" "$mode.html"
  [xml]$bbox = Get-Content -LiteralPath "$mode.html" -Raw
  $words = $bbox.SelectNodes('//*[local-name()="word"]')
  $marker = @($words | Where-Object InnerText -eq 'DEFAULTMARK')[0]
  $heading = @($words | Where-Object InnerText -eq 'End')[0]
  $dateWord = @($words | Where-Object InnerText -eq '11.01.2026')[0]
  Assert-True ($null -ne $marker -and $null -ne $heading -and $null -ne $dateWord) 'Missing layout markers'
  Assert-True ([double]$heading.xMin -gt [double]$marker.xMax) 'Note not in the margin'
  Assert-True ([double]$dateWord.yMin -gt [double]$heading.yMax) 'Date not on a separate line'
  $customDate = @($words | Where-Object InnerText -eq '12.05.2026')[0]
  Assert-True (([double]$customDate.yMax - [double]$customDate.yMin) -lt ([double]$dateWord.yMax - [double]$dateWord.yMin)) 'Custom font was not applied'
  Write-Output "PASS lecture ends ($mode)"
 }
 Write-Output "All tests passed. Generated files: $testRoot"
}
finally { Pop-Location }
