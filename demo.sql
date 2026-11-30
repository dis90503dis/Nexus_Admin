
-- =====================================================
-- 1. departments：部門資料表
-- =====================================================
CREATE TABLE departments (
    -- PK：部門唯一識別碼
    -- 使用 BIGINT，提供較大的 ID 使用範圍
    -- IDENTITY：新增資料時自動產生 ID
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- UNIQUE：部門名稱不可重複
    -- 避免建立兩個相同名稱的部門
    name VARCHAR(100) NOT NULL UNIQUE,

    -- 建立時間與最後更新時間
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- =====================================================
-- 2. users：使用者／員工資料表
-- =====================================================
CREATE TABLE users (
    -- PK：使用者唯一識別碼
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- UNIQUE：員工編號不可重複
    -- 每位員工應有自己的識別編號
    employee_no VARCHAR(30) NOT NULL UNIQUE,

    -- 員工姓名
    name VARCHAR(100) NOT NULL,

    -- UNIQUE：Email 不可重複
    -- 避免不同帳號使用相同 Email
    email VARCHAR(255) NOT NULL UNIQUE,

    -- 儲存密碼雜湊，不儲存原始密碼
    password_hash VARCHAR(255) NOT NULL,

    -- FK：所屬部門
    -- 參照 departments.id
    -- 一個部門可以有多位員工
    department_id BIGINT NOT NULL REFERENCES departments(id),

    -- FK：直屬主管
    -- 參照 users.id
    -- 因為主管本身也是 users 裡的一位員工
    -- NULL 代表沒有直屬主管，例如最高主管
    manager_id BIGINT REFERENCES users(id),

    -- CHECK：限制帳號狀態
    -- 目前只允許 active、disabled
    status VARCHAR(20) NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'disabled')),

    -- 到職日期
    hired_at DATE,

    -- 建立時間與更新時間
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- =====================================================
-- 3. attendance_records：出勤紀錄表
-- =====================================================
CREATE TABLE attendance_records (
    -- PK：每筆出勤紀錄的唯一識別碼
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- FK：這筆出勤紀錄屬於哪位員工
    -- 參照 users.id
    user_id BIGINT NOT NULL REFERENCES users(id),

    -- 出勤日期
    work_date DATE NOT NULL,

    -- 上班時間
    check_in_at TIMESTAMPTZ NOT NULL,

    -- 下班時間
    -- NULL 代表尚未打下班卡
    check_out_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- UNIQUE：複合唯一限制
    -- 同一位員工在同一天只能有一筆出勤紀錄
    UNIQUE (user_id, work_date),

    -- CHECK：下班時間不能早於上班時間
    CHECK (
        check_out_at IS NULL
        OR check_out_at >= check_in_at
    )
);


