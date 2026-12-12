[CmdletBinding()]
param([string]$Server = '.\SQLEXPRESS', [string]$Database = 'Northwind')

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Data, System.Drawing, System.Windows.Forms
[System.Windows.Forms.Application]::EnableVisualStyles()
$cs = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
$cs['Data Source'] = $Server
$cs['Initial Catalog'] = $Database
$cs['Integrated Security'] = $true
$cs['Encrypt'] = $false
$cn = New-Object System.Data.SqlClient.SqlConnection($cs.ConnectionString)
$cn.Open()

function Invoke-Query([string]$Sql) {
    $cmd = $cn.CreateCommand()
    $cmd.CommandText = $Sql
    $cmd.CommandTimeout = 60
    $adapter = New-Object System.Data.SqlClient.SqlDataAdapter($cmd)
    $data = New-Object System.Data.DataSet
    try {
        [void]$adapter.Fill($data)
        $results = @()
        foreach ($table in $data.Tables) {
            $results += [pscustomobject]@{ Table = $table.Copy() }
        }
        return $results
    }
    finally { $adapter.Dispose(); $cmd.Dispose(); $data.Dispose() }
}
function Invoke-CommandText([string]$Sql) {
    $cmd = $cn.CreateCommand()
    $cmd.CommandText = $Sql
    try { [void]$cmd.ExecuteNonQuery() } finally { $cmd.Dispose() }
}
function Add-ResultTab($Table, [string]$Caption) {
    $page = New-Object System.Windows.Forms.TabPage
    $page.Text = $Caption
    $view = New-Object System.Windows.Forms.TextBox
    $view.Dock = 'Fill'; $view.ReadOnly = $true; $view.Multiline = $true
    $view.ScrollBars = 'Both'; $view.WordWrap = $false
    $view.Font = New-Object System.Drawing.Font('Consolas', 13)
    $view.BackColor = [System.Drawing.Color]::White
    $lines = @()
    if ($Table.Columns.Count -gt 0) {
        $lines += (($Table.Columns | ForEach-Object { $_.ColumnName }) -join ' | ')
        $lines += (('-' * 72))
        foreach ($row in $Table.Rows) {
            $values = @()
            foreach ($column in $Table.Columns) { $values += [string]$row[$column.ColumnName] }
            $lines += ($values -join ' | ')
        }
    }
    if ($Table.Rows.Count -eq 0) { $lines += 'Запит виконано; рядків не повернуто.' }
    $view.Text = $lines -join "`r`n"
    $view.SelectionStart = 0; $view.SelectionLength = 0
    $page.Controls.Add($view)
    [void]$tabs.TabPages.Add($page)
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'PR2.1(3) Northwind SQL Server'
$form.WindowState = 'Normal'; $form.Size = New-Object System.Drawing.Size(1600,950); $form.MinimumSize = New-Object System.Drawing.Size(1400,850)
$form.StartPosition = 'CenterScreen'; $form.BackColor = [System.Drawing.Color]::White
$layout = New-Object System.Windows.Forms.TableLayoutPanel
$layout.Dock = 'Fill'; $layout.RowCount = 4; $layout.ColumnCount = 1
$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,88))) | Out-Null
$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,48))) | Out-Null
$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent,100))) | Out-Null
$layout.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute,34))) | Out-Null
$header = New-Object System.Windows.Forms.Label
$header.Text = "Практична робота №2.1(3) — Northwind, варіант 5`r`nMicrosoft SQL Server 2022 Express | $Server | $Database"
$header.Dock = 'Fill'; $header.Padding = New-Object System.Windows.Forms.Padding(24,14,0,0)
$header.Font = New-Object System.Drawing.Font('Segoe UI',16,[System.Drawing.FontStyle]::Bold)
$step = New-Object System.Windows.Forms.Label
$step.Dock = 'Fill'; $step.Padding = New-Object System.Windows.Forms.Padding(24,10,0,0)
$step.Font = New-Object System.Drawing.Font('Segoe UI',14,[System.Drawing.FontStyle]::Bold)
$split = New-Object System.Windows.Forms.SplitContainer
$split.Dock = 'Fill'; $split.Orientation = 'Vertical'; $split.SplitterDistance = 150
$codeHeader = New-Object System.Windows.Forms.Label
$codeHeader.Text='T-SQL'; $codeHeader.Dock='Top'; $codeHeader.Height=30
$codeHeader.Padding=New-Object System.Windows.Forms.Padding(18,5,0,0)
$codeBox=New-Object System.Windows.Forms.TextBox
$codeBox.Dock='Fill'; $codeBox.Multiline=$true; $codeBox.ReadOnly=$true
$codeBox.ScrollBars='Vertical'; $codeBox.WordWrap=$true
$codeBox.Font=New-Object System.Drawing.Font('Consolas',12)
$split.Panel1.Controls.Add($codeBox); $split.Panel1.Controls.Add($codeHeader)
$resultHeader=New-Object System.Windows.Forms.Label
$resultHeader.Text='Результат SQL Server'; $resultHeader.Dock='Top'; $resultHeader.Height=30
$resultHeader.Padding=New-Object System.Windows.Forms.Padding(18,5,0,0)
$tabs=New-Object System.Windows.Forms.TabControl
$tabs.Dock='Fill'; $tabs.Font=New-Object System.Drawing.Font('Segoe UI',10)
$split.Panel2.Controls.Add($tabs); $split.Panel2.Controls.Add($resultHeader)
$status=New-Object System.Windows.Forms.Label
$status.Text='Запити виконуються безпосередньо на підключеному сервері.'
$status.Dock='Fill'; $status.Padding=New-Object System.Windows.Forms.Padding(24,7,0,0)
$layout.Controls.Add($header,0,0); $layout.Controls.Add($step,0,1)
$layout.Controls.Add($split,0,2); $layout.Controls.Add($status,0,3)
$form.Controls.Add($layout)

