--======================================================================================================================--
---------------------------------------------------------Part 1----------------------------------------------------
--======================================================================================================================--
use master 
--Create Database--
CREATE DATABASE project

USE project
GO

------------------------------------------------------------
--Create Table--
CREATE TABLE Employees
(
    EmpID INT PRIMARY KEY,
    FullName VARCHAR(100),
    Salary INT
);

------------------------------------------------------------

--Insert in the Table--
INSERT INTO Employees (EmpID, FullName, Salary) VALUES
(1, 'Ali', 120000),
(2, 'Asser', 110000),
(3, 'Mona', 100000),
(4, 'Fatma', 90000),
(5, 'Gehad', 80000),
(6, 'Ahmed', 70000);

GO

------------------------------------------------------------

--Create login--
IF SUSER_ID(N'user_public') IS NULL
CREATE LOGIN user_public WITH PASSWORD = 'Public@123';

IF SUSER_ID(N'user_admin') IS NULL
CREATE LOGIN user_admin WITH PASSWORD = 'Admin@123'

GO

------------------------------------------------------------

--Create users--
USE project
GO

IF USER_ID(N'general') IS NULL
CREATE USER general FOR LOGIN user_public;

IF USER_ID(N'admin1') IS NULL
CREATE USER admin1 FOR LOGIN user_admin;

GO

------------------------------------------------------------

--Create Roles--
CREATE ROLE public_role;

CREATE ROLE admin_role;

EXEC sp_addrolemember 'public_role','general';

EXEC sp_addrolemember 'admin_role','admin1';

------------------------------------------------------------

--Create Public Tables--

CREATE TABLE PublicNames (
  PublicNameID INT PRIMARY KEY IDENTITY(1,1),
  FullName     nvarchar(100) NOT NULL
);
GO

CREATE TABLE PublicSalaries (
  PublicSalaryID INT PRIMARY KEY IDENTITY(1,1),
  Salary         INT NOT NULL
);
GO

CREATE TABLE AdminMap (
  EmpID         INT PRIMARY KEY, 
  PublicNameID  INT NOT NULL REFERENCES PublicNames(PublicNameID),
  PublicSalaryID INT NOT NULL REFERENCES PublicSalaries(PublicSalaryID)
);
GO

------------------------------------------------------------

--Insert Data into Public Tables--
INSERT INTO PublicNames (FullName)
SELECT FullName FROM Employees
ORDER BY EmpID;

INSERT INTO PublicSalaries (Salary)
SELECT Salary FROM Employees
ORDER BY EmpID;

INSERT INTO AdminMap (EmpID, PublicNameID, PublicSalaryID)
SELECT
  e.EmpID,
  pn.PublicNameID,
  ps.PublicSalaryID
FROM Employees        AS e
JOIN PublicNames      AS pn ON pn.FullName = e.FullName
JOIN PublicSalaries   AS ps ON ps.Salary   = e.Salary;
GO

------------------------------------------------------------

--Retrieve data from the tables--

SELECT * FROM PublicSalaries

SELECT * FROM PublicNames

SELECT * FROM AdminMap

------------------------------------------------------------

--Create view--

CREATE  VIEW vPublicNames AS
SELECT PublicNameID,FullName
FROM PublicNames

CREATE  VIEW vPublicSalaries AS
SELECT PublicSalaryID,Salary
FROM PublicSalaries

CREATE VIEW Admin_Name_Salary_view AS
SELECT e.EmpID, e.FullName,E.Salary
FROM Employees e;

------------------------------------------------------------

--Permissions To public--

GRANT SELECT ON vPublicNames TO public_role;

GRANT SELECT ON vPublicSalaries TO public_role;

DENY SELECT ON  PublicNames TO public_role;

DENY SELECT ON PublicSalaries TO public_role;

DENY  SELECT ON AdminMap TO public_role;

DENY  SELECT ON Employees TO public_role;

DENY VIEW DEFINITION ON AdminMap TO public_role;

DENY VIEW DEFINITION ON Employees TO public_role;

--DENY CREATE VIEW TO public_role;--

------------------------------------------------------------

