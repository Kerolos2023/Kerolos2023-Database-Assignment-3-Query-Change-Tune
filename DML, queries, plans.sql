
 --TASK 1: THE FINANCE MEETING
-- 1.1, 1.2 & 1.3

SELECT 
    Id AS InvoiceId,
    InvoiceNumber,
    StudentId, -- Or StudentName if denormalized; assuming StudentId without JOIN
    TotalAmount,
    PaidAmount,
    (TotalAmount - PaidAmount) AS RemainingAmount,
    DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME()) AS DaysLate,
    CASE 
        WHEN DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME()) > 60 
             OR (TotalAmount - PaidAmount) > 10000 THEN 'Urgent'
        WHEN DATEDIFF(DAY, DueAtUtc, SYSUTCDATETIME()) > 30 THEN 'Medium'
        ELSE 'Low'
    END AS PriorityLevel
INTO #FinanceMeetingList
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount;

SELECT 
    InvoiceNumber,
    StudentId,
    TotalAmount,
    PaidAmount,
    RemainingAmount,
    DaysLate,
    PriorityLevel
FROM #FinanceMeetingList
ORDER BY 
    CASE PriorityLevel
        WHEN 'Urgent' THEN 1
        WHEN 'Medium' THEN 2
        ELSE 3
    END ASC,
    RemainingAmount DESC;
GO