$stages = @(
    [pscustomobject]@{Title='1. Транзакція та COMMIT'; Code="SET TRANSACTION ISOLATION LEVEL READ COMMITTED;`nBEGIN TRANSACTION;`nUPDATE dbo.Suppliers`nSET Phone = N'(206) 555-0199'`nWHERE SupplierID = 1;`nCOMMIT TRANSACTION;`nSELECT SupplierID, CompanyName, Phone`nFROM dbo.Suppliers WHERE SupplierID = 1;"; Action={Invoke-Query @"
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
BEGIN TRANSACTION;
UPDATE dbo.Suppliers SET Phone=N'(206) 555-0199' WHERE SupplierID=1;
SELECT N'У транзакції' AS Стан, SupplierID, CompanyName, Phone FROM dbo.Suppliers WHERE SupplierID=1;
COMMIT TRANSACTION;
SELECT N'Після COMMIT' AS Стан, SupplierID, CompanyName, Phone FROM dbo.Suppliers WHERE SupplierID=1;
"@}},
    [pscustomobject]@{Title='2. Процедура та контроль помилки'; Code="EXEC dbo.usp_AddCustomer`n    @CustomerID = N'BAD',`n    @CompanyName = N'Invalid test';`n`n-- Очікувана помилка: CustomerID має містити п’ять символів."; Action={Invoke-Query @"
BEGIN TRY
 EXEC dbo.usp_AddCustomer @CustomerID=N'BAD', @CompanyName=N'Invalid test';
 SELECT 0 AS ErrorNumber, N'Помилку не отримано' AS ValidationMessage;
END TRY
BEGIN CATCH
 SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ValidationMessage;
END CATCH;
"@}},
    [pscustomobject]@{Title='3. Тригер і журналювання'; Code="BEGIN TRANSACTION;`nEXEC dbo.usp_AddCustomer @CustomerID=N'ZC005',`n     @CompanyName=N'Test Customer 05';`nSELECT CustomerID, CompanyName`nFROM dbo.Customers WHERE CustomerID=N'ZC005';`nSELECT CustomerID, CompanyName, LoggedAt`nFROM dbo.CustomersLog WHERE CustomerID=N'ZC005';`nROLLBACK TRANSACTION;`n-- Перевірка відсутності тестового запису"; Action={
        $first=@(Invoke-Query @"
BEGIN TRANSACTION;
EXEC dbo.usp_AddCustomer @CustomerID=N'ZC005', @CompanyName=N'Test Customer 05', @ContactName=N'Mykola Hretsa', @City=N'Kyiv', @Country=N'Ukraine';
SELECT CustomerID, CompanyName, ContactName FROM dbo.Customers WHERE CustomerID=N'ZC005';
SELECT CustomerID, CompanyName, ContactName, LoggedAt FROM dbo.CustomersLog WHERE CustomerID=N'ZC005';
ROLLBACK TRANSACTION;
"@)
        $last=@(Invoke-Query "SELECT CONVERT(bit,CASE WHEN EXISTS(SELECT 1 FROM dbo.Customers WHERE CustomerID=N'ZC005') THEN 1 ELSE 0 END) AS TestCustomerRemains, CONVERT(bit,CASE WHEN EXISTS(SELECT 1 FROM dbo.CustomersLog WHERE CustomerID=N'ZC005') THEN 1 ELSE 0 END) AS LogEntryRemains;")
        $first + $last
    }},
    [pscustomobject]@{Title='4. Подання на основі запиту 5'; Code="SELECT ProductID, ProductName, Supplier, TotalOrdered`nFROM dbo.vw_Task5ProductQuantityUnder200`nORDER BY ProductID;"; Action={Invoke-Query 'SELECT ProductID, ProductName, Supplier, TotalOrdered FROM dbo.vw_Task5ProductQuantityUnder200 ORDER BY ProductID;'}},
    [pscustomobject]@{Title='5. Користувач і дозволи'; Code="CREATE USER [GretsaMykolaTCR31] WITHOUT LOGIN;`nGRANT CREATE TABLE TO [GretsaMykolaTCR31];`nGRANT SELECT, INSERT, UPDATE, DELETE`n  ON SCHEMA::dbo TO [GretsaMykolaTCR31];`nEXECUTE AS USER=N'GretsaMykolaTCR31';`nSELECT USER_NAME(), HAS_PERMS_BY_NAME(...);`nREVERT;`nREVOKE CREATE TABLE FROM [GretsaMykolaTCR31];`n-- Повторна перевірка та DROP USER"; Action={
        Invoke-CommandText "IF USER_ID(N'GretsaMykolaTCR31') IS NOT NULL DROP USER [GretsaMykolaTCR31]; CREATE USER [GretsaMykolaTCR31] WITHOUT LOGIN; GRANT CREATE TABLE TO [GretsaMykolaTCR31]; GRANT SELECT,INSERT,UPDATE,DELETE ON SCHEMA::dbo TO [GretsaMykolaTCR31];"
        $before=@(Invoke-Query "EXECUTE AS USER=N'GretsaMykolaTCR31'; SELECT USER_NAME() AS CurrentUser, HAS_PERMS_BY_NAME(DB_NAME(),N'DATABASE',N'CREATE TABLE') AS CanCreateTable, HAS_PERMS_BY_NAME(N'dbo.Customers',N'OBJECT',N'SELECT') AS CanSelect, HAS_PERMS_BY_NAME(N'dbo.Customers',N'OBJECT',N'INSERT') AS CanInsert, HAS_PERMS_BY_NAME(N'dbo.Customers',N'OBJECT',N'UPDATE') AS CanUpdate, HAS_PERMS_BY_NAME(N'dbo.Customers',N'OBJECT',N'DELETE') AS CanDelete; REVERT;")
        Invoke-CommandText 'REVOKE CREATE TABLE FROM [GretsaMykolaTCR31];'
        $after=@(Invoke-Query "EXECUTE AS USER=N'GretsaMykolaTCR31'; SELECT USER_NAME() AS CurrentUser, HAS_PERMS_BY_NAME(DB_NAME(),N'DATABASE',N'CREATE TABLE') AS CanCreateTableAfterRevoke; REVERT;")
        Invoke-CommandText 'DROP USER [GretsaMykolaTCR31];'
        $before + $after
    }}
)

$script:stageIndex=0
$timer=New-Object System.Windows.Forms.Timer
$timer.Interval=4000
$tabTimer=New-Object System.Windows.Forms.Timer
$tabTimer.Interval=3000
$tabTimer.add_Tick({
    if($tabs.TabPages.Count -gt 1){$tabs.SelectedIndex=($tabs.SelectedIndex+1) % $tabs.TabPages.Count}
})
function Show-Stage {
    $timer.Interval=9000
    if($script:stageIndex -ge $stages.Count){
        $timer.Stop(); $tabTimer.Stop(); $step.Text='Демонстрацію завершено'
        $status.Text='Зміна телефону збережена через COMMIT; тестовий запис відкочено, користувача видалено.'
        return
    }
    $stage=$stages[$script:stageIndex]; $script:stageIndex++
    $step.Text=$stage.Title
    $codeText = ($stage.Code -replace ';', ";`n") -replace "`n", "`r`n"
    $codeBox.Text=$codeText; $tabs.TabPages.Clear()
    try {
        $tables=@(& $stage.Action)
        for($i=0;$i -lt $tables.Count;$i++){
            $caption=if($tables.Count -gt 1){'Результат '+($i+1)}else{'Результат'}
            Add-ResultTab $tables[$i].Table $caption
        }
        $tabs.SelectedIndex=0
        if($tabs.TabPages.Count -gt 1){$tabTimer.Start()}else{$tabTimer.Stop()}
        $rowSummary = @($tables | ForEach-Object { $_.Table.Rows.Count }) -join ', '
        $status.Text="Підключення активне · SQL Server повернув рядки в наборах: $rowSummary."
    } catch {
        $errorTable=New-Object System.Data.DataTable
        [void]$errorTable.Columns.Add('Помилка SQL')
        [void]$errorTable.Rows.Add($_.Exception.Message)
        Add-ResultTab $errorTable 'Помилка'
        $status.Text='Помилка під час виконання етапу.'
    }
}
$timer.add_Tick({Show-Stage})
$form.add_Shown({
    $status.Text='Northwind connected; the five checks begin shortly.'
    $split.SplitterDistance=[int]($split.Width * 0.46)
    $timer.Start()
})
$form.add_FormClosed({$timer.Stop(); $tabTimer.Stop(); if($cn.State -ne [System.Data.ConnectionState]::Closed){$cn.Close()}; $cn.Dispose()})
[System.Windows.Forms.Application]::Run($form)