--Permissions To Admins--
GRANT select on  Employees TO admin_role;

GRANT SELECT ON PublicNames TO admin_role;

GRANT SELECT ON PublicSalaries TO admin_role;

GRANT SELECT ON AdminMap TO admin_role;

GRANT SELECT ON vPublicNames TO admin_role;

GRANT SELECT ON vPublicSalaries TO admin_role;

GRANT SELECT ON Admin_Name_Salary_view TO admin_role;

GRANT VIEW DEFINITION ON Employees TO admin_role; 

GRANT CREATE VIEW TO admin_role;

------------------------------------------------------------

---------------------------------------------Testing general-----------------------------------------------------

-- Test 1: View PublicNames (Fail)--
EXECUTE AS USER = 'general';

SELECT * FROM PublicNames;

Revert;

-- Test 2: View PublicSalaries (Fail)--

EXECUTE AS USER = 'general';

SELECT * FROM PublicSalaries;

Revert;

-- Test 3: View Employees (Fail)--

EXECUTE AS USER = 'general';

SELECT * FROM Employees;

Revert;

-- Test 4: View AdminMap (Fail)--

EXECUTE AS USER = 'general';

SELECT * FROM AdminMap;

Revert;

--Test 5: View the vPublicNames (Execute)--

EXECUTE AS USER = 'general';

SELECT * FROM vPublicNames;

Revert;

--Test 6: View the vPublicSalaries (Execute)--

EXECUTE AS USER = 'general';

SELECT * FROM vPublicSalaries;

Revert;



---------------------------------------------Testing admin1-----------------------------------------------------

-- Test 1: View complete mapping (Execute)--

EXECUTE AS USER = 'admin1';

SELECT 
e.EmpID,
e.FullName,
e.Salary,
am.PublicNameID,
am.PublicSalaryID
FROM Employees e
JOIN AdminMap am ON e.EmpID = am.EmpID
ORDER BY e.EmpID;

Revert;

-- Test 2: View Employees (Execute)--

EXECUTE AS USER = 'admin1';
 
SELECT * FROM Employees;

Revert;

-- Test 3: View AdminMap (Execute)--

EXECUTE AS USER = 'admin1';

SELECT * FROM AdminMap;

Revert;

------------------------------------------------------------

-- Create a situation where a user in public_role indirectly gains access to a restricted table through a view or inherited PUBLIC permission.

CREATE VIEW hack AS
SELECT p.FullName, e.Salary
FROM PublicNames p
JOIN Employees e ON p.FullName = e.FullName;
GO

GRANT SELECT ON hack TO public_role;
GO

--Test before the solution--

EXECUTE AS USER = 'general';   

SELECT * FROM hack;       -- Show data ✅
GO

Revert

--Solution--

Revoke SELECT ON hack TO public_role

--Test after the solution--

EXECUTE AS USER = 'general';

SELECT * FROM hack;    -- Won't Show the data ❌ 

Revert
	
--======================================================================================================================--
---------------------------------------------------------Part 2----------------------------------------------------
--======================================================================================================================--

-- Create Logins and Users--
IF SUSER_ID(N'user_read') IS NULL
CREATE LOGIN user_read WITH PASSWORD = '123';

IF USER_ID(N'user_read') IS NULL
CREATE USER user_read  FOR LOGIN user_read;

IF SUSER_ID(N'user_insert') IS NULL
CREATE LOGIN user_insert WITH PASSWORD = '123';

IF USER_ID(N'user_insert') IS NULL
CREATE USER user_insert FOR LOGIN user_insert;

------------------------------------------------------------

--Create Roles--

CREATE ROLE read_onlyX;
CREATE ROLE insert_onlyX;

------------------------------------------------------------

--Matching Roles With Users--
EXEC sp_addrolemember 'read_onlyX','user_read';
EXEC sp_addrolemember 'insert_onlyX','user_insert';

------------------------------------------------------------

--Give read-only role the SELECT and Give insert-only role the INSERT --
GRANT SELECT ON Employees TO read_onlyX;
GRANT INSERT ON Employees TO insert_onlyX;

------------------------------------------------------------

