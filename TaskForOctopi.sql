
/*Question 1: Write a stored procedure named usp_GetEmployeeActivityLog, proposed to retrieve employee activity records.
           The procedure must accommodate optional filtering parameters, specifically: Employee ID, a
           defined date range, and a maximum row limit for the result set.
*/

CREATE PROCEDURE usp_GetEmployeeActivityLog
(
    @EmployeeId NVARCHAR (50) = NULL,
    @FromDate DATETIME = NULL,
    @ToDate DATETIME = NULL,
    @TopRow INT = 50
)
AS
BEGIN
SELECT TOP(@TopRow)
    E.EmployeeId,E.FirstName,E.LastName,E.Email,A.ActivityType,A.Description,A.UpdatedOn,A.UpdatedBy
FROM Main.ActivityLog A
LEFT JOIN Main.Employee E ON A.UpdatedBy = E.Id
WHERE(@EmployeeId IS NULL OR  E.EmployeeId = @EmployeeId)
    AND(@FromDate IS NULL OR A.UpdatedOn >= @FromDate)
    AND(@ToDate IS NULL OR A.UpdatedOn < DATEADD(DAY,1,@ToDate))  --taile dupur r rater somoy purota pore means pura din count hoy

ORDER BY A.UpdatedOn DESC
END 
GO

-----EXEC THIS PROCEDURE

EXEC usp_GetEmployeeActivityLog
@EmployeeId = '12345',
@Fromdate = '2025-01-01',
 @ToDate = '2025-12-31',
 @TopRow = 40


 --drop this procedure

DROP PROCEDURE usp_GetEmployeeActivityLog




/*
Question 2: Write a stored procedure named usp_GetEmployeeSummary that furnishes employee statistical data,
         including the total number of employees, active employees, and archived employees, with optional filtering capability by account.

*/



CREATE PROCEDURE usp_GetEmployeeSummary 
    (
        @AccountId BIGINT = NULL
    )
   AS
    BEGIN
    SELECT COUNT(*) AS TOTAL_EMPLOYEE,
            SUM(CASE WHEN M.Archived = 0 THEN 1 ELSE 0 END ) AS [ACTIVE EMPLOYEE],
            SUM(CASE WHEN M.Archived = 1 THEN 1 ELSE 0 END) AS [ARCHIVED EMPLOYEE]  
    FROM Main.Employee AS M
    WHERE @AccountId IS NULL OR M.AccountId = @AccountId
    END

    GO


    ---EXEC THIS PROCEDURE

    EXEC usp_GetEmployeeSummary
       @AccountId = 1;


       --DROP THIS PROCEDURE

DROP PROCEDURE usp_GetEmployeeSummary;



/* 
Question 3: Write a stored procedure named usp_GetActivityReport that generates a report detailing activity
         counts stratified by type and action within a specified date range, with aggregation performed by activity type.

*/


CREATE PROCEDURE usp_GetActivityReport
(
   @FromDate DATETIME,@ToDate DATETIME 
)
AS
BEGIN
SELECT ActivityType,Action,COUNT(*) AS ActivityCount
FROM Main.ActivityLog
WHERE UpdatedOn BETWEEN @FromDate AND @ToDate
GROUP BY ActivityType,Action
ORDER BY ActivityType DESC
END

GO

--FOR EXECUTION

EXEC usp_GetActivityReport @FromDate = '2024-01-20',@ToDate = '2024-10-10';


---DROP THIS PROCEDURE

DROP PROCEDURE usp_GetActivityReport;


/* 
Question 4: Write a stored procedure named usp_SearchContacts designed to facilitate the search for contacts based on name or email address,
          incorporating support for pagination. The procedure should return both the search results and the total count of matching records.

*/


CREATE PROCEDURE usp_SearchContacts
(
    @Name NVARCHAR(50) = null,
    @Email NVARCHAR(50) = NULL,
    @PageNumber int = 1 ,
    @PageSize int = 10
)AS
BEGIN
SELECT COUNT(*) AS TOTAL_COUNT
FROM Main.Contact C
WHERE (@Name IS NULL OR C.Name LIKE '%' + @Name + '%') AND ( @Email IS NULL OR C.Email LIKE '%' + @Email + '%');

SELECT *
FROM Main.Contact C
WHERE (@Name IS NULL OR C.Name LIKE '%' + @Name + '%') AND ( @Email IS NULL OR C.Email LIKE '%' + @Email + '%')
ORDER BY C.Name
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;

END
GO


--EXECUTE THIS PROCEDURE

EXEC usp_SearchContacts @Email = 'name1@customer.com', @PageNumber = 6, @PageSize = 5;

--DROP THIS PROCEDURE

DROP PROCEDURE usp_SearchContacts;

/* 
Question 5: Write a stored procedure named usp_GetWorkflowParticipants that retrieves the participants associated with
          a given workflow, including their corresponding employee details, and orders the output according to the participant order.

*/

