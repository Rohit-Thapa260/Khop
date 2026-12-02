-- v2: four roles on the user, passwords, OTP purpose, health post review fields, staff added by the in-charge.
-- Existing rows are converted, not dropped (see PROGRESS.md "v2 audit").

CREATE TYPE "UserStatus" AS ENUM ('active', 'disabled');
CREATE TYPE "OtpPurpose" AS ENUM ('register', 'reset_password');
CREATE TYPE "HealthPostType" AS ENUM ('health_post', 'phc', 'hospital', 'urban_clinic');
CREATE TYPE "StaffTitle" AS ENUM ('fchv', 'health_worker');
ALTER TYPE "HealthPostStatus" ADD VALUE 'suspended';

-- ---------- staff_memberships ----------
-- Self-join requests no longer exist: drop pending/rejected worker requests.
DELETE FROM "staff_memberships" WHERE "status"::text <> 'approved' AND "role"::text <> 'incharge';

ALTER TABLE "staff_memberships" ADD COLUMN "title" "StaffTitle";
UPDATE "staff_memberships" SET "title" = "role"::text::"StaffTitle" WHERE "role"::text IN ('fchv', 'health_worker');

CREATE TYPE "StaffRole_new" AS ENUM ('in_charge', 'worker');
ALTER TABLE "staff_memberships" ALTER COLUMN "role" DROP DEFAULT;
ALTER TABLE "staff_memberships" ALTER COLUMN "role" TYPE "StaffRole_new"
  USING (CASE WHEN "role"::text = 'incharge' THEN 'in_charge' ELSE 'worker' END)::"StaffRole_new";
ALTER TYPE "StaffRole" RENAME TO "StaffRole_old";
ALTER TYPE "StaffRole_new" RENAME TO "StaffRole";
DROP TYPE "StaffRole_old";
ALTER TABLE "staff_memberships" ALTER COLUMN "role" SET DEFAULT 'worker';

CREATE TYPE "MembershipStatus_new" AS ENUM ('active', 'disabled');
ALTER TABLE "staff_memberships" ALTER COLUMN "status" DROP DEFAULT;
ALTER TABLE "staff_memberships" ALTER COLUMN "status" TYPE "MembershipStatus_new"
  USING (CASE WHEN "status"::text = 'approved' THEN 'active' ELSE 'disabled' END)::"MembershipStatus_new";
ALTER TYPE "MembershipStatus" RENAME TO "MembershipStatus_old";
ALTER TYPE "MembershipStatus_new" RENAME TO "MembershipStatus";
DROP TYPE "MembershipStatus_old";
ALTER TABLE "staff_memberships" ALTER COLUMN "status" SET DEFAULT 'active';

ALTER TABLE "staff_memberships" DROP CONSTRAINT "staff_memberships_decided_by_id_fkey";
ALTER TABLE "staff_memberships" RENAME COLUMN "decided_by_id" TO "added_by";
ALTER TABLE "staff_memberships" DROP COLUMN "decided_at",
  ADD COLUMN "updated_at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE "staff_memberships" ADD CONSTRAINT "staff_memberships_added_by_fkey"
  FOREIGN KEY ("added_by") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- ---------- users ----------
-- Old "staff" users become in_charge or worker from their membership (USING cannot hold a subquery).
ALTER TABLE "users" ADD COLUMN "role_v2" TEXT;
UPDATE "users" u SET "role_v2" = CASE
  WHEN u."role"::text <> 'staff' THEN u."role"::text
  WHEN EXISTS (SELECT 1 FROM "staff_memberships" m WHERE m."user_id" = u."id" AND m."role" = 'in_charge') THEN 'in_charge'
  ELSE 'worker' END;
CREATE TYPE "UserRole_new" AS ENUM ('parent', 'in_charge', 'worker', 'admin');
ALTER TABLE "users" ALTER COLUMN "role" DROP DEFAULT;
ALTER TABLE "users" ALTER COLUMN "role" TYPE "UserRole_new" USING ("role_v2"::"UserRole_new");
ALTER TABLE "users" DROP COLUMN "role_v2";
ALTER TYPE "UserRole" RENAME TO "UserRole_old";
ALTER TYPE "UserRole_new" RENAME TO "UserRole";
DROP TYPE "UserRole_old";
ALTER TABLE "users" ALTER COLUMN "role" SET DEFAULT 'parent';

ALTER TABLE "users" ADD COLUMN "email" TEXT,
  ADD COLUMN "failed_login_count" INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN "locked_until" TIMESTAMP(3),
  ADD COLUMN "must_change_password" BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN "password_hash" TEXT,
  ADD COLUMN "phone_verified_at" TIMESTAMP(3),
  ADD COLUMN "preferred_health_post_id" UUID,
  ADD COLUMN "relationship" TEXT,
  ADD COLUMN "status" "UserStatus" NOT NULL DEFAULT 'active';
CREATE UNIQUE INDEX "users_email_key" ON "users"("email");

-- ---------- health_posts ----------
ALTER TABLE "health_posts" ADD COLUMN "type" "HealthPostType" NOT NULL DEFAULT 'health_post';
UPDATE "health_posts" SET "type" = (CASE
  WHEN "post_type" ILIKE '%hospital%' THEN 'hospital'
  WHEN "post_type" ILIKE '%urban%' THEN 'urban_clinic'
  WHEN "post_type" ILIKE '%primary%' OR "post_type" ILIKE 'phc%' THEN 'phc'
  ELSE 'health_post' END)::"HealthPostType";
DROP INDEX "health_posts_join_code_key";
ALTER TABLE "health_posts" DROP COLUMN "join_code",
  DROP COLUMN "post_type",
  ADD COLUMN "address" TEXT,
  ADD COLUMN "approved_by" UUID,
  ADD COLUMN "suspended_at" TIMESTAMP(3);

-- ---------- otp_codes ----------
ALTER TABLE "otp_codes" ADD COLUMN "purpose" "OtpPurpose" NOT NULL DEFAULT 'register';

-- ---------- foreign keys ----------
ALTER TABLE "users" ADD CONSTRAINT "users_preferred_health_post_id_fkey" FOREIGN KEY ("preferred_health_post_id") REFERENCES "health_posts"("id") ON DELETE SET NULL ON UPDATE CASCADE;
ALTER TABLE "health_posts" ADD CONSTRAINT "health_posts_approved_by_fkey" FOREIGN KEY ("approved_by") REFERENCES "users"("id") ON DELETE SET NULL ON UPDATE CASCADE;