-- =====================================================
-- 4. roles：角色資料表
-- =====================================================
CREATE TABLE roles (
    -- PK：角色唯一識別碼
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- UNIQUE：角色名稱不可重複
    name VARCHAR(100) NOT NULL UNIQUE,

    -- UNIQUE：角色代碼不可重複
    -- 例如 ADMIN、MANAGER、EMPLOYEE
    -- 程式通常使用 code 判斷角色
    code VARCHAR(50) NOT NULL UNIQUE,

    -- 角色用途說明
    description TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- =====================================================
-- 5. permissions：權限資料表
-- =====================================================
CREATE TABLE permissions (
    -- PK：權限唯一識別碼
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- 權限名稱
    name VARCHAR(100) NOT NULL,

    -- UNIQUE：權限代碼不可重複
    -- 例如 USER_CREATE、USER_DELETE
    -- 程式可透過 code 判斷是否具有特定權限
    code VARCHAR(100) NOT NULL UNIQUE,

    -- 權限用途說明
    description TEXT,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

model Permission {
    id   BigInt @id @default(autoincrement())
    name String @db.VarChar(100)
    code  String @unique @db.VarChar(100)
    description String? @db.Text
    @@map("permissions")
}

-- =====================================================
-- 6. user_roles：使用者與角色關聯表
-- =====================================================
CREATE TABLE user_roles (
    -- FK：參照 users.id
    -- 表示這筆關聯屬於哪位使用者
    user_id BIGINT NOT NULL REFERENCES users(id),

    -- FK：參照 roles.id
    -- 表示這位使用者被指派哪個角色
    role_id BIGINT NOT NULL REFERENCES roles(id),

    -- 指派角色的時間
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- 複合 PK：user_id + role_id
    -- 兩個欄位組合起來才是唯一識別
    -- 避免同一位使用者重複取得相同角色
    PRIMARY KEY (user_id, role_id)
);


-- =====================================================
-- 7. role_permissions：角色與權限關聯表
-- =====================================================
CREATE TABLE role_permissions (
    -- FK：參照 roles.id
    role_id BIGINT NOT NULL REFERENCES roles(id),

    -- FK：參照 permissions.id
    permission_id BIGINT NOT NULL REFERENCES permissions(id),

    -- 指派權限的時間
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    -- 複合 PK：role_id + permission_id
    -- 避免同一個角色重複取得相同權限
    PRIMARY KEY (role_id, permission_id)
);


-- =====================================================
-- 8. refresh_sessions：登入 Session 表
-- =====================================================
CREATE TABLE refresh_sessions (
    -- PK：Session 唯一識別碼
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- FK：這個 Session 屬於哪位使用者
    user_id BIGINT NOT NULL REFERENCES users(id),

    -- UNIQUE：Refresh Token 雜湊值不可重複
    -- 不直接儲存原始 Refresh Token
    token_hash VARCHAR(255) NOT NULL UNIQUE,

    -- Token 到期時間
    expires_at TIMESTAMPTZ NOT NULL,

    -- Token 撤銷時間
    -- NULL 代表尚未撤銷
    revoked_at TIMESTAMPTZ,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- =====================================================
-- 9. audit_logs：系統操作紀錄表
-- =====================================================
CREATE TABLE audit_logs (
    -- PK：每筆操作紀錄的唯一識別碼
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- FK：執行操作的人
    -- 參照 users.id
    -- NULL 可能代表系統自動執行，或帳號已被刪除
    actor_user_id BIGINT REFERENCES users(id),

    -- 操作類型
    -- 例如 CREATE、UPDATE、DELETE、LOGIN
    action VARCHAR(100) NOT NULL,

    -- 被操作的資料類型
    -- 例如 users、departments、roles
    target_type VARCHAR(100) NOT NULL,

    -- 被操作資料的 ID
    -- 使用 VARCHAR，因為不同業務資料的 ID 格式可能不同
    target_id VARCHAR(100),

    -- JSONB：儲存額外操作細節
    -- 例如修改前後的資料內容
    details JSONB,

    -- 操作發生時間
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- 為什麼有些 FK 可以是 NULL？
-- 例如：
-- manager_id BIGINT REFERENCES users(id)
-- 因為不是每個員工都有主管，例如公司最高主管。
-- 而：user_id BIGINT NOT NULL REFERENCES users(id)
-- 出勤紀錄一定要知道是誰的紀錄，所以不能為 NULL。

-- 為什麼 user_roles 不需要自己的 id？
-- 因為：
-- PRIMARY KEY (user_id, role_id)
-- 兩個欄位組合就能唯一識別一筆資料。
-- 例如：
-- user_id	  role_id
-- 1	      1
-- 1	      2
-- 2	      1
-- 不需要額外增加一個沒有業務意義的流水號。

-- 為什麼 audit_logs 的 target_id 是 VARCHAR？
-- 因為它可能記錄不同類型的資料：
-- - users：使用者 ID
-- - departments：部門 ID
-- - roles：角色 ID
-- 目前都是 BIGINT，但使用 VARCHAR 可以讓它記錄不同格式的識別碼。不過這也代表資料庫無法直接對它建立一般 FK，這是刻意的設計取捨。

-- 為什麼不全部建立 FK？
-- 因為有些欄位本身不是資料表關聯。
-- 例如：
-- target_type VARCHAR(100)
-- target_id VARCHAR(100)
-- 它們是用來描述操作對象的通用欄位，不是固定指向某一張表。


-- 目前這份 SQL 還有兩個後續可以改善的地方：
-- - updated_at：新增時會自動設定，但更新時不會自動變更。
-- - FK 欄位：PostgreSQL 不會自動替所有 FK 建立索引，未來應依查詢需求補上索引，例如 users.department_id、attendance_records.user_id。
-- 這份可以作為 Nexus Admin 的第一版資料庫設計草稿。正式建立 Migration 前，還需要確認部門層級、出勤規則及資料刪除政策。