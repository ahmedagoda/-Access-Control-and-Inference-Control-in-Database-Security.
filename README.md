![Database Security](https://raw.githubusercontent.com/ahmedagoda/ahmedagoda/main/05-Database-Security.png)

# SQL Server access and inference control

Can a report reveal an employee’s salary even if the reader cannot open the employee table? This lab compares explicit permissions with what a reader can infer from related results.

## Explore the script

Open [Final Task 1.sql](Final%20Task%201.sql) and follow three examples.

1. Inspect the Employees table and the permissions assigned to public_role and admin_role.
2. Compare PublicNames and PublicSalaries with the mapping in AdminMap. Check which role can see the name and salary together.
3. Compare the aggregate queries with and without one person. Consider what the difference reveals.

## Run locally

Use SQL Server Management Studio with a disposable local SQL Server instance. The script creates a database named **project**, server logins and roles. Use a clean instance, replace sample passwords locally and review each batch before execution. Run the setup first, then step through the examples individually. Some permission checks are intended to fail. Never run the lab on a shared or production server.

