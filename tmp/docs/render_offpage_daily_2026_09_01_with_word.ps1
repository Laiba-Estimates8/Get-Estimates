$ErrorActionPreference = 'Stop'
$docxPath = (Resolve-Path -LiteralPath 'output/documents/Get-Estimates-Off-Page-SEO-Daily-Report-2026-09-01.docx').Path
$outputDir = Join-Path (Resolve-Path -LiteralPath 'tmp/docs').Path 'daily-2026-09-01-rendered'
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
$pdfPath = Join-Path $outputDir 'Get-Estimates-Off-Page-SEO-Daily-Report-2026-09-01.pdf'

$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
try {
    $document = $word.Documents.Open($docxPath, $false, $true)
    try {
        $document.ExportAsFixedFormat($pdfPath, 17)
    }
    finally {
        $document.Close($false)
    }
}
finally {
    $word.Quit()
    [System.Runtime.InteropServices.Marshal]::ReleaseComObject($word) | Out-Null
}

$pdftoppm = 'C:\Users\laiba\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\poppler\Library\bin\pdftoppm.exe'
Get-ChildItem -LiteralPath $outputDir -Filter 'page-*.png' -ErrorAction SilentlyContinue | Remove-Item -Force
& $pdftoppm -png -r 150 $pdfPath (Join-Path $outputDir 'page')
Write-Output $pdfPath
