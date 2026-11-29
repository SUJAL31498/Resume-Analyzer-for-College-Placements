-- ============================================================
-- Sprint 6 Migration: Security, Privacy & Responsible Use
-- Run AFTER sprint5_placement_staff.sql
--
-- Covers:
--   US-17: Protect Student Resume Data
--
-- Requirements:
--   NFR-03  — Personal data handled securely and only when required
--   NFR-09  — Display only information necessary for the task
--   DR-08   — Data handling and retention follow defined privacy rules
--
-- Changes made:
--   1. resumes             — add retention_expires_at column
--   2. staff_resume_access_log — make resume_id nullable and
--                               change FK to ON DELETE SET NULL
--                               so audit logs survive resume deletion
-- ============================================================

BEGIN;

-- ============================================================
-- 1. ADD retention_expires_at TO resumes
--
-- Records when this resume becomes eligible for deletion under
-- the institution's data retention policy.
--
-- NULL means no expiry has been set yet (retention period not
-- started or not applicable).
--
-- Satisfies:
--   DR-08  — data retention follows defined privacy rules
--   US-17 AC-3 — data handling follows defined privacy rules
-- ============================================================

ALTER TABLE resumes
    ADD COLUMN IF NOT EXISTS retention_expires_at TIMESTAMPTZ;


-- ============================================================
-- 2. FIX staff_resume_access_log.resume_id
--
-- The existing FK has ON DELETE CASCADE, which means that
-- deleting a resume also silently deletes all audit log rows
-- that record staff access to that resume.
--
-- This is wrong for an audit trail: the access event happened
-- and must be preserved even if the underlying resume is later
-- deleted. Institutions need this evidence for governance and
-- compliance (DR-07, DR-08).
--
-- Fix:
--   a) Drop the NOT NULL constraint so the column can hold NULL
--      after the resume is gone.
--   b) Drop the existing CASCADE foreign key.
--   c) Re-add the foreign key with ON DELETE SET NULL — the log
--      row is kept, resume_id becomes NULL, all other columns
--      (staff_user_id, student_user_id, access_type, accessed_at)
--      remain intact.
--
-- Satisfies:
--   DR-07  — access is logged and evidence is retained
--   DR-08  — data handling follows defined privacy rules
--   US-17 AC-3 — data handling follows defined privacy rules
-- ============================================================

-- Step a: allow NULL on resume_id
ALTER TABLE staff_resume_access_log
    ALTER COLUMN resume_id DROP NOT NULL;

-- Step b: drop the existing CASCADE FK
--   PostgreSQL auto-names an unnamed FK as: <table>_<column>_fkey
ALTER TABLE staff_resume_access_log
    DROP CONSTRAINT IF EXISTS staff_resume_access_log_resume_id_fkey;

-- Step c: re-add FK with ON DELETE SET NULL
ALTER TABLE staff_resume_access_log
    ADD CONSTRAINT staff_resume_access_log_resume_id_fkey
    FOREIGN KEY (resume_id)
    REFERENCES resumes(id)
    ON DELETE SET NULL;


COMMIT;