CREATE PROCEDURE usp_GetWorkflowParticipants
    @WorkflowID BIGINT 
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT 
        P.Id AS ParticipantId, P.UserId, P.Archived, P.UpdatedId, P.UpdatedOn, P.Data, P.[Order] AS ParticipantOrder,
        E.Id AS EmployeeId, E.FirstName, E.LastName, E.Email,E.PhoneNumber,E.UserType
    FROM 
        Workflow.Participant P
        LEFT JOIN Main.Employee E ON P.UserId = E.Id
        LEFT JOIN Main.Employee UpdatedByEmp ON P.UpdatedId = UpdatedByEmp.Id
    WHERE 
        P.WorkflowId = @WorkflowID
    ORDER BY 
        P.[Order] ;
END;
GO

--EXECUTE THIS PROCEDURE
EXEC usp_GetWorkflowParticipants @WorkflowID = 1;



--DROP THIS PROCEDURE

DROP PROCEDURE usp_GetWorkflowParticipants;


/* 
Question 6: Write a stored procedure named usp_GetEmployeeLoginHistory that returns the most recent login dates for employees, 
          offering options to filter the results by a date range and to restrict the output to only those employees who have not logged in recently.

*/



CREATE PROCEDURE usp_GetEmployeeLoginHistory
    @StartDate DATETIME = NULL,                
    @EndDate DATETIME = NULL,                  
    @LastLogin INT = NULL            
AS
BEGIN
    SET NOCOUNT ON;
    WITH LatestLogins AS
    (
        SELECT 
            LH.UserId,
            MAX(LH.Date) AS LastLoginDate,
            COUNT(*) AS TotalLogins
        FROM 
            Main.LoginHistory LH
        WHERE
            (@StartDate IS NULL OR LH.Date >= @StartDate)
            AND
            (@EndDate IS NULL OR LH.Date < DATEADD(DAY, 1, @EndDate))

        GROUP BY 
            LH.UserId
    )
    SELECT 
        E.Id AS Employee_Id, E.EmployeeId, E.FirstName, E.LastName, E.Email, E.PhoneNumber, E.UserType, L.LastLoginDate, L.TotalLogins,
        CASE 
            WHEN L.LastLoginDate IS NULL THEN NULL
            ELSE DATEDIFF(DAY, L.LastLoginDate, GETDATE())
        END AS DaysSinceLastLogin,
        CASE 
            WHEN L.LastLoginDate IS NULL THEN 'Never Logged In'
            WHEN DATEDIFF(DAY, L.LastLoginDate, GETDATE()) > 200 THEN 'Inactive'
            ELSE 'Active'
        END AS ActivityStatus
    FROM 
        Main.Employee E
        LEFT JOIN LatestLogins L ON E.Id = L.UserId
    WHERE 
        (@LastLogin IS NULL 
         OR L.LastLoginDate IS NULL 
         OR DATEDIFF(DAY, L.LastLoginDate, GETDATE()) >= @LastLogin)
    ORDER BY 
        CASE WHEN L.LastLoginDate IS NULL THEN 1 ELSE 0 END,
        L.LastLoginDate DESC,
        E.LastName,
        E.FirstName;
END;
GO


--EXECUTE THIS PROCEDURE
EXEC usp_GetEmployeeLoginHistory;

EXEC usp_GetEmployeeLoginHistory @LastLogin = 200;

EXEC usp_GetEmployeeLoginHistory 
    @StartDate = '2025-01-01', 
    @EndDate = '2025-12-31';

--DROP THIS PROCEDURE

DROP PROCEDURE usp_GetEmployeeLoginHistory;


/* 
Question 7: Write a stored procedure named usp_GenerateActivityDashboard that compiles a comprehensive dashboard 
           showcasing activity metrics per employee, encompassing activity counts, the timestamp of the last activity, and the distribution of activity types..

*/


cREATE PROCEDURE usp_GenerateActivityDashboard
AS
BEGIN
    SET NOCOUNT ON;
    WITH ActivityTypeCounts AS
    (
        SELECT 
            UpdatedBy,
            ActivityType,
            COUNT(*) AS TypeCount
        FROM 
            Main.ActivityLog
        GROUP BY 
            UpdatedBy,
            ActivityType
    )
    SELECT E.FirstName,E.LastName,E.Email,
        COUNT(AL.Id) AS TotalActivities,
        MAX(AL.UpdatedOn) AS LastActivityDate,
        (
            SELECT STRING_AGG(
                CAST(ActivityType AS NVARCHAR(50)) + ' (' + CAST(TypeCount AS NVARCHAR(10)) + ')', 
                ', '
            ) WITHIN GROUP (ORDER BY TypeCount DESC)
            FROM ActivityTypeCounts AT
            WHERE AT.UpdatedBy = E.Id
        ) AS ActivityTypeDistribution
    FROM 
        Main.Employee E
        INNER JOIN Main.ActivityLog AL ON E.Id = AL.UpdatedBy
    WHERE 
        E.Archived = 0
    GROUP BY 
        E.Id,
        E.EmployeeId,
        E.FirstName,
        E.LastName,
        E.Email
    ORDER BY 
        TotalActivities DESC;
END;
GO





--EXECUTE THIS PROCEDURE
EXEC usp_GenerateActivityDashboard



--DROP THIS PROCEDURE

DROP PROCEDURE usp_GenerateActivityDashboard;




---------------------------------------------------------
