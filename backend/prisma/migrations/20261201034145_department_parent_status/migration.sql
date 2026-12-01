-- AlterTable
ALTER TABLE "attendance_records" ALTER COLUMN "updated_at" DROP DEFAULT;

-- AlterTable
ALTER TABLE "departments" ADD COLUMN     "parent_department_id" BIGINT,
ADD COLUMN     "status" VARCHAR(20) NOT NULL DEFAULT 'active',
ALTER COLUMN "updated_at" DROP DEFAULT;

-- AlterTable
ALTER TABLE "roles" ALTER COLUMN "updated_at" DROP DEFAULT;

-- AlterTable
ALTER TABLE "users" ALTER COLUMN "updated_at" DROP DEFAULT;

-- AddForeignKey
ALTER TABLE "departments" ADD CONSTRAINT "departments_parent_department_id_fkey" FOREIGN KEY ("parent_department_id") REFERENCES "departments"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddCheckConstraint (Prisma schema 無法表達，與 users.status 對齊)
ALTER TABLE "departments" ADD CONSTRAINT "departments_status_check" CHECK ("status" IN ('active', 'disabled'));
