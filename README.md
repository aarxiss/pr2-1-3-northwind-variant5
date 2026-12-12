# Практична робота № 2.1 (3) — Northwind, варіант 5

SQL-проєкт до практичної роботи №2.1(3) «Транзакції. Процедури. Тригери. Представлення даних. Робота з користувачами».

## Середовище перевірки

- Microsoft SQL Server 2022 Express, версія 16.0.1000.6;
- локальний екземпляр `SQLEXPRESS`;
- база `Northwind`;
- клієнтський запуск через Windows PowerShell 5.1.

У базі під час перевірки: 91 замовник, 29 постачальників, 77 товарів і 2155 рядків `Order Details`.

## Підготовка Northwind

Базу створено з офіційного навчального скрипту Microsoft `instnwnd.sql` із [репозиторію Microsoft SQL Server Samples](https://github.com/microsoft/sql-server-samples/blob/master/samples/databases/northwind-pubs/instnwnd.sql). Скрипт створює таблиці та демонстраційні дані; його потрібно виконати у новій базі `Northwind`.

## Запуск практичної роботи

У PowerShell із цієї папки виконайте:

```powershell
.\run_lab.ps1 -Server '.\SQLEXPRESS' -Authentication Windows -TrustServerCertificate
```

Параметр `-TrustServerCertificate` використовується для локального екземпляра Express із локальним сертифікатом. Для іншого сервера перевірте його сертифікат і передавайте цей параметр лише за потреби.

Для повільнішої демонстрації з паузами після кожної таблиці результатів:

```powershell
.\run_lab.ps1 -Server '.\SQLEXPRESS' -Authentication Windows -TrustServerCertificate -PauseSeconds 5
```

Для SQL-аутентифікації задайте `-Authentication Sql`; пароль запитується приховано й не записується у файли проєкту.

## Реалізовані пункти

1. Транзакція з рівнем `READ COMMITTED` змінює телефон постачальника `SupplierID = 1` і фіксує його через `COMMIT`.
2. Процедура `dbo.usp_AddCustomer` перевіряє п’ятисимвольний `CustomerID`, назву компанії та унікальність ID. Невалідний ID дає контрольовану помилку `50002`.
3. Тригер `dbo.trg_Customers_AfterInsert` журналює рядки з `inserted` у `dbo.CustomersLog`. Тестове додавання замовника `ZC005` і запис журналу відкочуються. Скрипт окремо перевіряє, що після `ROLLBACK` обидва записи відсутні.
4. Подання `dbo.vw_Task5ProductQuantityUnder200` відтворює завдання 5 лабораторної роботи №2: з’єднує `Products`, `Order Details` і `Suppliers`, підсумовує замовлену кількість та залишає суми менше 200.
5. Тимчасовий користувач `GretsaMykolaTCR31` без логіна отримує CRUD-дозволи й `CREATE TABLE`. Після `REVOKE CREATE TABLE` право перевіряється повторно, а користувач видаляється.

## Фактичні результати

Скрипт виконано на локальному екземплярі `SQLEXPRESS` без помилок SQL. Телефон постачальника після `COMMIT` дорівнює `(206) 555-0199`. Перевірка тестового замовника та журналу повернула `False` для обох залишкових записів. Подання повернуло п’ять рядків. CRUD- і CREATE-дозволи до відкликання мали значення `1`, а `CREATE TABLE` після `REVOKE` — `0`.

## Інтерактивна демонстрація

У Windows запустіть `demo_app.ps1` із PowerShell 5.1 у режимі STA:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File .\demo_app.ps1
```

Вікно підключається до Northwind на екземплярі SQLEXPRESS і послідовно показує T-SQL та відповіді сервера для п’яти етапів. Тестовий запис відкочується, тимчасовий користувач видаляється.


PDF-звіт, скриншоти та субтитри наведено в репозиторії. Відеозахист MP4 передається окремим файлом.
