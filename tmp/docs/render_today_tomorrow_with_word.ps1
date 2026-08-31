$ErrorActionPreference = 'Stop'
$docxPath = (Resolve-Path -LiteralPath 'output/documents/Get-Estimates-Off-Page-SEO-Today-Report-and-Tomorrow-Tasks-2026-08-31.docx').Path
$outputDir = Join-Path (Resolve-Path -LiteralPath 'tmp/docs').Path 'today-tomorrow-final-rendered'
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
$pdfPath = Join-Path $outputDir 'Get-Estimates-Off-Page-SEO-Today-Report-and-Tomorrow-Tasks-2026-08-31.pdf'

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

Write-Output $pdfPath
