[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $Server,
    [ValidateSet('Windows', 'Sql')]
    [string] $Authentication = 'Windows',
    [string] $Database = 'Northwind',
    [string] $SqlFile,
    [ValidateRange(0, 20)]
    [int] $PauseSeconds = 0,
    [switch] $TrustServerCertificate
)

if ([string]::IsNullOrWhiteSpace($SqlFile)) {
    $SqlFile = Join-Path $PSScriptRoot 'labwork.sql'
}

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Data

$builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$builder['Data Source'] = $Server
$builder['Initial Catalog'] = $Database
$builder['Encrypt'] = $true
$builder['TrustServerCertificate'] = [bool]$TrustServerCertificate
$builder['Connect Timeout'] = 15

$plainPassword = $null
$securePassword = $null
if ($Authentication -eq 'Windows') {
    $builder['Integrated Security'] = $true
} else {
    $login = Read-Host 'Логін SQL Server'
    $securePassword = Read-Host 'Пароль SQL Server' -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
    try {
        $plainPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        $builder['User ID'] = $login
        $builder['Password'] = $plainPassword
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

if (-not (Test-Path -LiteralPath $SqlFile -PathType Leaf)) {
    throw "Файл SQL не знайдено: $SqlFile"
}
$sqlText = Get-Content -LiteralPath $SqlFile -Raw -Encoding UTF8
$batches = [regex]::Split($sqlText, '(?im)^\s*GO\s*(?:--.*)?$') |
    Where-Object { -not [string]::IsNullOrWhiteSpace($_) }

$connection = New-Object System.Data.SqlClient.SqlConnection($builder.ConnectionString)
try {
    $connection.Open()
    Write-Host "Підключено до $Server; база $Database." -ForegroundColor White
    for ($i = 0; $i -lt $batches.Count; $i++) {
        $command = $connection.CreateCommand()
        $command.CommandText = $batches[$i]
        $command.CommandTimeout = 120
        $dataSet = New-Object System.Data.DataSet
        $adapter = New-Object System.Data.SqlClient.SqlDataAdapter($command)
        try {
            [void]$adapter.Fill($dataSet)
            foreach ($table in $dataSet.Tables) {
                if ($table.Rows.Count -gt 0) {
                    Write-Host ("Пакет {0}, результат:" -f ($i + 1)) -ForegroundColor White
                    $table | Format-Table -AutoSize | Out-Host
                    if ($PauseSeconds -gt 0) { Start-Sleep -Seconds $PauseSeconds }
                }
            }
            Write-Host ("Пакет {0}: виконано." -f ($i + 1)) -ForegroundColor DarkGray
        } finally {
            $adapter.Dispose()
            $dataSet.Dispose()
            $command.Dispose()
        }
    }
    Write-Host 'Скрипт завершився без помилок SQL.' -ForegroundColor White
} finally {
    if ($connection.State -ne [System.Data.ConnectionState]::Closed) { $connection.Close() }
    $connection.Dispose()
    $builder = $null
    $plainPassword = $null
    if ($securePassword) { $securePassword.Dispose() }
}