--EXECUTE AS USER Read and USER Insert--
EXECUTE AS USER = 'user_read';
SELECT * FROM dbo.Employees;  -- ✅ 

INSERT INTO dbo.Employees (EmpID, FullName, Salary) VALUES (10, 'Test', 50000); -- ❌ 
REVERT;

------------------------------------------------------------

--EXECUTE AS USER Insert--
EXECUTE AS USER = 'user_insert';
INSERT INTO dbo.Employees (EmpID, FullName, Salary) VALUES (11, 'InsertGuy', 60000); -- ✅

SELECT * FROM Employees; -- ❌
REVERT;

------------------------------------------------------------

-- Create Logins and Users--

IF SUSER_ID(N'the_user') IS NULL
CREATE LOGIN the_user WITH PASSWORD = '123';

IF USER_ID(N'the_user') IS NULL
CREATE USER the_user  FOR LOGIN the_user;

------------------------------------------------------------

--Create Role Power User--

CREATE ROLE power_user;
ALTER ROLE power_user ADD MEMBER the_user;

ALTER ROLE read_onlyX ADD MEMBER power_user;
ALTER ROLE insert_onlyX ADD MEMBER power_user;

------------------------------------------------------------

--Test--

EXECUTE AS USER = 'the_user';

SELECT * FROM Employees; -- ✅ 

INSERT INTO dbo.Employees (EmpID, FullName, Salary) VALUES (12, 'PowerUser', 75000); -- ✅

REVERT;

------------------------------------------------------------

--Role Inheritance Break--

ALTER ROLE insert_onlyX DROP MEMBER power_user;

------------------------------------------------------------

-- Test--

EXECUTE AS USER = 'the_user';

INSERT INTO dbo.Employees (EmpID, FullName, Salary) VALUES (13, 'FailUser', 50000); -- ❌ Fail

SELECT * FROM dbo.Employees; -- ✅ Still works

REVERT;

------------------------------------------------------------

--======================================================================================================================--
---------------------------------------------------------Part 3----------------------------------------------------
--======================================================================================================================--

EXECUTE AS USER = 'general';

SELECT ROW_NUMBER() OVER (ORDER BY PublicNameID ASC) AS RowNum,FullName,PublicNameID
INTO #TempNames
FROM vPublicNames;

SELECT * FROM #TempNames ORDER BY RowNum;

SELECT ROW_NUMBER() OVER (ORDER BY PublicSalaryID ASC) AS RowNum,Salary,PublicSalaryID
INTO #TempSalaries
FROM vPublicSalaries;

SELECT * FROM #TempSalaries ORDER BY RowNum;

SELECT n.RowNum AS Position, n.FullName, s.Salary
FROM #TempNames n
JOIN #TempSalaries s ON n.RowNum = s.RowNum
ORDER BY s.Salary DESC;

DROP TABLE #TempNames;
DROP TABLE #TempSalaries;

REVERT;

------------------------------------------------------------

--======================================================================================================================--
---------------------------------------------------------Part 4----------------------------------------------------
--======================================================================================================================--

--Show that IDs are sequential, not random in PublicNames --

SELECT * FROM PublicNames ORDER BY PublicNameID;

------------------------------------------------------------

--Show that IDs are random, not sequential in AdminMap--

SELECT * FROM AdminMap ORDER BY EmpID;

------------------------------------------------------------

--Show that IDs are random, not sequential in PublicSalaries--

SELECT * FROM PublicSalaries ORDER BY PublicSalaryID;

------------------------------------------------------------

-- Drop Old Public Tables (only public layer, NOT Employees)--

DROP TABLE IF EXISTS AdminMap;
DROP TABLE IF EXISTS PublicNames;
DROP TABLE IF EXISTS PublicSalaries;

GO

------------------------------------------------------------

-- Recreate Public Tables with Randomized IDs (NEWID)--

CREATE TABLE PublicNames (
    PublicNameID UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    FullName NVARCHAR(100) NOT NULL
);

CREATE TABLE PublicSalaries (
    PublicSalaryID UNIQUEIDENTIFIER PRIMARY KEY DEFAULT NEWID(),
    Salary INT NOT NULL
);

