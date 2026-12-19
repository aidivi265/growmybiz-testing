-- ==============================================================================
-- GrowMyBiz24 — Phase 1 Security & Schema Hardening Migration
-- Date: 2026-12-19
-- Safe & Idempotent (Zero Destructive Table/Row Operations)
--
-- Fixes:
--   1. Creates public.projects table (missing in live Supabase) and backfills
--      existing project_* records from public.page_content non-destructively.
--   2. Scopes all "Service role full access" RLS policies explicitly TO service_role
--      (removing unintended PUBLIC/anon access to inquiries, projects, audit logs,
--      rate limits, and CMS tables).
--   3. Excludes project_* and inquiry_backup_* keys from public page_content SELECT.
--   4. Removes direct anon INSERT policy on inquiries (all forms submit via API).
--   5. Restricts storage.objects write/delete policies on growmybizz-media to service_role.
-- ==============================================================================

-- 1. Ensure updated_at trigger function exists
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 2. Create public.projects table if missing
CREATE TABLE IF NOT EXISTS public.projects (
    id TEXT PRIMARY KEY,
    receipt_id TEXT UNIQUE NOT NULL,
    client_name TEXT NOT NULL,
    client_email TEXT NOT NULL,
    client_phone TEXT,
    company_name TEXT,
    service_title TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'under_review',
    access_token TEXT NOT NULL,
    data JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_projects_client_email ON public.projects(client_email);
CREATE INDEX IF NOT EXISTS idx_projects_status ON public.projects(status);

DO $$
BEGIN
    DROP TRIGGER IF EXISTS set_updated_at_projects ON public.projects;
    CREATE TRIGGER set_updated_at_projects
        BEFORE UPDATE ON public.projects
        FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
END $$;

-- 3. Non-destructive backfill of existing project_* rows from page_content
INSERT INTO public.projects (
    id,
    receipt_id,
    client_name,
    client_email,
    client_phone,
    company_name,
    service_title,
    status,
    access_token,
    data,
    created_at,
    updated_at
)
SELECT
    UPPER(TRIM(COALESCE(data->>'receiptId', replace(id, 'project_', '')))),
    UPPER(TRIM(COALESCE(data->>'receiptId', replace(id, 'project_', '')))),
    COALESCE(NULLIF(TRIM(data->>'clientName'), ''), 'Client'),
    COALESCE(NULLIF(TRIM(data->>'clientEmail'), ''), 'unknown@client.local'),
    NULLIF(TRIM(data->>'clientPhone'), ''),
    NULLIF(TRIM(data->>'companyName'), ''),
    COALESCE(NULLIF(TRIM(data->>'serviceTitle'), ''), 'Digital Project'),
    COALESCE(NULLIF(TRIM(data->>'status'), ''), 'under_review'),
    COALESCE(NULLIF(TRIM(data->>'clientAccessToken'), ''), encode(gen_random_bytes(16), 'hex')),
    data,
    COALESCE((data->>'createdAt')::timestamptz, updated_at, now()),
    COALESCE(updated_at, now())
FROM public.page_content
WHERE left(id, 8) = 'project_'
  AND jsonb_typeof(data) = 'object'
ON CONFLICT (receipt_id) DO NOTHING;

-- 4. Enable RLS across all application tables
ALTER TABLE IF EXISTS public.services ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.portfolio_projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.portfolio ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.testimonials ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.page_content ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.seo_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.admin_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.inquiries ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.site_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.rate_limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.projects ENABLE ROW LEVEL SECURITY;

-- 5. Recreate Public Read Policies (Safe Non-Sensitive Content Only)
DO $$
BEGIN
    DROP POLICY IF EXISTS "Public can view published services" ON public.services;
    CREATE POLICY "Public can view published services" ON public.services
        FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view published portfolio" ON public.portfolio_projects;
    CREATE POLICY "Public can view published portfolio" ON public.portfolio_projects
        FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view published articles" ON public.articles;
    CREATE POLICY "Public can view published articles" ON public.articles
        FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view published testimonials" ON public.testimonials;
    DROP POLICY IF EXISTS "Public read on testimonials" ON public.testimonials;
    CREATE POLICY "Public can view published testimonials" ON public.testimonials
        FOR SELECT USING (is_published = true);

    -- Exclude managed client projects (project_*) and fallback lead backups (inquiry_backup_*)
    DROP POLICY IF EXISTS "Public can view page content" ON public.page_content;
    DROP POLICY IF EXISTS "Public can view public page content" ON public.page_content;
    CREATE POLICY "Public can view public page content" ON public.page_content
        FOR SELECT USING (left(id, 8) <> 'project_' AND left(id, 15) <> 'inquiry_backup_');

    DROP POLICY IF EXISTS "Public can view seo metadata" ON public.seo_metadata;
    CREATE POLICY "Public can view seo metadata" ON public.seo_metadata
        FOR SELECT USING (true);

    DROP POLICY IF EXISTS "Public can view site settings" ON public.site_settings;
    DROP POLICY IF EXISTS "Public read on site_settings" ON public.site_settings;
    CREATE POLICY "Public can view site settings" ON public.site_settings
        FOR SELECT USING (true);

    -- Remove direct anon inserts on inquiries; forms submit via Next.js server APIs
    DROP POLICY IF EXISTS "Public can insert inquiries" ON public.inquiries;
    DROP POLICY IF EXISTS "Allow public insert on inquiries" ON public.inquiries;
END $$;

-- 6. Recreate Service Role Policies Explicitly Scoped TO service_role
DO $$
BEGIN
    DROP POLICY IF EXISTS "Service role full access on services" ON public.services;
    CREATE POLICY "Service role full access on services" ON public.services
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on portfolio" ON public.portfolio_projects;
    CREATE POLICY "Service role full access on portfolio" ON public.portfolio_projects
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on articles" ON public.articles;
    CREATE POLICY "Service role full access on articles" ON public.articles
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on testimonials" ON public.testimonials;
    CREATE POLICY "Service role full access on testimonials" ON public.testimonials
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on page_content" ON public.page_content;
    CREATE POLICY "Service role full access on page_content" ON public.page_content
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on seo_metadata" ON public.seo_metadata;
    CREATE POLICY "Service role full access on seo_metadata" ON public.seo_metadata
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on admin_audit_logs" ON public.admin_audit_logs;
    CREATE POLICY "Service role full access on admin_audit_logs" ON public.admin_audit_logs
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on inquiries" ON public.inquiries;
    CREATE POLICY "Service role full access on inquiries" ON public.inquiries
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on site_settings" ON public.site_settings;
    CREATE POLICY "Service role full access on site_settings" ON public.site_settings
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on rate_limits" ON public.rate_limits;
    CREATE POLICY "Service role full access on rate_limits" ON public.rate_limits
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on projects" ON public.projects;
    CREATE POLICY "Service role full access on projects" ON public.projects
        FOR ALL TO service_role USING (true) WITH CHECK (true);

    IF to_regclass('public.portfolio') IS NOT NULL THEN
        DROP POLICY IF EXISTS "Public read on portfolio" ON public.portfolio;
        CREATE POLICY "Public read on portfolio" ON public.portfolio FOR SELECT USING (true);
        DROP POLICY IF EXISTS "Service role full access on portfolio" ON public.portfolio;
        CREATE POLICY "Service role full access on portfolio" ON public.portfolio
            FOR ALL TO service_role USING (true) WITH CHECK (true);
    END IF;
END $$;

-- 7. Harden Storage Bucket Policies (growmybizz-media)
DO $$
BEGIN
    DROP POLICY IF EXISTS "Public can view growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Public can view media" ON storage.objects;
    CREATE POLICY "Public can view growmybizz-media"
        ON storage.objects FOR SELECT
        USING (bucket_id = 'growmybizz-media');

    DROP POLICY IF EXISTS "Service role full access on growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Service role full access on storage" ON storage.objects;
    CREATE POLICY "Service role full access on growmybizz-media"
        ON storage.objects FOR ALL
        TO service_role
        USING (bucket_id = 'growmybizz-media')
        WITH CHECK (bucket_id = 'growmybizz-media');

    DROP POLICY IF EXISTS "Authenticated users can upload to growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Authenticated users can update growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Authenticated users can delete growmybizz-media" ON storage.objects;
EXCEPTION
    WHEN undefined_table OR insufficient_privilege THEN
        RAISE NOTICE 'Skipping storage.objects policy DDL (insufficient privilege or missing table).';
END $$;
