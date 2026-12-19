-- ==============================================================================
-- Growmybizz Supabase Storage Initialization Script
-- Target Bucket: 'growmybizz-media'
-- Description: Initializes the public media bucket in Supabase Storage with
--              Row Level Security (RLS) policies for unrestricted public reads
--              and secure service-role / authenticated admin uploads.
-- ==============================================================================

-- 1. Create or update the storage bucket 'growmybizz-media'
DO $$
BEGIN
    INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    VALUES (
        'growmybizz-media',
        'growmybizz-media',
        true,
        26214400, -- 25 MB max file size limit
        ARRAY[
            'image/jpeg',
            'image/png',
            'image/webp',
            'image/svg+xml',
            'image/avif',
            'image/gif',
            'image/x-icon'
        ]::text[]
    )
    ON CONFLICT (id) DO UPDATE SET
        public = EXCLUDED.public,
        file_size_limit = EXCLUDED.file_size_limit,
        allowed_mime_types = EXCLUDED.allowed_mime_types;
EXCEPTION
    WHEN undefined_table OR insufficient_privilege THEN
        RAISE NOTICE 'Skipping storage.buckets upsert (insufficient privilege or missing table).';
END $$;

-- 2. Configure Row Level Security (RLS) Policies on storage.objects
DO $$
BEGIN
    -- Policy 1: Unrestricted public read access (essential for website visitors, CDN, OG images)
    DROP POLICY IF EXISTS "Public can view growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Public can view media" ON storage.objects;
    CREATE POLICY "Public can view growmybizz-media"
    ON storage.objects FOR SELECT
    USING (bucket_id = 'growmybizz-media');

    -- Policy 2: Full management access for the backend service role
    DROP POLICY IF EXISTS "Service role full access on growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Service role full access on storage" ON storage.objects;
    CREATE POLICY "Service role full access on growmybizz-media"
    ON storage.objects FOR ALL
    TO service_role
    USING (bucket_id = 'growmybizz-media')
    WITH CHECK (bucket_id = 'growmybizz-media');

    -- Policy 3-5: Remove overly permissive TO authenticated write/delete rules; admin uploads use service_role
    DROP POLICY IF EXISTS "Authenticated users can upload to growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Authenticated users can update growmybizz-media" ON storage.objects;
    DROP POLICY IF EXISTS "Authenticated users can delete growmybizz-media" ON storage.objects;

EXCEPTION
    WHEN undefined_table OR insufficient_privilege THEN
        RAISE NOTICE 'Skipping storage.objects policy DDL (insufficient privilege or missing table).';
END $$;