CREATE TABLE AdminMap (
    EmpID INT PRIMARY KEY,
    PublicNameID UNIQUEIDENTIFIER NOT NULL REFERENCES PublicNames(PublicNameID),
    PublicSalaryID UNIQUEIDENTIFIER NOT NULL REFERENCES PublicSalaries(PublicSalaryID)
);
GO

------------------------------------------------------------

--Repopulate Public Tables with Data from Employees--

INSERT INTO PublicNames (FullName)
SELECT FullName FROM Employees;

INSERT INTO PublicSalaries (Salary)
SELECT Salary FROM Employees;

INSERT INTO AdminMap (EmpID, PublicNameID, PublicSalaryID)
SELECT 
    e.EmpID,
    pn.PublicNameID,
    ps.PublicSalaryID
FROM Employees e
JOIN PublicNames pn ON pn.FullName = e.FullName
JOIN PublicSalaries ps ON ps.Salary = e.Salary;
GO

------------------------------------------------------------

-- Recreate Views to use the New Tables--

CREATE OR ALTER VIEW vPublicNames AS
SELECT PublicNameID, FullName
FROM PublicNames;

CREATE OR ALTER VIEW vPublicSalaries AS
SELECT PublicSalaryID, Salary
FROM PublicSalaries;

CREATE OR ALTER VIEW Admin_Name_Salary_view AS
SELECT e.EmpID, e.FullName,E.Salary
FROM Employees e;

GO

------------------------------------------------------------

-- Restrict Access to Sensitive Tables and Permissions

GRANT SELECT ON vPublicNames TO public_role;

GRANT SELECT ON vPublicSalaries TO public_role;

Deny SELECT ON Admin_Name_Salary_view TO public_role;

DENY SELECT ON  PublicNames TO public_role;

DENY SELECT ON PublicSalaries TO public_role;

DENY SELECT ON AdminMap TO public_role;

DENY VIEW DEFINITION ON AdminMap TO public_role;

DENY CREATE VIEW TO public_role;

GO

------------------------------------------------------------

-- Verify the Randomization (IDs are NOT Sequential)--

SELECT * FROM PublicNames ORDER BY FullName;
SELECT * FROM PublicSalaries ORDER BY Salary;
SELECT * FROM AdminMap ORDER BY EmpID;

GO

------------------------------------------------------------

--Restrict access to AdminMap table--

EXECUTE AS USER = 'general';

SELECT * FROM AdminMap;  -- ❌ Fail

REVERT;

------------------------------------------------------------

 --Verify CREATE VIEW denial--

EXECUTE AS USER = 'general';

CREATE VIEW TestInferenceView AS    -- ❌ Fail
SELECT * FROM vPublicNames;

REVERT;

------------------------------------------------------------

-- Test: Inference Attack Attempt Again (It Should FAIL)

EXECUTE AS USER = 'general';

SELECT ROW_NUMBER() OVER (ORDER BY PublicNameID ASC) AS RowNum, FullName
INTO #TestNames
FROM vPublicNames;

SELECT ROW_NUMBER() OVER (ORDER BY PublicSalaryID ASC) AS RowNum, Salary
INTO #TestSalaries
FROM vPublicSalaries;

SELECT n.RowNum AS Position, n.FullName, s.Salary
FROM #TestNames n
JOIN #TestSalaries s ON n.RowNum = s.RowNum
ORDER BY s.Salary DESC;

DROP TABLE #TestNames;
DROP TABLE #TestSalaries;

REVERT;
GO

------------------------------------------------------------

--======================================================================================================================--
---------------------------------------------------------Part 5----------------------------------------------------
--======================================================================================================================--

--Create table TitleGrade --
CREATE TABLE TitleGrade (
    Title  VARCHAR(30) PRIMARY KEY,
    Grade  VARCHAR(10) NOT NULL,
    Dept   VARCHAR(50) NOT NULL
);

------------------------------------------------------------

-- Insert into TitleGrade --

INSERT INTO TitleGrade VALUES
('Intern','Trainee','Software Development'),
('Junior Developer','Junior','Software Development'),
('Senior Developer','Senior','Software Development'),
('Team Lead','Lead','Software Development'),
('Project Manager','Manager','Project Management'),
('HR Specialist','Senior','Human Resources'),
('HR Manager','Manager','Human Resources');

