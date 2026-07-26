-- =====================================================================
-- Loan Approval Intelligence — SQL Analysis Layer
-- =====================================================================
-- Project    : Evidence-Driven Decision Intelligence System (Capstone 4)
-- File       : sql/loan_analysis.sql
-- Author     : Manish Kumar
-- Created    : 2026-07-16
-- Milestone  : M1 — SQL Analysis
-- Engine     : MySQL 8.x  (MySQL Workbench)
-- Database   : evidence_driven_decision_system
-- Table      : loan_data   (one row per loan application)
--
-- Purpose
--   Answer the business questions that frame the modeling problem BEFORE
--   any Python/EDA work. These queries establish the ground-truth
--   distributions (approval rate, income patterns, regional mix) that the
--   later EDA and ML feature set are expected to reproduce and explain.
--
-- Framing note
--   The target column Loan_Status is an APPROVAL decision (Y/N), not an
--   observed repayment/default outcome. Everything below describes who
--   gets approved, not who ultimately repays.
--
-- Reference schema (as imported from the Kaggle "Loan Prediction" CSV;
-- shown for documentation — the table already exists in MySQL):
--   Loan_ID           VARCHAR   Gender            VARCHAR
--   Married           VARCHAR   Dependents        VARCHAR
--   Education         VARCHAR   Self_Employed     VARCHAR
--   ApplicantIncome   INT       CoapplicantIncome DECIMAL
--   LoanAmount        DECIMAL   Loan_Amount_Term  DECIMAL
--   Credit_History    DECIMAL   Property_Area     VARCHAR
--   Loan_Status       VARCHAR   (target: 'Y' = approved, 'N' = not)
--
-- Note: missing values may be stored as NULL (Workbench Import Wizard) or
-- as empty strings (LOAD DATA). The sanity check below accounts for both
-- on text columns and uses IS NULL on numeric columns.
-- =====================================================================

USE evidence_driven_decision_system;


-- =====================================================================
-- Section 0 — Data Sanity Check  (verification before analysis)
-- Not required by the brief, but a low-cost safeguard: confirms the
-- table loaded and quantifies the gaps the cleaning step must handle.
-- =====================================================================

-- 0.1  Total number of loan applications loaded (expected: 614).
SELECT COUNT(*) AS total_applications
FROM loan_data;

-- 0.2  Missing-value audit for the columns known to have gaps.
SELECT
    SUM(CASE WHEN Credit_History IS NULL THEN 1 ELSE 0 END) AS missing_credit_history,
    SUM(CASE WHEN LoanAmount IS NULL THEN 1 ELSE 0 END)     AS missing_loan_amount,
    SUM(CASE WHEN Gender IS NULL OR Gender = '' THEN 1 ELSE 0 END) AS missing_gender
FROM loan_data;


-- =====================================================================
-- Section 1 — Approval outcome by education level
-- Business question: Does education level relate to how applications
-- split between approved and not-approved?
-- Feeds: EDA countplot of Loan_Status; a candidate categorical feature.
-- =====================================================================
SELECT
    Education,
    Loan_Status,
    COUNT(*) AS application_count
FROM loan_data
GROUP BY Education, Loan_Status
ORDER BY Education, Loan_Status;


-- =====================================================================
-- Section 2 — Average applicant income by approval outcome
-- Business question: Do approved applicants earn more on average than
-- rejected ones? Sets a prior for whether income is a useful signal.
-- Feeds: EDA boxplot of ApplicantIncome by Loan_Status.
-- =====================================================================
SELECT
    Loan_Status,
    COUNT(*)                       AS application_count,
    ROUND(AVG(ApplicantIncome), 2) AS avg_applicant_income
FROM loan_data
GROUP BY Loan_Status
ORDER BY Loan_Status;


-- =====================================================================
-- Section 3 — Application volume by property area
-- Business question: Where do applications come from? Confirms the
-- regional mix (Urban / Semiurban / Rural) and volume per area.
-- Feeds: EDA barplot of approval rate by Property_Area.
-- =====================================================================
SELECT
    Property_Area,
    COUNT(*) AS application_count
FROM loan_data
GROUP BY Property_Area
ORDER BY application_count DESC;


-- =====================================================================
-- Section 4 — Approval rate by credit history
-- Business question: How strongly does meeting the credit guideline
-- (Credit_History = 1) drive approval? Expected to be the dominant signal.
-- A separate NULL group may appear for applicants with no recorded
-- credit history — that is informative and intentionally left visible.
-- approval_rate = share of applications approved, in [0, 1].
-- Feeds: the project's headline business insight and the ML baseline.
-- =====================================================================
SELECT
    Credit_History,
    COUNT(*)                                                   AS total_applications,
    SUM(CASE WHEN Loan_Status = 'Y' THEN 1 ELSE 0 END)         AS approved,
    ROUND(AVG(CASE WHEN Loan_Status = 'Y' THEN 1.0 ELSE 0 END), 4) AS approval_rate
FROM loan_data
GROUP BY Credit_History
ORDER BY Credit_History;


-- =====================================================================
-- Section 5 — Applicants earning above the overall average  (SUBQUERY)
-- Business question: Who are the higher-than-average earners, and are
-- they actually being approved? Uses a scalar subquery to compare each
-- applicant against the dataset-wide mean income.
-- Satisfies the brief's required subquery question.
-- =====================================================================
SELECT
    Loan_ID,
    ApplicantIncome,
    Loan_Status
FROM loan_data
WHERE ApplicantIncome > (SELECT AVG(ApplicantIncome) FROM loan_data)
ORDER BY ApplicantIncome DESC;

-- =====================================================================
-- End of SQL Analysis Layer
-- =====================================================================