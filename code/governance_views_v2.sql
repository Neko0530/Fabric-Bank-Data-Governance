-- =====================================================
-- Data Governance layer on bank_transactions (v2 - simplified)
-- Banks lakehouse > SQL analytics endpoint
-- =====================================================

-- 1. Zones: one Data Owner + one Data Custodian each
CREATE OR ALTER VIEW dbo.vw_gov_zone AS
SELECT * FROM (VALUES
    ('West',          'Priya Sharma', 'Arjun Nair'),
    ('North',         'Vikram Rao',   'Rahul Verma'),
    ('South',         'Anita Desai',  'Karthik Reddy'),
    ('East',          'Suresh Menon', 'Deepak Pillai'),
    ('Rest of India', 'Meera Joshi',  'Sanjay Patil')
) AS z (Zone, DataOwner, DataCustodian);
GO

-- 2. Branches: one Data Steward per city
CREATE OR ALTER VIEW dbo.vw_gov_branch AS
SELECT * FROM (VALUES
    ('MUMBAI', 'West', 'Rohan Mehta'),       ('THANE', 'West', 'Pooja Nair'),
    ('NAVI MUMBAI', 'West', 'Imran Shaikh'), ('PUNE', 'West', 'Aditya Kulkarni'),
    ('AHMEDABAD', 'West', 'Hetal Shah'),     ('NEW DELHI', 'North', 'Kavya Iyer'),
    ('DELHI', 'North', 'Amit Bansal'),       ('GURGAON', 'North', 'Neha Gupta'),
    ('NOIDA', 'North', 'Rakesh Yadav'),      ('GHAZIABAD', 'North', 'Sonia Arora'),
    ('JAIPUR', 'North', 'Manish Rathore'),   ('CHANDIGARH', 'North', 'Harpreet Kaur'),
    ('BANGALORE', 'South', 'Farhan Khan'),   ('CHENNAI', 'South', 'Divya Subramanian'),
    ('HYDERABAD', 'South', 'Srinivas Rao'),  ('KOLKATA', 'East', 'Ananya Bose'),
    ('OTHER', 'Rest of India', 'Ritu Malhotra')
) AS b (Branch, Zone, DataSteward);
GO

-- 3. Hierarchy: built from views 1 and 2, so no name is typed twice
CREATE OR ALTER VIEW dbo.vw_gov_roles AS
SELECT 'Lakshmi Krishnan' AS PersonName, '1 - Chief Data Officer' AS GovRole, 1 AS RoleLevel,
       CAST(NULL AS VARCHAR(50)) AS ReportsTo, 'All Zones' AS Zone, 'Full' AS PIIAccess
UNION ALL
SELECT DataOwner, '2 - Data Owner', 2, 'Lakshmi Krishnan', Zone, 'Full' FROM dbo.vw_gov_zone
UNION ALL
SELECT b.DataSteward, '3 - Data Steward', 3, z.DataOwner, b.Zone, 'Masked'
FROM dbo.vw_gov_branch AS b JOIN dbo.vw_gov_zone AS z ON z.Zone = b.Zone
UNION ALL
SELECT DataCustodian, '4 - Data Custodian', 4, DataOwner, Zone, 'Technical only' FROM dbo.vw_gov_zone
UNION ALL
SELECT Zone + ' Analysts', '5 - Data Consumer', 5, DataOwner, Zone, 'No PII' FROM dbo.vw_gov_zone;
GO

-- 4. Governed transactions: branch via a join (no repeated city list),
--    and one data-quality rule that drives both DataIssue and Status
CREATE OR ALTER VIEW dbo.vw_gov_transactions AS
SELECT
    t.TransactionID, t.CustomerID, t.CustGender, t.CustLocation,
    COALESCE(b.Branch, 'OTHER') AS Branch,
    t.TransactionDate, t.TransactionAmountINR, t.CustAccountBalance,
    CASE WHEN t.TransactionAmountINR >= 100000 THEN 'High'
         WHEN t.TransactionAmountINR >= 10000  THEN 'Medium'
         ELSE 'Low' END AS RiskLevel,
    CASE WHEN t.CustAccountBalance IS NULL    THEN 'Unknown'
         WHEN t.CustAccountBalance >= 1000000 THEN 'HNI'
         WHEN t.CustAccountBalance >= 100000  THEN 'Affluent'
         ELSE 'Mass Retail' END AS Segment,
    CASE WHEN t.CustAccountBalance >= 1000000 THEN 'Restricted' ELSE 'Confidential' END AS Classification,
    q.DataIssue,
    CASE WHEN q.DataIssue = 'No Issue' THEN 'Compliant' ELSE 'Needs Review' END AS Status
FROM dbo.bank_transactions AS t
LEFT JOIN dbo.vw_gov_branch AS b ON b.Branch = t.CustLocation
CROSS APPLY (SELECT CASE
    WHEN t.CustomerDOB IS NULL OR t.CustomerDOB = '1/1/1800' THEN 'Invalid DOB'
    WHEN t.CustGender IS NULL         THEN 'Missing Gender'
    WHEN t.CustAccountBalance IS NULL THEN 'Missing Balance'
    WHEN t.CustLocation IS NULL       THEN 'Missing Location'
    ELSE 'No Issue' END AS DataIssue) AS q;
GO

-- 5. Quick check
SELECT Branch, Status, COUNT(*) AS Txns
FROM dbo.vw_gov_transactions
GROUP BY Branch, Status
ORDER BY Txns DESC;