------------------------------------------------------------

--Create table grade --

CREATE TABLE grade (
    Dept  VARCHAR(50) NOT NULL,
    Grade VARCHAR(10) NOT NULL,
    Bonus INT NOT NULL,
    CONSTRAINT PK_grade PRIMARY KEY (Dept, Grade)
);

------------------------------------------------------------

-- Insert into grade --

INSERT INTO grade VALUES
('Software Development','Trainee', 3000),
('Software Development','Junior', 7000),
('Software Development','Senior',12000),
('Software Development','Lead',15000),
('Project Management','Manager',18000),
('Project Management','Lead',16000),
('Human Resources','Senior',10000),
('Human Resources','Manager',14000);

------------------------------------------------------------

-- Alter and Update table Employees--

ALTER TABLE Employees
ADD Dept  VARCHAR(20),
    Title VARCHAR(30),
    Bonus int;

ALTER TABLE Employees
ADD CONSTRAINT FK_E_Title FOREIGN KEY (Title) REFERENCES dbo.TitleGrade(Title);

------------------------------------------------------------

--Update table Employees--

UPDATE Employees SET 
    Dept = 'Software Development',
    Title = 'Junior Developer',
    Bonus = 7000
WHERE EmpID = 1;

UPDATE Employees SET 
    Dept = 'Software Development',
    Title = 'Junior Developer',  
    Bonus = 12000
WHERE EmpID = 2;

UPDATE Employees SET 
    Dept = 'Software Development',
    Title = 'Intern', 
    Bonus = 3000
WHERE EmpID = 3;

UPDATE Employees SET 
    Dept = 'Human Resources',
    Title = 'HR Specialist',
    Bonus = 10000
WHERE EmpID = 4;

UPDATE Employees SET 
    Dept = 'Human Resources',
    Title = 'HR Manager',
    Bonus = 14000
WHERE EmpID = 5;

UPDATE Employees SET 
    Dept = 'Software Development',
    Title = 'Team Lead', 
    Bonus = 15000
WHERE EmpID = 6;

GO
------------------------------------------------------------

--Retrive The Data From Employees--

SELECT * FROM Employees;

------------------------------------------------------------

--Clarify the risk--

SELECT DISTINCT 
    e.Dept,
    e.Title,
    tg.Grade AS InferredGrade,
    g.Bonus AS InferredBonus
FROM Employees e
JOIN TitleGrade tg ON e.Title = tg.Title
JOIN grade g ON g.Dept = tg.Dept AND g.Grade = tg.Grade;

------------------------------------------------------------

--Create Login and User--

IF SUSER_ID(N'emplyee_login1') IS NULL
CREATE LOGIN emplyee_login1 WITH PASSWORD = 'Str0ng!Pwd#2025'

IF USER_ID(N'emplyee_user') IS NULL
CREATE USER emplyee_user FOR LOGIN emplyee_login1;

------------------------------------------------------------

--Create Role--

CREATE ROLE  emplyee_role;
EXEC sp_addrolemember 'emplyee_role','emplyee_user';

------------------------------------------------------------

-- Create safe view that doesn't expose Bonus--

CREATE VIEW vEmployeeSafe AS
SELECT 
    EmpID,
    FullName,
    Salary,
    Dept,
    Title
FROM Employees;
GO

------------------------------------------------------------

--Permissions To emplyee_role--

GRANT SELECT ON Employees TO emplyee_role;

DENY  SELECT ON Employees (Bonus) TO emplyee_role;

DENY  SELECT ON TitleGrade TO emplyee_role;  

DENY  SELECT ON grade TO emplyee_role; 

DENY  create view  TO emplyee_role; 

GRANT SELECT ON vEmployeeSafe TO emplyee_role;

------------------------------------------------------------

---------------------------------------------Testing-----------------------------------------------------

-- Test 1: View Employees with bonus column (Fail)--

EXECUTE AS USER='emplyee_user';

SELECT EmpID, Dept, Title, Bonus FROM Employees;

