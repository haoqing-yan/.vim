param(
    [string]$InitialDirectory = (Get-Location).Path
)

Add-Type -AssemblyName System.Windows.Forms

$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
$dialog.Description = 'Select a folder to open in gVim'
$dialog.ShowNewFolderButton = $true
$dialog.SelectedPath = $InitialDirectory

try {
    $result = $dialog.ShowDialog()
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
        Write-Output $dialog.SelectedPath
    }
}
finally {
    $dialog.Dispose()
}
