/*
  Практична робота 2.1(3). Northwind, варіант 5.
  Середовище: Microsoft SQL Server 2022; запускати у базі Northwind.
  Транзакція оновлення телефону постачальника завершується COMMIT; тестовий замовник і журнал відкочуються.
*/
USE Northwind;
GO

/* 1. Транзакція: змінити телефон постачальника та зберегти зміну. */
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SET XACT_ABORT ON;
DECLARE @SupplierID int = 1;
IF NOT EXISTS (SELECT 1 FROM dbo.Suppliers WHERE SupplierID = @SupplierID)
    THROW 50001, N'Постачальника SupplierID = 1 не знайдено.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE dbo.Suppliers
    SET Phone = N'(206) 555-0199'
    WHERE SupplierID = @SupplierID;

    SELECT SupplierID, CompanyName, Phone AS PhoneInsideTransaction
    FROM dbo.Suppliers
    WHERE SupplierID = @SupplierID;

    COMMIT TRANSACTION;

    SELECT SupplierID, CompanyName, Phone AS PhoneAfterCommit
    FROM dbo.Suppliers
    WHERE SupplierID = @SupplierID;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

/* 2. Процедура додавання замовника з перевіркою вхідних даних. */
CREATE OR ALTER PROCEDURE dbo.usp_AddCustomer
    @CustomerID nchar(5),
    @CompanyName nvarchar(40),
    @ContactName nvarchar(30) = NULL,
    @ContactTitle nvarchar(30) = NULL,
    @Address nvarchar(60) = NULL,
    @City nvarchar(15) = NULL,
    @Region nvarchar(15) = NULL,
    @PostalCode nvarchar(10) = NULL,
    @Country nvarchar(15) = NULL,
    @Phone nvarchar(24) = NULL,
    @Fax nvarchar(24) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @CustomerID IS NULL OR LEN(LTRIM(RTRIM(@CustomerID))) <> 5
        THROW 50002, N'CustomerID має містити п’ять символів.', 1;
    IF @CompanyName IS NULL OR LEN(LTRIM(RTRIM(@CompanyName))) = 0
        THROW 50003, N'Назва компанії не може бути порожньою.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerID = @CustomerID)
        THROW 50004, N'Замовник із таким CustomerID уже існує.', 1;

    INSERT dbo.Customers
        (CustomerID, CompanyName, ContactName, ContactTitle, Address,
         City, Region, PostalCode, Country, Phone, Fax)
    VALUES
        (@CustomerID, @CompanyName, @ContactName, @ContactTitle, @Address,
         @City, @Region, @PostalCode, @Country, @Phone, @Fax);
END;
GO

/* Контроль помилки процедури: короткий CustomerID відхиляється. */
BEGIN TRY
    EXEC dbo.usp_AddCustomer @CustomerID = N'BAD', @CompanyName = N'Invalid test';
    THROW 50005, N'Очікувана перевірка CustomerID не спрацювала.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50002
        SELECT ERROR_NUMBER() AS ExpectedErrorNumber,
               ERROR_MESSAGE() AS ExpectedValidationMessage;
    ELSE
        THROW;
END CATCH;
GO

/* 3. Журнал та тригер. INSERT ... SELECT із inserted підтримує кілька рядків. */
IF OBJECT_ID(N'dbo.CustomersLog', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CustomersLog
    (
        LogID int IDENTITY(1,1) NOT NULL CONSTRAINT PK_CustomersLog PRIMARY KEY,
        CustomerID nchar(5) NOT NULL,
        CompanyName nvarchar(40) NOT NULL,
        ContactName nvarchar(30) NULL,
        LoggedAt datetime2(0) NOT NULL
            CONSTRAINT DF_CustomersLog_LoggedAt DEFAULT SYSDATETIME()
    );
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_Customers_AfterInsert
ON dbo.Customers
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.CustomersLog (CustomerID, CompanyName, ContactName)
    SELECT CustomerID, CompanyName, ContactName
    FROM inserted;
END;
GO

/* Тест процедури й тригера: рядок і запис журналу видно до ROLLBACK. */
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.usp_AddCustomer
        @CustomerID = N'ZC005',
        @CompanyName = N'Test Customer 05',
        @ContactName = N'Mykola Hretsa',
        @City = N'Kyiv',
        @Country = N'Ukraine';

    SELECT CustomerID, CompanyName, ContactName
    FROM dbo.Customers
    WHERE CustomerID = N'ZC005';

    SELECT CustomerID, CompanyName, ContactName, LoggedAt
    FROM dbo.CustomersLog
    WHERE CustomerID = N'ZC005';
    ROLLBACK TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

SELECT
    CONVERT(bit, CASE WHEN EXISTS
        (SELECT 1 FROM dbo.Customers WHERE CustomerID = N'ZC005')
        THEN 1 ELSE 0 END) AS TestCustomerRemains,
    CONVERT(bit, CASE WHEN EXISTS
        (SELECT 1 FROM dbo.CustomersLog WHERE CustomerID = N'ZC005')
        THEN 1 ELSE 0 END) AS LogEntryRemains;
GO

/* 4. Подання на основі завдання 5 з лабораторної роботи №2. */
CREATE OR ALTER VIEW dbo.vw_Task5ProductQuantityUnder200
AS
    SELECT p.ProductID,
           p.ProductName,
           s.CompanyName AS Supplier,
           SUM(od.Quantity) AS TotalOrdered
    FROM dbo.Products AS p
    INNER JOIN dbo.[Order Details] AS od ON od.ProductID = p.ProductID
    LEFT JOIN dbo.Suppliers AS s ON s.SupplierID = p.SupplierID
    GROUP BY p.ProductID, p.ProductName, s.CompanyName
    HAVING SUM(od.Quantity) < 200;
GO

SELECT ProductID, ProductName, Supplier, TotalOrdered
FROM dbo.vw_Task5ProductQuantityUnder200
ORDER BY ProductID;
GO

/* 5. Тимчасовий користувач бази: видача й перевірка дозволів, REVOKE, DROP. */
IF USER_ID(N'GretsaMykolaTCR31') IS NOT NULL
    DROP USER [GretsaMykolaTCR31];
GO
CREATE USER [GretsaMykolaTCR31] WITHOUT LOGIN;
GRANT CREATE TABLE TO [GretsaMykolaTCR31];
GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO [GretsaMykolaTCR31];
GO

EXECUTE AS USER = N'GretsaMykolaTCR31';
SELECT USER_NAME() AS CurrentUser,
       HAS_PERMS_BY_NAME(DB_NAME(), N'DATABASE', N'CREATE TABLE') AS CanCreateTable,
       HAS_PERMS_BY_NAME(N'dbo.Customers', N'OBJECT', N'SELECT') AS CanSelectCustomers,
       HAS_PERMS_BY_NAME(N'dbo.Customers', N'OBJECT', N'INSERT') AS CanInsertCustomers,
       HAS_PERMS_BY_NAME(N'dbo.Customers', N'OBJECT', N'UPDATE') AS CanUpdateCustomers,
       HAS_PERMS_BY_NAME(N'dbo.Customers', N'OBJECT', N'DELETE') AS CanDeleteCustomers;
REVERT;
GO

REVOKE CREATE TABLE FROM [GretsaMykolaTCR31];
GO
EXECUTE AS USER = N'GretsaMykolaTCR31';
SELECT USER_NAME() AS CurrentUser,
       HAS_PERMS_BY_NAME(DB_NAME(), N'DATABASE', N'CREATE TABLE') AS CanCreateTableAfterRevoke;
REVERT;
GO
DROP USER [GretsaMykolaTCR31];
GO