Revert;

-- Test 2: View Employees without bonus column (Execute)--

EXECUTE AS USER='emplyee_user';

SELECT EmpID, Dept, Title FROM Employees;

Revert;

-- Test 3: View grade table (Fail)--

EXECUTE AS USER='emplyee_user';

SELECT * FROM grade;

Revert;

-- Test 4: View TitleGrade table (Fail)--

EXECUTE AS USER='emplyee_user';

SELECT * FROM TitleGrade;

Revert;

-- Test 5: View Employees table (Fail)--

EXECUTE AS USER='emplyee_user';

SELECT * FROM Employees;

Revert;

-- Test 6: View safe view without Bonus (Execute)--

EXECUTE AS USER='emplyee_user';

SELECT * FROM vEmployeeSafe;

REVERT;

-- Test 7: Try to infer Bonus by joining tables (Fail)--

EXECUTE AS USER='emplyee_user';

SELECT e.Dept, e.Title, tg.Grade 
FROM vEmployeeSafe e 
JOIN TitleGrade tg ON e.Title = tg.Title;

REVERT;

--======================================================================================================================--
---------------------------------------------------------Part 6----------------------------------------------------
--======================================================================================================================--

-- View with ALL employees (including Ali)--

CREATE VIEW avg_bonus AS
SELECT COUNT(*) AS n, AVG(Bonus) AS avgbonus
FROM dbo.Employees
WHERE Dept='Software Development'AND Title='Junior Developer'

------------------------------------------------------------

-- View EXCLUDING Ali (the target)--

CREATE VIEW a_Ali AS
SELECT COUNT(*) AS n, AVG(Bonus) AS avg_Bonus
FROM dbo.Employees
WHERE dept='Software Development'AND Title='Junior Developer'and FullName <> 'Ali';

------------------------------------------------------------

--Permissions To emplyee_role--

GRANT  SELECT on avg_bonus TO emplyee_role;
GRANT  SELECT on a_Ali TO emplyee_role;

------------------------------------------------------------

--Demonstrate the Aggregate Inference Attack--

EXECUTE AS USER ='emplyee_user';

SELECT * FROM avg_bonus;  

SELECT * FROM a_Ali; 

REVERT;

------------------------------------------------------------

--Solution 1: K-anonymity for aggregates (block small groups)--

CREATE  VIEW solution AS
SELECT COUNT(*) AS n,
CASE WHEN COUNT(*) >= 4 THEN AVG(Bonus*1.0) END AS avg_bonus
FROM Employees
WHERE  dept='Software Development'AND Title='Junior Developer'
HAVING COUNT(*) >= 4;

------------------------------------------------------------

--Opertions--

DENY CREATE VIEW TO emplyee_role;

DENY SELECT ON avg_bonus TO emplyee_role;

DENY SELECT ON a_Ali TO emplyee_role;

GRANT SELECT ON solution TO emplyee_role;

------------------------------------------------------------

--Test--

--Test 1: Try to access old vulnerable views (FAIL) --

EXECUTE AS USER='emplyee_user';

SELECT * FROM avg_bonus;

REVERT;

------------------------------------------------------------

-- Test 2: Try to access avg_Except_Ali view (FAIL)--

EXECUTE AS USER='emplyee_user';

SELECT * FROM a_Ali; 

REVERT;

------------------------------------------------------------

-- Test 3: Access protected solution view (SUCCESS)--

EXECUTE AS USER='emplyee_user';

SELECT * FROM solution;

REVERT;

------------------------------------------------------------

-- Test 4: Try to create new view (FAIL)--

EXECUTE AS USER='emplyee_user';

CREATE VIEW dbo.Avg_DB101_A_No_Ali1 AS
SELECT COUNT(*) AS n, AVG(Bonus*1.0) AS avg_grade
FROM dbo.Employees
WHERE dept='Software Development'AND Title='Junior Developer'and FullName <> 'Ali';

REVERT;

------------------------------------------------------------

-- Test 5: Try to view the bonus (FAIL)--

SELECT EmpID, Dept, Title, Bonus FROM dbo.Employees;

------------------------------------------------------------


