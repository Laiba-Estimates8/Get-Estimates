$ErrorActionPreference = 'Stop'
$docxPath = (Resolve-Path -LiteralPath 'output/documents/Get-Estimates-Off-Page-SEO-Compressed-Day-2-2026-09-02.docx').Path
$outputDir = Join-Path (Resolve-Path -LiteralPath 'tmp/docs').Path 'offpage-compressed-day2-rendered'
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
$pdfPath = Join-Path $outputDir 'Get-Estimates-Off-Page-SEO-Compressed-Day-2-2026-09-02.pdf'
$localDocx = Join-Path $env:TEMP 'Get-Estimates-Off-Page-SEO-Compressed-Day-2-2026-09-02.docx'
$localPdf = Join-Path $env:TEMP 'Get-Estimates-Off-Page-SEO-Compressed-Day-2-2026-09-02.pdf'
Copy-Item -LiteralPath $docxPath -Destination $localDocx -Force
Write-Output 'COPY_OK'
$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
Write-Output 'WORD_OK'
try {
    $document = $word.Documents.Open($localDocx, $false, $true)
    Write-Output 'OPEN_OK'
    try {
        $document.Repaginate()
        Write-Output 'REPAGINATE_OK'
        $document.SaveAs2($localPdf, 17)
        Write-Output 'EXPORT_OK'
    }
    finally { $document.Close($false) }
}
finally {
    $word.Quit()
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($word) | Out-Null
    Remove-Item -LiteralPath $localDocx -Force -ErrorAction SilentlyContinue
}
Copy-Item -LiteralPath $localPdf -Destination $pdfPath -Force
Remove-Item -LiteralPath $localPdf -Force -ErrorAction SilentlyContinue
$pdftoppm = 'C:\Users\laiba\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\poppler\Library\bin\pdftoppm.exe'
Get-ChildItem -LiteralPath $outputDir -Filter 'page-*.png' -ErrorAction SilentlyContinue | Remove-Item -Force
& $pdftoppm -png -r 150 $pdfPath (Join-Path $outputDir 'page')
Write-Output $pdfPath
