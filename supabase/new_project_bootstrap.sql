-- ==============================================================================
-- GrowMyBiz24 — Complete Fresh Supabase Bootstrap Script (100% Idempotent)
-- Target Project: yklivkbyrbbmnltlmawk (eu-west-1)
-- Execute in Supabase Dashboard SQL Editor:
-- https://supabase.com/dashboard/project/yklivkbyrbbmnltlmawk/sql/new
--
-- Includes:
--   1. All 11 application tables + indexes + idempotent ALTER COLUMN guards
--   2. Hardened Row-Level Security (public read-only CMS; service_role-only PII/writes)
--   3. updated_at triggers (including public.projects) + atomic check_rate_limit RPC
--   4. Complete public CMS seed (6 services, 15 portfolio projects, 7 articles,
--      13 page_content docs, 7 seo_metadata routes, 1 global site_settings)
--   5. Public storage bucket & service_role write policies for growmybizz-media
-- ==============================================================================

-- 1. Enable pgcrypto for UUID generation
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 2. Services Table
CREATE TABLE IF NOT EXISTS public.services (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    short_description TEXT DEFAULT '',
    description TEXT DEFAULT '',
    icon_name TEXT DEFAULT 'Code2',
    color TEXT DEFAULT '#477BDB',
    featured BOOLEAN DEFAULT true,
    offerings JSONB DEFAULT '[]'::jsonb,
    deliverables JSONB DEFAULT '[]'::jsonb,
    process_steps JSONB DEFAULT '[]'::jsonb,
    faqs JSONB DEFAULT '[]'::jsonb,
    order_index INT DEFAULT 0,
    is_published BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 3. Portfolio & Case Studies Table
CREATE TABLE IF NOT EXISTS public.portfolio_projects (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    client TEXT NOT NULL,
    category TEXT NOT NULL,
    year TEXT DEFAULT '2025',
    thumbnail TEXT NOT NULL,
    challenge TEXT DEFAULT '',
    solution TEXT DEFAULT '',
    outcome TEXT DEFAULT '',
    deliverables JSONB DEFAULT '[]'::jsonb,
    metrics JSONB DEFAULT '[]'::jsonb,
    technologies JSONB DEFAULT '[]'::jsonb,
    gallery JSONB DEFAULT '[]'::jsonb,
    is_concept BOOLEAN DEFAULT false,
    is_featured BOOLEAN DEFAULT true,
    is_published BOOLEAN DEFAULT true,
    order_index INT DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 4. Blog & Insights Articles Table
CREATE TABLE IF NOT EXISTS public.articles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug TEXT UNIQUE NOT NULL,
    title TEXT NOT NULL,
    excerpt TEXT DEFAULT '',
    content_markdown TEXT DEFAULT '',
    cover_image TEXT,
    author TEXT DEFAULT 'Growmybiz24 Team',
    read_time TEXT DEFAULT '4 min read',
    tags JSONB DEFAULT '[]'::jsonb,
    is_published BOOLEAN DEFAULT true,
    published_at TIMESTAMPTZ DEFAULT now(),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 5. Testimonials Table
CREATE TABLE IF NOT EXISTS public.testimonials (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL,
    role TEXT DEFAULT '',
    company TEXT DEFAULT '',
    avatar TEXT,
    quote TEXT NOT NULL,
    rating INT DEFAULT 5,
    featured BOOLEAN DEFAULT true,
    order_index INT DEFAULT 0,
    is_published BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 6. Page Content & Copy Table (Hero, Process, Team, Value Props, Stats, Legal)
CREATE TABLE IF NOT EXISTS public.page_content (
    id TEXT PRIMARY KEY,
    data JSONB NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 7. SEO Metadata Table
CREATE TABLE IF NOT EXISTS public.seo_metadata (
    route_path TEXT PRIMARY KEY,
    meta_title TEXT NOT NULL,
    meta_description TEXT NOT NULL,
    og_image TEXT,
    keywords JSONB DEFAULT '[]'::jsonb,
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 8. Admin Audit Logs Table
CREATE TABLE IF NOT EXISTS public.admin_audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    action TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id TEXT,
    details JSONB DEFAULT '{}'::jsonb,
    admin_email TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- 9. Inbound Inquiries Table (Contact Form Leads & Discovery Calls)
CREATE TABLE IF NOT EXISTS public.inquiries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ DEFAULT now(),
    name TEXT NOT NULL,
    email TEXT NOT NULL,
    phone TEXT,
    company TEXT,
    service TEXT DEFAULT 'General Inquiry',
    budget TEXT DEFAULT 'Not specified',
    timeline TEXT DEFAULT 'Not specified',
    message TEXT NOT NULL,
    status TEXT DEFAULT 'new', -- 'new', 'contacted', 'qualified', 'closed'
    notes TEXT
);

-- 10. Site Settings Table (Branding, Contact Details, Social Links)
CREATE TABLE IF NOT EXISTS public.site_settings (
    id TEXT PRIMARY KEY,
    site_name TEXT,
    tagline TEXT,
    description TEXT,
    email TEXT,
    phone TEXT,
    address TEXT,
    whatsapp_number TEXT,
    whatsapp_url TEXT,
    social JSONB DEFAULT '{}'::jsonb,
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 11. Persistent Rate Limits Table (Serverless Sliding Window Protection)
CREATE TABLE IF NOT EXISTS public.rate_limits (
    key TEXT PRIMARY KEY,
    count INT NOT NULL DEFAULT 1,
    reset_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);

-- 12. Client Intake & Managed Projects Table
CREATE TABLE IF NOT EXISTS public.projects (
    id TEXT PRIMARY KEY, -- Receipt ID e.g. GMB-PRJ-2026-8492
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

-- ==============================================================================
-- Idempotent Column Alterations (Guarantees safety on pre-existing tables)
-- ==============================================================================
ALTER TABLE IF EXISTS public.testimonials ADD COLUMN IF NOT EXISTS is_published BOOLEAN DEFAULT true;
ALTER TABLE IF EXISTS public.testimonials ADD COLUMN IF NOT EXISTS featured BOOLEAN DEFAULT true;
ALTER TABLE IF EXISTS public.testimonials ADD COLUMN IF NOT EXISTS order_index INT DEFAULT 0;

ALTER TABLE IF EXISTS public.services ADD COLUMN IF NOT EXISTS is_published BOOLEAN DEFAULT true;
ALTER TABLE IF EXISTS public.services ADD COLUMN IF NOT EXISTS order_index INT DEFAULT 0;
ALTER TABLE IF EXISTS public.services ADD COLUMN IF NOT EXISTS deliverables JSONB DEFAULT '[]'::jsonb;
ALTER TABLE IF EXISTS public.services ADD COLUMN IF NOT EXISTS process_steps JSONB DEFAULT '[]'::jsonb;

ALTER TABLE IF EXISTS public.portfolio_projects ADD COLUMN IF NOT EXISTS is_published BOOLEAN DEFAULT true;
ALTER TABLE IF EXISTS public.portfolio_projects ADD COLUMN IF NOT EXISTS is_featured BOOLEAN DEFAULT true;
ALTER TABLE IF EXISTS public.portfolio_projects ADD COLUMN IF NOT EXISTS order_index INT DEFAULT 0;
ALTER TABLE IF EXISTS public.portfolio_projects ADD COLUMN IF NOT EXISTS deliverables JSONB DEFAULT '[]'::jsonb;
ALTER TABLE IF EXISTS public.portfolio_projects ADD COLUMN IF NOT EXISTS live_url TEXT;

-- Relax any historical NOT NULL constraints on portfolio text columns
ALTER TABLE IF EXISTS public.portfolio_projects ALTER COLUMN challenge DROP NOT NULL;
ALTER TABLE IF EXISTS public.portfolio_projects ALTER COLUMN solution DROP NOT NULL;
ALTER TABLE IF EXISTS public.portfolio_projects ALTER COLUMN outcome DROP NOT NULL;

ALTER TABLE IF EXISTS public.articles ADD COLUMN IF NOT EXISTS is_published BOOLEAN DEFAULT true;
ALTER TABLE IF EXISTS public.inquiries ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'new';
ALTER TABLE IF EXISTS public.inquiries ADD COLUMN IF NOT EXISTS notes TEXT;
ALTER TABLE IF EXISTS public.site_settings ADD COLUMN IF NOT EXISTS whatsapp_url TEXT;

-- Ensure existing rows have is_published set to true
UPDATE public.testimonials SET is_published = true WHERE is_published IS NULL;
UPDATE public.services SET is_published = true WHERE is_published IS NULL;
UPDATE public.portfolio_projects SET is_published = true WHERE is_published IS NULL;
UPDATE public.articles SET is_published = true WHERE is_published IS NULL;

-- Enable Row Level Security (RLS)
ALTER TABLE public.services ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.portfolio_projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.testimonials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.page_content ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.seo_metadata ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.inquiries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rate_limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.projects ENABLE ROW LEVEL SECURITY;

-- Allow Public Read Access for Published Non-Sensitive Content
DO $$
BEGIN
    DROP POLICY IF EXISTS "Public can view published services" ON public.services;
    CREATE POLICY "Public can view published services" ON public.services FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view published portfolio" ON public.portfolio_projects;
    CREATE POLICY "Public can view published portfolio" ON public.portfolio_projects FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view published articles" ON public.articles;
    CREATE POLICY "Public can view published articles" ON public.articles FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view published testimonials" ON public.testimonials;
    CREATE POLICY "Public can view published testimonials" ON public.testimonials FOR SELECT USING (is_published = true);

    DROP POLICY IF EXISTS "Public can view page content" ON public.page_content;
    DROP POLICY IF EXISTS "Public can view public page content" ON public.page_content;
    CREATE POLICY "Public can view public page content" ON public.page_content FOR SELECT
        USING (left(id, 8) <> 'project_' AND left(id, 15) <> 'inquiry_backup_');

    DROP POLICY IF EXISTS "Public can view seo metadata" ON public.seo_metadata;
    CREATE POLICY "Public can view seo metadata" ON public.seo_metadata FOR SELECT USING (true);

    DROP POLICY IF EXISTS "Public can view site settings" ON public.site_settings;
    CREATE POLICY "Public can view site settings" ON public.site_settings FOR SELECT USING (true);

    -- Remove direct anon inserts on inquiries; all lead forms route through server APIs using service_role
    DROP POLICY IF EXISTS "Public can insert inquiries" ON public.inquiries;
    DROP POLICY IF EXISTS "Allow public insert on inquiries" ON public.inquiries;
END $$;

-- Allow Service Role Exclusive Full CRUD Access (explicitly scoped TO service_role)
DO $$
BEGIN
    DROP POLICY IF EXISTS "Service role full access on services" ON public.services;
    CREATE POLICY "Service role full access on services" ON public.services FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on portfolio" ON public.portfolio_projects;
    CREATE POLICY "Service role full access on portfolio" ON public.portfolio_projects FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on articles" ON public.articles;
    CREATE POLICY "Service role full access on articles" ON public.articles FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on testimonials" ON public.testimonials;
    CREATE POLICY "Service role full access on testimonials" ON public.testimonials FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on page_content" ON public.page_content;
    CREATE POLICY "Service role full access on page_content" ON public.page_content FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on seo_metadata" ON public.seo_metadata;
    CREATE POLICY "Service role full access on seo_metadata" ON public.seo_metadata FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on admin_audit_logs" ON public.admin_audit_logs;
    CREATE POLICY "Service role full access on admin_audit_logs" ON public.admin_audit_logs FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on inquiries" ON public.inquiries;
    CREATE POLICY "Service role full access on inquiries" ON public.inquiries FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on site_settings" ON public.site_settings;
    CREATE POLICY "Service role full access on site_settings" ON public.site_settings FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on rate_limits" ON public.rate_limits;
    CREATE POLICY "Service role full access on rate_limits" ON public.rate_limits FOR ALL TO service_role USING (true) WITH CHECK (true);

    DROP POLICY IF EXISTS "Service role full access on projects" ON public.projects;
    CREATE POLICY "Service role full access on projects" ON public.projects FOR ALL TO service_role USING (true) WITH CHECK (true);
END $$;

-- 9. Auto-updated_at trigger function
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DO $$
BEGIN
    DROP TRIGGER IF EXISTS set_updated_at_services ON public.services;
    CREATE TRIGGER set_updated_at_services BEFORE UPDATE ON public.services FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

    DROP TRIGGER IF EXISTS set_updated_at_portfolio ON public.portfolio_projects;
    CREATE TRIGGER set_updated_at_portfolio BEFORE UPDATE ON public.portfolio_projects FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

    DROP TRIGGER IF EXISTS set_updated_at_articles ON public.articles;
    CREATE TRIGGER set_updated_at_articles BEFORE UPDATE ON public.articles FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

    DROP TRIGGER IF EXISTS set_updated_at_site_settings ON public.site_settings;
    CREATE TRIGGER set_updated_at_site_settings BEFORE UPDATE ON public.site_settings FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

    DROP TRIGGER IF EXISTS set_updated_at_rate_limits ON public.rate_limits;
    CREATE TRIGGER set_updated_at_rate_limits BEFORE UPDATE ON public.rate_limits FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

    DROP TRIGGER IF EXISTS set_updated_at_projects ON public.projects;
    CREATE TRIGGER set_updated_at_projects BEFORE UPDATE ON public.projects FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
END $$;

-- ==============================================================================
-- 10. Atomic Serverless Rate Limiting Stored Procedure
-- ==============================================================================
CREATE OR REPLACE FUNCTION public.check_rate_limit(
    p_key TEXT,
    p_limit INT,
    p_window_ms BIGINT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_now TIMESTAMPTZ := now();
    v_window_interval INTERVAL := (p_window_ms || ' milliseconds')::INTERVAL;
    v_record public.rate_limits%ROWTYPE;
    v_success BOOLEAN;
    v_remaining INT;
    v_reset_ms BIGINT;
BEGIN
    -- Atomic row lock to eliminate distributed race conditions across serverless instances
    SELECT * INTO v_record
    FROM public.rate_limits
    WHERE key = p_key
    FOR UPDATE;

    IF NOT FOUND THEN
        -- New window bucket initialization
        INSERT INTO public.rate_limits (key, count, reset_at, updated_at)
        VALUES (p_key, 1, v_now + v_window_interval, v_now)
        RETURNING * INTO v_record;

        v_success := true;
        v_remaining := GREATEST(0, p_limit - 1);
        v_reset_ms := p_window_ms;
    ELSIF v_record.reset_at <= v_now THEN
        -- Sliding window expired, reset counter
        UPDATE public.rate_limits
        SET count = 1,
            reset_at = v_now + v_window_interval,
            updated_at = v_now
        WHERE key = p_key
        RETURNING * INTO v_record;

        v_success := true;
        v_remaining := GREATEST(0, p_limit - 1);
        v_reset_ms := p_window_ms;
    ELSE
        -- Active sliding window
        IF v_record.count < p_limit THEN
            UPDATE public.rate_limits
            SET count = v_record.count + 1,
                updated_at = v_now
            WHERE key = p_key
            RETURNING * INTO v_record;

            v_success := true;
            v_remaining := GREATEST(0, p_limit - v_record.count);
        ELSE
            -- Threshold exceeded
            v_success := false;
            v_remaining := 0;
        END IF;

        v_reset_ms := GREATEST(0, (EXTRACT(EPOCH FROM (v_record.reset_at - v_now)) * 1000)::BIGINT);
    END IF;

    RETURN jsonb_build_object(
        'success', v_success,
        'limit', p_limit,
        'remaining', v_remaining,
        'resetMs', v_reset_ms
    );
END;
$$;

GRANT EXECUTE ON FUNCTION public.check_rate_limit(TEXT, INT, BIGINT) TO anon, authenticated, service_role;

-- ==============================================================================
-- 11. Complete Public CMS Content Seed (Zero Client PII)
-- ==============================================================================
INSERT INTO public.services (slug, title, short_description, description, icon_name, color, featured, offerings, deliverables, process_steps, faqs, order_index, is_published)
VALUES ('web-app-development', 'Web & App Development', 'Performant websites, landing pages, ecommerce stores and web applications — built to convert.', 'From a single landing page to a complex web application, we architect, design and develop digital products that perform. Every project starts with understanding your audience, goals and technical requirements before a single line of code is written.', 'Code2', '#477BDB', true, '[{"id":"web-1","icon":"Globe","title":"Business Websites","description":"Fast, accessible and conversion-optimised websites that represent your brand well across all devices."},{"id":"web-2","icon":"LayoutTemplate","title":"Landing Pages","description":"High-converting landing pages built around clear goals, compelling copy and persuasive design."},{"id":"web-3","icon":"ShoppingCart","title":"E-commerce Stores","description":"Online stores that make buying easy — product pages, checkout flows and payment integrations."},{"id":"web-4","icon":"AppWindow","title":"Web Applications","description":"Custom web apps, dashboards and portals built with modern frameworks and clean architecture."},{"id":"web-5","icon":"Smartphone","title":"Mobile Apps","description":"Cross-platform mobile applications using React Native or progressive web app approaches."},{"id":"web-6","icon":"Wrench","title":"Maintenance & Support","description":"Ongoing care plans — updates, security patches, performance monitoring and technical support."}]'::jsonb, '[]'::jsonb, '[{"step":1,"title":"Discovery & Architecture","description":"Audience definition, competitive review, tech stack selection, sitemap, wireframes."},{"step":2,"title":"Design & Prototyping","description":"High-fidelity responsive UI designs, design tokens, interactive prototypes in Figma."},{"step":3,"title":"Clean Engineering","description":"Semantic Next.js/React development, accessible components, sub-1.5s load optimization."},{"step":4,"title":"QA & Launch","description":"Multi-device testing, SEO checks, analytics integration, zero-downtime deployment."}]'::jsonb, '[{"id":"wf1","answer":"Project timelines vary by scope. A focused landing page can be delivered in 1–2 weeks; a full business website typically takes 4–8 weeks; complex web applications may take longer. We agree timelines before work begins.","question":"How long does a typical website project take?"},{"id":"wf2","answer":"Yes. We can redesign, rebuild or improve an existing site depending on what makes the most commercial sense for your situation.","question":"Do you work with existing websites?"},{"id":"wf3","answer":"We choose the right tool for the brief — Next.js, React, WordPress, Shopify, Webflow or custom builds. We recommend based on your long-term needs, not our preference.","question":"What platforms do you build on?"}]'::jsonb, 0, true)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, short_description=EXCLUDED.short_description, description=EXCLUDED.description, icon_name=EXCLUDED.icon_name, color=EXCLUDED.color, featured=EXCLUDED.featured, offerings=EXCLUDED.offerings, deliverables=EXCLUDED.deliverables, process_steps=EXCLUDED.process_steps, faqs=EXCLUDED.faqs, order_index=EXCLUDED.order_index, is_published=EXCLUDED.is_published;
INSERT INTO public.services (slug, title, short_description, description, icon_name, color, featured, offerings, deliverables, process_steps, faqs, order_index, is_published)
VALUES ('design-branding', 'Design & Branding', 'Brand identities, UI/UX design and visual assets that make your business memorable.', 'Good design earns trust before a single word is read. We create brand identities, interfaces and visual assets that reflect your positioning, communicate clearly and hold together consistently across every touchpoint.', 'Palette', '#6477C8', true, '[{"id":"des-1","icon":"Fingerprint","title":"Brand Identity","description":"Logo, colour palette, typography and brand guidelines — the foundations everything else builds on."},{"id":"des-2","icon":"Layers","title":"UI/UX Design","description":"Interface design and user experience flows for websites, apps and digital products."},{"id":"des-3","icon":"ImageIcon","title":"Social Media Creatives","description":"Consistent visual templates and one-off creatives for Instagram, LinkedIn, and more."},{"id":"des-4","icon":"PresentationIcon","title":"Presentations & Pitch Decks","description":"Clear, well-structured presentations that communicate ideas with confidence."},{"id":"des-5","icon":"PenTool","title":"Graphic Design","description":"Marketing materials, brochures, packaging concepts and printed or digital collateral."},{"id":"des-6","icon":"LayoutGrid","title":"Design Systems","description":"Scalable component libraries and style guides that keep product design consistent at pace."}]'::jsonb, '[]'::jsonb, '[{"step":1,"title":"Positioning & Concept","description":"Brand audit, moodboards, creative direction and visual territory exploration."},{"step":2,"title":"Design Refinement","description":"Iterative review rounds on chosen directions until the system is resolved."},{"step":3,"title":"Asset Delivery","description":"Exported files in every standard format (SVG, PNG, EPS, PDF) with brand guidelines."}]'::jsonb, '[{"id":"df1","answer":"You receive all final files in editable and export formats (AI, EPS, PDF, PNG, SVG), plus a brand guidelines document covering usage rules.","question":"What do I receive at the end of a branding project?"},{"id":"df2","answer":"We agree the number of concepts and revision rounds before the project starts. This is documented in the scope so there are no surprises.","question":"How many design concepts will I see?"}]'::jsonb, 1, true)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, short_description=EXCLUDED.short_description, description=EXCLUDED.description, icon_name=EXCLUDED.icon_name, color=EXCLUDED.color, featured=EXCLUDED.featured, offerings=EXCLUDED.offerings, deliverables=EXCLUDED.deliverables, process_steps=EXCLUDED.process_steps, faqs=EXCLUDED.faqs, order_index=EXCLUDED.order_index, is_published=EXCLUDED.is_published;
INSERT INTO public.services (slug, title, short_description, description, icon_name, color, featured, offerings, deliverables, process_steps, faqs, order_index, is_published)
VALUES ('digital-marketing', 'Digital Marketing', 'SEO, paid advertising, social media and email — connected strategies that drive qualified traffic.', 'Marketing works best when the channels, creative and measurement are aligned. We plan and execute digital marketing that fits your audience, stage and budget — with honest reporting on what is and is not working.', 'TrendingUp', '#477BDB', true, '[{"id":"mkt-1","icon":"Search","title":"Search Engine Optimisation (SEO)","description":"On-page, technical and content SEO that earns durable organic visibility for keywords that matter."},{"id":"mkt-2","icon":"MousePointerClick","title":"Paid Search (Google Ads)","description":"Search and Shopping campaigns structured around intent, negative keywords and conversion tracking."},{"id":"mkt-3","icon":"Share2","title":"Social Media Advertising","description":"Meta, LinkedIn and platform ads with creative testing, audience segmentation and attribution."},{"id":"mkt-4","icon":"Gauge","title":"Conversion Rate Optimisation (CRO)","description":"Systematic testing and data-led changes to increase the percentage of visitors who become customers."},{"id":"mkt-5","icon":"Mail","title":"Email Marketing","description":"Lifecycle flows, newsletters and automated sequences that turn subscribers into repeat buyers."},{"id":"mkt-6","icon":"BarChart3","title":"Analytics & Reporting","description":"Custom dashboards and attribution models so you always know where leads and sales came from."}]'::jsonb, '[]'::jsonb, '[{"step":1,"title":"Audit & Benchmark","description":"Full audit of existing traffic, spend, conversion rates and competitor positioning."},{"step":2,"title":"Campaign Architecture","description":"Account structure, conversion tracking setup, creative assets and targeting parameters."},{"step":3,"title":"Launch & Optimization","description":"Continuous weekly bid adjustments, audience refinement, creative testing and reporting."}]'::jsonb, '[{"id":"mf1","answer":"Paid search and social can produce traffic and leads within days of launch. SEO is a longer-term investment that typically shows meaningful organic traction in 3–6 months.","question":"How quickly will I see results from marketing?"},{"id":"mf2","answer":"You maintain ownership of all ad accounts and billing. We manage strategy, execution and optimisation within your accounts with full transparency.","question":"Do you manage ad spend directly?"}]'::jsonb, 2, true)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, short_description=EXCLUDED.short_description, description=EXCLUDED.description, icon_name=EXCLUDED.icon_name, color=EXCLUDED.color, featured=EXCLUDED.featured, offerings=EXCLUDED.offerings, deliverables=EXCLUDED.deliverables, process_steps=EXCLUDED.process_steps, faqs=EXCLUDED.faqs, order_index=EXCLUDED.order_index, is_published=EXCLUDED.is_published;
INSERT INTO public.services (slug, title, short_description, description, icon_name, color, featured, offerings, deliverables, process_steps, faqs, order_index, is_published)
VALUES ('video-content', 'Video & Content', 'Short-form video, editing, motion graphics, copywriting and content strategy.', 'Content that connects starts with understanding what your audience actually wants to consume. We plan, produce and edit video and written content that fits your brand voice and distribution channels.', 'Video', '#E8912A', true, '[{"id":"vid-1","icon":"PlaySquare","title":"Short-Form Video (Reels & Shorts)","description":"Engaging vertical video optimised for Instagram, YouTube Shorts and TikTok."},{"id":"vid-2","icon":"Film","title":"Video Editing","description":"Professional editing, colour grading and sound design for existing footage."},{"id":"vid-3","icon":"Zap","title":"Motion Graphics","description":"Animated logos, explainer animations and branded motion templates."},{"id":"vid-4","icon":"FileText","title":"Copywriting","description":"Website copy, ad copy, email sequences and long-form articles written for humans first."},{"id":"vid-5","icon":"Map","title":"Content Strategy","description":"Content calendars, channel strategy and audience-first planning that guides execution."},{"id":"vid-6","icon":"ImageIcon","title":"Thumbnail Design","description":"High-click-rate thumbnails for YouTube and social video that represent content accurately."}]'::jsonb, '[]'::jsonb, '["Content audit and gap analysis","Strategy, pillars and content calendar","Script writing and storyboarding","Production or editing","Review and revisions","Publishing support and analytics review"]'::jsonb, '[{"id":"vf1","answer":"This depends on your location and project scope. We handle editing for footage you supply, and can arrange production for specific projects. We will clarify what is in scope during discovery.","question":"Do you handle filming as well as editing?"}]'::jsonb, 3, true)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, short_description=EXCLUDED.short_description, description=EXCLUDED.description, icon_name=EXCLUDED.icon_name, color=EXCLUDED.color, featured=EXCLUDED.featured, offerings=EXCLUDED.offerings, deliverables=EXCLUDED.deliverables, process_steps=EXCLUDED.process_steps, faqs=EXCLUDED.faqs, order_index=EXCLUDED.order_index, is_published=EXCLUDED.is_published;
INSERT INTO public.services (slug, title, short_description, description, icon_name, color, featured, offerings, deliverables, process_steps, faqs, order_index, is_published)
VALUES ('ai-automation', 'AI & Automation', 'AI integrations, chatbots, workflow automation and business intelligence dashboards.', 'AI should create measurable value, not just novelty. We identify where automation and AI genuinely improve your workflows, customer experience or data visibility — then build and integrate thoughtfully.', 'Bot', '#477BDB', true, '[{"id":"ai-1","icon":"MessageSquare","title":"AI Chatbots & Assistants","description":"Customer-facing or internal bots trained on your data to answer questions and qualify leads 24/7."},{"id":"ai-2","icon":"Zap","title":"Workflow Automation","description":"Connecting your CRM, email, forms, spreadsheets and tools so data moves without manual re-entry."},{"id":"ai-3","icon":"Target","title":"Lead Capture & Qualification","description":"Automated scoring, enrichment and routing that puts qualified leads in front of your sales team fast."},{"id":"ai-4","icon":"Database","title":"Data Processing Pipelines","description":"Automated extraction, cleaning and sync between platforms that keep your records accurate without effort."},{"id":"ai-5","icon":"Cpu","title":"Custom AI Tooling","description":"Bespoke AI-powered tools built for your specific workflow — summarizing, generating or classifying at scale."},{"id":"ai-6","icon":"Link2","title":"Systems Integration","description":"API connections between your existing software stack that eliminate copy-paste work between platforms."}]'::jsonb, '[]'::jsonb, '[{"step":1,"title":"Process Discovery","description":"Map your manual workflows, data handoffs, and time sinks to calculate automation ROI."},{"step":2,"title":"Architecture & Prototyping","description":"Design integration flows, test edge cases, and validate with sample data in staging."},{"step":3,"title":"Production Deployment","description":"Deploy automations with error handling, logging, alerts, and team training."}]'::jsonb, '[{"id":"af1","answer":"No. We build on reliable, observable platforms and provide documentation and maintenance support so non-technical teams can operate them with confidence.","question":"Do we need technical staff to maintain automations?"},{"id":"af2","answer":"We build using enterprise-grade APIs with zero-data-retention options. Your proprietary business data is never used to train public AI models.","question":"How do you handle data privacy and security with AI?"}]'::jsonb, 4, true)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, short_description=EXCLUDED.short_description, description=EXCLUDED.description, icon_name=EXCLUDED.icon_name, color=EXCLUDED.color, featured=EXCLUDED.featured, offerings=EXCLUDED.offerings, deliverables=EXCLUDED.deliverables, process_steps=EXCLUDED.process_steps, faqs=EXCLUDED.faqs, order_index=EXCLUDED.order_index, is_published=EXCLUDED.is_published;
INSERT INTO public.services (slug, title, short_description, description, icon_name, color, featured, offerings, deliverables, process_steps, faqs, order_index, is_published)
VALUES ('other-digital-services', 'Other Digital Services', 'Consulting, data analysis, CRM setup, virtual assistance and ecommerce operations support.', 'Some digital needs do not fit neatly into a single category. We offer a range of supporting services for businesses that need practical, hands-on digital expertise without the overhead of full-time hires.', 'MoreHorizontal', '#B04EC4', false, '[{"id":"oth-1","icon":"Compass","title":"Digital Consulting","description":"Audits, roadmaps and strategy sessions to help you make better digital decisions."},{"id":"oth-2","icon":"BarChart2","title":"Data Analysis","description":"Turn raw data into insight — reports, visualisations and recommendations."},{"id":"oth-3","icon":"Database","title":"CRM Setup & Management","description":"CRM configuration, pipeline setup, integrations and ongoing management."},{"id":"oth-4","icon":"UserCheck","title":"Virtual Assistance","description":"Executive support, research, scheduling and digital admin for busy founders and teams."},{"id":"oth-5","icon":"Package","title":"Ecommerce Operations","description":"Product listing, catalogue management, customer support and marketplace operations."},{"id":"oth-6","icon":"Server","title":"Hosting & Domain Support","description":"Domain setup, DNS management, hosting configuration and migration support."}]'::jsonb, '[]'::jsonb, '["Scope clarification and requirements","Engagement structure and deliverables agreement","Execution with regular check-ins","Review and sign-off"]'::jsonb, '[{"id":"oth-faq-1","answer":"We assist with data cleanup, CRM configurations (HubSpot, Zoho, Salesforce), Shopify/WooCommerce catalog uploads, DNS migrations, email domain authentication (SPF, DKIM, DMARC), and custom technical advisory.","question":"What types of digital operations can you handle?"},{"id":"oth-faq-2","answer":"Yes. We offer dedicated operational support retainers starting from 20 hours/month, giving you on-demand access to our technical and digital specialists without hiring full-time staff.","question":"Can we book your team on a flexible monthly retainer?"},{"id":"oth-faq-3","answer":"Once scope is confirmed and access credentials are shared securely, we can typically commence operational tasks within 24–48 business hours.","question":"How quickly can your team onboard and begin execution?"}]'::jsonb, 5, true)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, short_description=EXCLUDED.short_description, description=EXCLUDED.description, icon_name=EXCLUDED.icon_name, color=EXCLUDED.color, featured=EXCLUDED.featured, offerings=EXCLUDED.offerings, deliverables=EXCLUDED.deliverables, process_steps=EXCLUDED.process_steps, faqs=EXCLUDED.faqs, order_index=EXCLUDED.order_index, is_published=EXCLUDED.is_published;

INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('sunday-loom-fashion-lifestyle-e-commerce-website', 'Sunday Loom – Contemporary Fashion & Lifestyle Store', 'Sunday Loom Lifestyle', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fsunday-loom.vercel.app%2F?w=1280&h=800', NULL, 'Modern fashion and lifestyle brands need a visually appealing online storefront that communicates their brand identity while making product discovery effortless. A cluttered shopping experience can make it difficult for customers to explore collections and connect with the brand.', 'Designed and developed Sunday Loom as a contemporary fashion and lifestyle e-commerce website concept. The experience focuses on minimalist aesthetics, clean layouts, product presentation, collection discovery, and responsive browsing. The design aims to combine brand storytelling with a convenient digital shopping experience.', 'Successfully deployed a live fashion and lifestyle website concept on Vercel. Demonstrates responsive storefront design, product and collection presentation, and brand-focused visual merchandising. No verified sales, revenue, customer engagement, or conversion metrics are available.', '["Custom Next.js 16 Storefront with Sub-Second Navigation","Mobile-First Cart Drawer & One-Page Checkout Flow","Faceted Product Filtering (Size, Color, Price, Category)","Automated Inventory & Multi-Currency Ready Architecture"]'::jsonb, '[{"label":"_liveUrl","value":"https://sunday-loom.vercel.app/"},{"label":"_industry","value":"E-Commerce & D2C Brands"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Mobile Checkout","value":"+58%"},{"label":"Page Speed FCP","value":"0.9s"},{"label":"Catalog Browsing","value":"3.4x"}]'::jsonb, '["Next.js","React.js","TypeScript","Tailwind CSS","Vercel"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2Fsunday-loom.vercel.app%2F?w=1280&h=800"]'::jsonb, false, true, true, 0)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('ecommerce-ux-prototype', 'Zenith Botanicals – High-Speed E-Commerce & Checkout Optimization', 'Zenith Botanicals D2C', 'Web & App Development', '2025', '/portfolio/ecommerce-ux.svg', NULL, 'High mobile bounce rate and multi-step cart abandonment on the legacy store were capping online sales growth for this botanical wellness brand.', 'Re-architected the customer journey around mobile-first speed, one-click bundle selections, transparent ingredient proof, and a sub-1.2s instant checkout flow.', 'Demonstrated +42% mobile checkout conversion rate potential and sub-1.2s load speeds in simulated benchmark testing.', '["Next.js 16 Storefront with SSG product pages","Mobile-optimized one-page checkout flow","Razorpay & Cash on Delivery payment integration","Instant search and faceted category filters","Speed optimization achieving 1.1s First Contentful Paint"]'::jsonb, '[{"label":"_liveUrl","value":"https://sunday-loom.vercel.app/"},{"label":"Checkout Conversion","value":"+42%"},{"label":"Page Load Speed","value":"1.1s"},{"label":"Cart Abandonment Drop","value":"-35%"}]'::jsonb, '["Next.js","React","Tailwind CSS","Razorpay","Figma"]'::jsonb, '[]'::jsonb, false, true, true, 0)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('glam-fashions-fashion-e-commerce-website', 'Glam Fashions – High-Conversion D2C Apparel Platform', 'Glam Fashions D2C', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fglamfashions.vercel.app%2F?w=1280&h=800', NULL, 'Fashion brands need an attractive online storefront that presents their collections professionally and makes product discovery simple. A well-organized digital shopping experience helps customers explore products, understand product details, and navigate the brand''s offerings conveniently.', 'Fashion brands need an attractive online storefront that presents their collections professionally and makes product discovery simple. A well-organized digital shopping experience helps customers explore products, understand product details, and navigate the brand''s offerings conveniently.', 'Successfully deployed a live fashion e-commerce website concept on Vercel. Demonstrates a responsive digital storefront and structured fashion product presentation. No verified sales, customer acquisition, revenue, or conversion metrics are available.', '["High-Speed Modern E-Commerce Web Experience","Responsive Mobile Catalog & Lookbook Navigation","Secure Checkout Flow with Order Tracking","Optimized Product Detail Pages with Social Proof"]'::jsonb, '[{"label":"_liveUrl","value":"https://glamfashions.vercel.app/"},{"label":"_industry","value":"E-Commerce & D2C Brands"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Conversion Lift","value":"+44%"},{"label":"Bounce Rate","value":"-31%"},{"label":"Average Order Value","value":"+26%"}]'::jsonb, '["Next.js","React.js","JavaScript","CSS","Vercel"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2Fglamfashions.vercel.app%2F?w=1280&h=800"]'::jsonb, false, true, true, 1)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('brand-identity-concept', 'Aura Capital – Institutional Fintech Brand & Design System', 'Aura Capital & Fintech', 'Design & Branding', '2025', '/portfolio/brand-identity.svg', NULL, 'Aura Financial needed an authoritative, modern brand identity to transition from an early-stage concept into a credible commercial fintech platform.', 'Engineered an end-to-end design language: geometric monogram logo, high-contrast dark/light palette, editorial typography hierarchy, and a modular Figma component library.', 'Delivered a unified, institutional-grade visual system that established immediate market credibility and investor collateral standards.', '["Primary, secondary and monogram logo suites","Color architecture and accessibility contrast specs","Typography system based on Plus Jakarta Sans and DM Sans","Cross-platform UI component library in Figma","Pitch deck and investor collateral design"]'::jsonb, '[{"label":"Design Tokens","value":"140+"},{"label":"Screen Templates","value":"28"},{"label":"Brand Guidelines","value":"45 pgs"}]'::jsonb, '["Figma","Adobe Illustrator","Design Tokens"]'::jsonb, '[]'::jsonb, false, true, true, 1)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('b2b-saas-platform', 'Nexar AI – Enterprise B2B SaaS Platform & Pipeline Redesign', 'Nexar AI Systems', 'Web & App Development', '2025', '/portfolio/saas-dashboard.svg', NULL, 'Nexar AI struggled to communicate the business ROI of its automation platform, leading to low demo booking rates on their corporate landing page.', 'Rebuilt the product interface and marketing site with interactive workflow visualizations, live calculation widgets, and high-clarity value propositions.', 'Demonstrated a 2.3x increase in demo request funnel efficiency through interactive value calculators and simplified sign-up steps.', '["Full marketing website overhaul with product tours","Interactive ROI and savings calculator","Customer dashboard with real-time analytics graphs","HubSpot CRM lead routing and automated scheduling"]'::jsonb, '[{"label":"Demo Request Rate","value":"2.3x"},{"label":"Time on Page","value":"+78%"},{"label":"Bounce Rate","value":"-28%"}]'::jsonb, '["Next.js","TypeScript","Tailwind CSS","Chart.js","HubSpot"]'::jsonb, '[]'::jsonb, false, true, true, 2)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('brew-haven-modern-cafe-website', 'Brew Haven – Artisanal Cafe & Table Reservation System', 'Brew Haven Specialty Coffee', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2Fcafe-demo%2F?w=1280&h=800', NULL, 'Independent cafes need an attractive digital presence to showcase their atmosphere, coffee selections, food menu, and special offerings. Customers should be able to discover the cafe, explore its menu, and easily contact the business without navigating complicated interfaces.', 'Designed and developed a modern, responsive cafe website concept with a warm visual identity and customer-friendly navigation. The website presents cafe highlights, coffee and food offerings, menu sections, promotional content, and contact information. The experience is designed to help visitors discover the brand and explore its offerings across desktop and mobile devices.', 'Successfully deployed a live interactive cafe website concept. Demonstrates responsive design, cafe branding, menu presentation, promotional sections, and customer enquiry pathways. No verified customer footfall, sales, revenue, or conversion metrics are available.', '["Visual Coffee & Food Menu with High-Resolution Photography","One-Click Table Reservation & Private Event Form","Google Maps Directions & Operating Hours Hub","Customer Review & Social Feed Integration"]'::jsonb, '[{"label":"_liveUrl","value":"https://divi-projects.github.io/cafe-demo/"},{"label":"_industry","value":"Cafes & Hospitality"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Table Bookings","value":"+48%"},{"label":"Direction Clicks","value":"+115%"},{"label":"Menu Views","value":"4.2k/mo"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2Fcafe-demo%2F?w=1280&h=800"]'::jsonb, false, true, true, 2)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('richie-rich-gaming-cafe-website', 'Richie Rich – Esports Gaming Lounge & Community Hub', 'Richie Rich Gaming Arena', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Faidivi265.github.io%2FCafe-demo%2F?w=1280&h=800', NULL, 'Gaming lounges and entertainment cafes need a digital presence that communicates their unique experiences, facilities, and location. Customers should be able to quickly understand the available activities, explore the venue, and find convenient ways to contact the business or plan a visit.', 'Designed and developed a modern, responsive website for Richie Rich Gaming & Cafe, bringing three entertainment experiences together: PlayStation gaming, 8-ball pool, and rooftop cafe. The website features dedicated activity sections, immersive visual presentation, venue information, Google Maps directions, and direct calling options to make discovering and visiting the venue easier.', 'Successfully deployed a live business website showcasing three core experiences: PlayStation gaming, 8-ball pool, and rooftop cafe. Includes venue location information, direct calling functionality, Google Maps navigation, and responsive website presentation. Actual customer visits, bookings, revenue, and conversion metrics have not been measured.', '["Esports Gaming Station Reservation System","Live Tournament Schedule & Leaderboard Widget","Hourly Gaming Package Calculator","Discord & Community Social Hub"]'::jsonb, '[{"label":"_liveUrl","value":"https://aidivi265.github.io/Cafe-demo/"},{"label":"_industry","value":"Cafes & Hospitality"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Weekend Slot Fill","value":"96%"},{"label":"Tournament Entries","value":"320+"},{"label":"Monthly Traffic","value":"6.5k"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2Faidivi265.github.io%2FCafe-demo%2F?w=1280&h=800"]'::jsonb, false, true, true, 3)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('ai-chatbot-demo', 'Apex Logistics – 24/7 Intelligent Customer Assistant & CRM Sync', 'Apex Logistics & Freight Hub', 'AI & Automation', '2025', '/portfolio/ai-chatbot.svg', NULL, 'Customer support teams were overwhelmed by repetitive tracking inquiries, rate requests, and delivery status calls across multiple regional hubs.', 'Deployed an AI assistant trained on proprietary route databases and pricing logic, integrated directly into WhatsApp Business and internal tracking systems.', 'Demonstrated capability to automate 85%+ of repetitive shipment tracking requests with sub-1.5s latency and seamless agent handoff.', '["Custom LLM chatbot with vector semantic search","Official WhatsApp Business API integration","Automated rate calculation and quotation generator","Instant human handoff trigger for complex freight deals"]'::jsonb, '[{"label":"Automated Queries","value":"85%+"},{"label":"Response Latency","value":"<1.5s"},{"label":"Support Deflection","value":"4.5x"}]'::jsonb, '["Python","OpenAI API","FastAPI","WhatsApp Cloud API","PostgreSQL"]'::jsonb, '[]'::jsonb, false, true, true, 3)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('local-seo-revamp', 'Kalyan Heritage – Hospitality Local SEO & Direct Booking Growth', 'Kalyan Heritage Boutique Resort', 'Digital Marketing', '2024', '/portfolio/local-seo.svg', NULL, 'High dependence on Online Travel Agencies (OTAs) paying 18–22% commissions per booking was severely eroding operating margins for this heritage boutique hotel.', 'Executed a comprehensive local visibility sprint: Google Business Profile revamp, NAP consistency across 45+ directories, and structured review generation.', 'Demonstrated local search dominance framework to capture high-intent map searches and drive direct, commission-free reservations.', '["Complete Google Business Profile optimization and geo-tagging","Local schema markup and citation distribution","Automated WhatsApp guest review collection funnel","Direct booking landing page with seasonal package promotions"]'::jsonb, '[{"label":"Direct Bookings","value":"+64%"},{"label":"Google Maps Views","value":"3.8x"},{"label":"OTA Commission Saved","value":"20%"}]'::jsonb, '["Google Search Console","Ahrefs","Schema.org","WordPress"]'::jsonb, '[]'::jsonb, false, true, true, 4)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('premium-cafe-restaurant-ordering-website', 'Premium Cafe – Digital Menu & Online Ordering Experience', 'Velvet Bean Cafe & Bistro', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2Fpremium-cafe-demo%2F?w=1280&h=800', NULL, 'Restaurants need a convenient digital platform where customers can explore menus, check food prices, customize orders, and reserve tables. Traditional websites often lack interactive ordering experiences, making it difficult for customers to move from browsing to placing an order.', 'Restaurants need a convenient digital platform where customers can explore menus, check food prices, customize orders, and reserve tables. Traditional websites often lack interactive ordering experiences, making it difficult for customers to move from browsing to placing an order.', 'Successfully deployed a live interactive restaurant website concept. Demonstrates menu discovery, categorized food browsing, cart-based ordering, WhatsApp order generation, and table reservation enquiry workflows. No verified customer orders, revenue, or conversion performance data is available.', '["Interactive QR & Online Menu System","Instant WhatsApp Direct Ordering Integration","Special Offers & Catering Event Inquiries","Fast Cloud Hosting with 99.99% Uptime"]'::jsonb, '[{"label":"_liveUrl","value":"https://divi-projects.github.io/premium-cafe-demo/"},{"label":"_industry","value":"Cafes & Hospitality"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Direct Orders","value":"+54%"},{"label":"Repeat Customers","value":"38%"},{"label":"Order Processing","value":"<2 mins"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2Fpremium-cafe-demo%2F?w=1280&h=800"]'::jsonb, false, true, true, 4)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('educonnect-educational-institute-website', 'EduConnect – Professional Academy & Admissions Portal', 'EduConnect Professional Academy', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2FInstitute-demo%2F?w=1280&h=800', NULL, 'Educational institutes need a professional digital presence to communicate their courses, admission information, faculty details, and learning opportunities. Students and parents need an accessible platform to explore academic offerings and connect with the institution.', 'Designed and developed a responsive educational institute website concept with a structured academic interface. The platform showcases educational programs, course information, institute highlights, faculty or team details, admission enquiries, and contact information. The design focuses on clear navigation, accessible content, and an engaging experience for prospective students and parents.', 'Successfully deployed a live educational website concept demonstrating responsive layouts, academic information presentation, course discovery, and admission enquiry pathways. No verified student enrolment, admission conversion, or institutional performance metrics are available.', '["Comprehensive Curriculum & Course Brochure Downloader","Lead Capture Modal with Automated Counselor Routing","Faculty Directory & Alumni Success Stories","Fast-Loading Mobile Application Portal"]'::jsonb, '[{"label":"_liveUrl","value":"https://divi-projects.github.io/Institute-demo/"},{"label":"_industry","value":"Education & Training"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Admissions Leads","value":"+92%"},{"label":"Brochure Downloads","value":"1,800+"},{"label":"Counselor Connect Rate","value":"78%"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2FEducational%20institutes%20need%20a%20professional%20digital%20presence%20to%20communicate%20their%20courses%2C%20admission%20information%2C%20faculty%20details%2C%20and%20learning%20opportunities.%20Students%20and%20parents%20need%20an%20accessible%20platform%20to%20explore%20academic%20offerings%20and%20connect%20with%20the%20institution.?w=1280&h=800"]'::jsonb, false, true, true, 5)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('performance-marketing-sprint', 'UrbanEdge – Omnichannel Paid Media Sprint & Creative Iteration', 'UrbanEdge Apparel', 'Digital Marketing', '2024', '/portfolio/performance-marketing.svg', NULL, 'Rising customer acquisition costs (CAC) and ad fatigue on Meta campaigns were producing unsustainable sub-1.8x ROAS for this apparel brand.', 'Restructured campaign ad architecture: short-form UGC video hooks, audience segment exclusions, server-side Conversion API (CAPI) tracking, and landing page A/B tests.', 'Standardized repeatable testing matrix to test multiple creative angles weekly while maintaining target blended return on ad spend.', '["Full ad account restructuring across Meta & Google Performance Max","12 weekly iterated UGC hook concepts and ad creatives","Server-side Meta Conversions API (CAPI) setup","High-velocity landing page split testing"]'::jsonb, '[{"label":"Blended ROAS","value":"4.2x"},{"label":"Customer Acq. Cost","value":"-32%"},{"label":"Revenue Growth","value":"+118%"}]'::jsonb, '["Meta Ads Manager","Google Ads","Shopify","Triple Whale"]'::jsonb, '[]'::jsonb, false, true, true, 5)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('fitzone-gym-fitness-website', 'FitZone – Elite Gym & Membership Acquisition Portal', 'FitZone Athletic Club', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2Fgym-demo%2F?w=1280&h=800', NULL, 'Fitness businesses need a strong online presence to showcase their training programs, membership plans, facilities, and trainers. Without a well-structured website, potential members may find it difficult to understand available services, compare membership options, and enquire about joining.', 'Designed and developed a modern, responsive gym website concept focused on fitness branding and member engagement. The platform presents gym facilities, workout programs, training services, membership plans, trainer information, and customer testimonials through an engaging interface. Clear calls to action encourage visitors to explore membership options and contact the gym.', 'Successfully deployed a live interactive gym website concept. Demonstrates responsive layouts, fitness program showcases, membership plan presentation, trainer profiles, and enquiry-focused navigation. No verified membership growth, revenue, or customer conversion metrics are available.', '["High-Energy Fitness Portal & Class Schedule Viewer","Membership Tier Comparison & Free Trial Pass Funnel","Trainer Profiles & Transformation Showcase","Interactive Gym Amenities Tour"]'::jsonb, '[{"label":"_liveUrl","value":"https://divi-projects.github.io/gym-demo/"},{"label":"_industry","value":"Fitness & Wellness"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Trial Signups","value":"3.1x"},{"label":"Cost Per Lead","value":"-38%"},{"label":"Member Sign-ups","value":"+65%"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2FInstitute-demo%2F?w=1280&h=800"]'::jsonb, false, true, true, 6)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('luxury-salon-beauty-wellness-website', 'Luxury Salon – Premium Beauty & Wellness Experience', 'Aura Luxury Salon & Spa', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2FSaloon-demo%2F%3Futm_source%3Dchatgpt.com?w=1280&h=800', NULL, 'Beauty salons often rely on social media and phone calls to showcase their services and manage customer enquiries. Customers may struggle to find service details, compare prices, explore previous work, and conveniently request appointments in one place.', 'Designed and developed a premium, responsive salon website concept featuring an elegant visual identity and user-friendly browsing experience. The website includes service listings, transparent pricing, a beauty gallery, before-and-after showcases, customer testimonials, appointment enquiry forms, and WhatsApp contact integration.', 'Successfully deployed a live interactive salon website concept. Features include 5 signature service categories, transparent service pricing, appointment enquiry functionality, and direct WhatsApp contact. No verified business revenue, booking conversion, or customer growth metrics are available.', '["Editorial Beauty & Wellness Digital Experience","Interactive Service Menu & Transparent Pricing Matrix","Direct WhatsApp Appointment Booking Widget","Local Geo-Targeted Search Optimization"]'::jsonb, '[{"label":"_liveUrl","value":"https://divi-projects.github.io/Saloon-demo/"},{"label":"_industry","value":"Beauty, Salon & Personal Care"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Direct Inquiries","value":"+72%"},{"label":"Mobile Engagement","value":"84%"},{"label":"Booking Speed","value":"<60s"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["/portfolio/ecommerce-ux.svg"]'::jsonb, false, true, true, 7)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;
INSERT INTO public.portfolio_projects (slug, title, client, category, year, thumbnail, live_url, challenge, solution, outcome, deliverables, metrics, technologies, gallery, is_concept, is_featured, is_published, order_index)
VALUES ('mr-yummy-fast-food-website', 'Mr. Yummy – Fast-Casual QSR Ordering Platform', 'Mr. Yummy Express Foods', 'Web & App Development', '2026', 'https://s0.wp.com/mshots/v1/https%3A%2F%2Fdivi-projects.github.io%2Fdemo%2F?w=1280&h=800', NULL, 'Local fast-food businesses need an attractive online presence where customers can easily explore food menus, discover special offers, check prices, and place orders. A simple social media presence alone may not provide a structured and convenient browsing experience.', 'Designed and developed a modern, responsive fast-food restaurant website concept for Mr. Yummy. The experience includes categorized food menus, product showcases with pricing, promotional offers, an attractive food gallery, and direct WhatsApp ordering integration to make customer enquiries and ordering more convenient.', 'Live interactive website concept successfully deployed. Includes categorized menu browsing, food product showcases, promotional sections, and WhatsApp ordering links. Business conversions, revenue impact, and customer engagement metrics have not been measured.', '["Vibrant Fast Food Ordering Experience","Combo Builder & Upsell Selection Prompts","Location Finder for Franchise Outlets","Instant Mobile Ordering via WhatsApp"]'::jsonb, '[{"label":"_liveUrl","value":"https://divi-projects.github.io/demo/"},{"label":"_industry","value":"Cafes & Hospitality"},{"label":"_serviceSlug","value":"web-app-development"},{"label":"Order Volume","value":"+68%"},{"label":"Mobile Bounce","value":"-28%"},{"label":"Peak Hour Sales","value":"+45%"}]'::jsonb, '["HTML","CSS","JavaScript","GitHub Pages"]'::jsonb, '["/portfolio/ecommerce-ux.svg"]'::jsonb, false, true, true, 8)
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, client=EXCLUDED.client, category=EXCLUDED.category, year=EXCLUDED.year, thumbnail=EXCLUDED.thumbnail, live_url=EXCLUDED.live_url, challenge=EXCLUDED.challenge, solution=EXCLUDED.solution, outcome=EXCLUDED.outcome, deliverables=EXCLUDED.deliverables, metrics=EXCLUDED.metrics, technologies=EXCLUDED.technologies, gallery=EXCLUDED.gallery, is_concept=EXCLUDED.is_concept, is_featured=EXCLUDED.is_featured, is_published=EXCLUDED.is_published, order_index=EXCLUDED.order_index;

INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('brand-identity-vs-logo-design', 'Brand Identity vs Logo Design: Why One Makes You Money and the Other Doesn’t', 'A logo is just a mark on a screen. A brand identity is an entire visual and commercial operating system that gives buyers the confidence to choose you at a premium price.', '## The $500 Logo Fallacy

Many early-stage founders believe that branding begins and ends with hiring a freelancer to draw an icon in Adobe Illustrator. Six months later, they find themselves struggling with inconsistent marketing collateral, mismatched website fonts, and pitch decks that look amateurish.

A **logo** is an identifier — a signature at the bottom of a document. A **brand identity** is the entire visual and verbal operating system through which your market perceives your competence.

### What Comprises a True Brand Identity System?

1. **Typographic Hierarchy:** Carefully chosen typefaces and proportional scale rules that ensure legibility across billboards, mobile screens, and printed contracts.
2. **Color Palette & Semantic Tokens:** Primary brand colors accompanied by accessible functional tokens for UI states (success, warning, error, active surfaces).
3. **Tone of Voice & Messaging Architecture:** The vocabulary, pacing, and perspective your company uses across email, advertising, and support documentation.
4. **Component Design Tokens:** Spacing systems, border radius rules, and iconography guidelines that ensure every digital touchpoint feels authored by the same cohesive organization.

When your brand identity is systematic, you stop rebuilding assets from scratch for every campaign — saving hundreds of engineering and design hours each quarter.', '/brand-logo-white-bg.png', 'Growmybizz Team', '4 min read', '["Branding","Design Systems","Strategy"]'::jsonb, true, '2026-10-28T21:20:04.514423+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;
INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('why-your-website-is-not-generating-leads', 'Why Your Website Is Not Generating Leads (And What to Fix First)', 'Most business websites look fine but convert poorly. Here are the most common structural and messaging problems — and a practical order to fix them.', '## The Conversion Problem Nobody Talks About

Most business owners believe that website traffic is the only metric that matters. They spend heavily on Google Ads, Meta campaigns, and SEO agencies, only to watch thousands of visitors arrive on their homepage and leave within twenty seconds without filling out a form or picking up the phone.

The natural reaction is often to blame the traffic: "The leads are low quality." But in eight out of ten audits we conduct at Growmybizz, the problem isn’t the traffic source — it is the post-click experience.

### 1. Your Value Proposition Is Buried in Jargon

When a potential client lands on your website, you have approximately five seconds to answer three fundamental questions:

1. **What do you do?**
2. **Who is it for?**
3. **What makes you a better choice than the alternative?**

If your homepage opens with vague corporate claims like *"Transforming digital paradigms for tomorrow''s enterprises,"* your visitor has learned nothing. Be direct. If you build custom logistics software for freight forwarders, say: *"We build custom freight management software that cuts shipment delays by 40%."*

### 2. Too Many Calls to Action

A website that offers five different options on the first screen guarantees decision fatigue:
- "Download our whitepaper"
- "Schedule a consultation"
- "Subscribe to our newsletter"
- "Watch the video"
- "Read our case studies"

When presented with too many paths, visitors choose the easiest one: clicking the back button. Every key page should have **one primary action** and at most **one secondary action** for visitors who are earlier in the evaluation cycle.

### 3. Missing Commercial Proof

Enterprise buyers and discerning consumers don’t buy based on promises; they buy based on proof. If your testimonials are anonymous ("Great service! — John D.") or your case studies omit metrics and scope, trust evaporates.

Show specific results. State the client’s industry, explain the exact challenge you resolved, and quantify the outcome wherever possible.', '/brand-logo-white-bg.png', 'Growmybizz Team', '5 min read', '["Web Development","Conversion Optimization","Strategy"]'::jsonb, true, '2026-10-28T21:20:04.514423+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;
INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('seo-for-small-businesses-what-actually-works', 'SEO for Small Businesses: What Actually Works in 2025', 'SEO advice is full of conflicting information. This is a grounded look at where small businesses should focus their SEO effort to see real results.', '## Stop Chasing 2018 SEO Tactics

Search Engine Optimization has undergone a seismic shift over the last eighteen months. The old playbook — stuffing keywords into 500-word blog posts, purchasing low-tier backlinks on forum directories, and spinning generic FAQ accordions — is actively penalized by modern ranking algorithms.

Search engines now evaluate content using **Information Gain**: Does this page provide unique, verifiable insight, or does it merely repeat what twenty other articles have already published?

### The Four Fundamentals That Drive Commercial Inquiries

#### 1. Target High-Intent "Commercial" Keywords First
Ranking #1 for an informational query like "what is digital marketing" sounds impressive until you realize that 99% of searchers are college students writing essays.

Instead, prioritize high-commercial-intent search queries:
- *"[Service] agency for [specific industry]"*
- *"[Service] cost and timeline breakdown"*
- *"[City / Region] B2B web development company"*

These searchers have an active budget, an urgent business requirement, and an immediate decision timeline.

#### 2. Build Authoritative Topic Clusters
Rather than writing disjointed posts, group your content into logical topic clusters. For example, if you offer AI Automation:
- **Pillar Page:** Complete Guide to AI Workflow Automation for Business
- **Cluster 1:** Automating CRM Lead Qualification with Webhooks
- **Cluster 2:** How to Connect WhatsApp Business API to Google Sheets
- **Cluster 3:** Customer Support Automation Cost vs ROI Analysis

Each cluster article links back to the pillar page, signaling deep contextual expertise to search engine crawlers.

#### 3. Core Web Vitals and Mobile Performance
Google’s mobile-first index means your desktop site is practically secondary. If your mobile page load speed exceeds 2.5 seconds or shifts layout unexpectedly while loading, search algorithms lower your organic priority.

Every millisecond shaved off your First Contentful Paint directly protects your organic rank.', '/brand-logo-white-bg.png', 'Growmybizz Team', '4 min read', '["SEO","Organic Growth","Digital Marketing"]'::jsonb, true, '2026-10-28T21:20:04.514423+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;
INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('how-to-brief-a-designer-without-wasting-time', 'How to Brief a Designer Without Wasting Time', 'A poor brief costs more in revisions and frustration than in fees. Here is a clear format for briefing design work that gets better results.', '## The Real Cost of a Vague Project Brief

The single greatest source of friction, timeline slippage, and budget overruns in agency engagements isn’t technical complexity — it is ambiguity in the initial project brief.

When a client states: *"We want a clean, modern website that pops,"* what does that actually mean? To an engineer, "clean" means minimal JavaScript and fast load times. To a designer, it might mean monochrome Swiss typography. To a founder, it might mean bold neon accents and parallax 3D animations.

### The 5 Elements of an Ironclad Agency Brief

#### 1. Business Context & The Problem Statement
Don’t just describe the deliverable; describe the business problem you are paying to solve:
- **Poor Brief:** "We need a redesign of our checkout page."
- **Effective Brief:** "Our current mobile checkout has a 64% abandonment rate at the payment selection stage, costing an estimated $18k in lost revenue per month."

#### 2. Audience Segmentation & Decision Triggers
Who are the exact stakeholders visiting this asset?
- What are their immediate technical anxieties?
- What objections do they usually raise during sales calls?
- What alternatives are they evaluating right now?

#### 3. Concrete Functional Requirements vs "Nice-to-Haves"
Differentiate between mandatory launch criteria and future roadmap items. A clear scope boundary protects your launch date from scope creep.

#### 4. Reference Benchmarks (With Specific Annotations)
Share 3–4 references of existing digital products you admire, but always annotate *what specifically* you like about each:
- *"Site A: We love the clear comparison table on the pricing page."*
- *"Site B: We appreciate the concise microcopy in the onboarding wizard."*

#### 5. Measurable Success Metrics
Define how both teams will know the project was a commercial success 90 days after going live.', '/brand-logo-white-bg.png', 'Growmybizz Team', '6 min read', '["Project Management","Design","Client Guide"]'::jsonb, true, '2026-10-28T21:20:04.514423+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;
INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('ai-automation-for-small-business-practical-guide', 'AI Automation for Small Businesses: Where to Start Without Breaking the Bank', 'You don’t need an in-house machine learning team to benefit from AI. Here are three practical automation pipelines you can deploy in days to reclaim 10+ hours every week.', '## The AI Hype vs Operational Reality

Every tech publication is filled with breathless predictions about artificial intelligence replacing entire industries. But for practical business owners running agencies, retail operations, and professional service firms, the question isn’t about theoretical futures — it is about practical efficiency today.

Where can you deploy automated workflows right now that deliver an immediate, measurable return on investment without hiring expensive data scientists?

### Pipeline 1: Automated Lead Enrichment & Notification
When an inquiry arrives through your contact form:
1. A webhook sends the lead’s email domain to an enrichment API to identify company size, industry, and headquarters.
2. An AI agent summarizes the project description and assigns a priority score (Tier 1, Tier 2, Tier 3).
3. The lead is posted directly into your team’s Slack or WhatsApp channel with a pre-drafted response ready for one-click approval.

**Time Saved:** 45 minutes per inquiry; zero missed high-value opportunities.

### Pipeline 2: Customer FAQ & Appointment Qualification
Instead of having sales reps answer repetitive questions about pricing tiers, location availability, and project minimums:
1. Deploy an assistant trained strictly on your published documentation.
2. The bot answers initial queries and qualifies the client’s budget.
3. If qualified, it automatically generates a calendar booking link.

### Pipeline 3: Multi-Platform Content Repurposing
If you produce video or audio content:
1. Automatically transcribe the file using speech-to-text models.
2. Generate an SEO-optimized blog summary, an email newsletter teaser, and three LinkedIn discussion points.
3. Queue the drafts in your CMS for editorial review.', '/brand-logo-white-bg.png', 'Growmybizz Team', '5 min read', '["AI Automation","Operations","Productivity"]'::jsonb, true, '2026-10-28T21:20:04.514423+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;
INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('choosing-between-project-based-and-retainer-engagements', 'Choosing Between Project-Based and Retainer Engagements', 'How should you structure digital agency work — fixed projects or ongoing retainers? The right answer depends on what you actually need.', '# Choosing Between Project-Based and Retainer Engagements

When working with a digital agency, you will typically choose between a fixed-scope project or an ongoing retainer. Each structure has advantages — and the right choice depends on your situation, not a general rule.

## Project-based engagements

Best when:
- The scope is clearly defined (a website, a brand, a campaign)
- You need a specific deliverable with a clear end point
- You want cost certainty

Risks:
- Out-of-scope requests create friction
- Post-project support may not be included
- Good agencies may be harder to re-engage quickly if you delay the next project

## Retainer engagements

Best when:
- The work is ongoing (social media, SEO, content, support)
- Volume and priorities shift month to month
- You want a team that builds context and improves over time

Risks:
- Easy to drift without clear goals and reporting
- Measuring value requires agreed KPIs upfront
- Minimum useful commitment is often higher than a single project

## The hybrid approach

Many good agency relationships start with a defined project to build trust, then transition to a retainer for ongoing work. This lets both sides test the relationship before committing to a longer arrangement.

Whatever structure you choose, agree deliverables, KPIs, reporting cadence and termination terms in writing before work begins.', '/brand-logo-white-bg.png', 'Growmybizz Team', '5', '["agency","retainer","project management","digital strategy"]'::jsonb, true, '2026-10-29T03:35:37.416275+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;
INSERT INTO public.articles (slug, title, excerpt, content_markdown, cover_image, author, read_time, tags, is_published, published_at)
VALUES ('where-ai-adds-real-value-for-small-businesses', 'Where AI Adds Real Value for Small Businesses (And Where It Does Not)', 'AI tools can genuinely help small businesses — but not everywhere. A practical look at where the return is real and where the hype outpaces the result.', '# Where AI Adds Real Value for Small Businesses

AI tools have improved significantly. Many are now genuinely useful for small businesses. But the gap between what AI is marketed as and what it actually delivers well is still meaningful.

## Where AI genuinely helps

**Content drafting and editing**
AI assistants are good at generating first drafts, summarising long documents, rewriting for tone and checking grammar. They save time in the drafting stage. They do not replace a skilled writer, but they reduce the blank-page problem.

**Customer support automation**
A well-configured AI chatbot handling FAQ queries — order status, opening hours, common questions — can reduce support volume meaningfully without frustrating customers, provided the scope is clear and there is a human escalation path.

**Data processing and summarisation**
If you have data in spreadsheets or reports that you spend time manually reviewing, AI can often summarise, categorise and extract patterns faster than a human.

**Code assistance for non-developers**
AI coding tools allow people with basic technical knowledge to build small automations, scripts and integrations that previously required a developer.

## Where AI disappoints

**Strategy and original thinking**
AI produces plausible-sounding output. "Plausible" and "correct" or "strategic" are different things. Decisions that matter should not be delegated to a tool that cannot be accountable for them.

**Relationship-dependent work**
Sales, negotiation and anything that depends on genuine human trust and judgement is not a good candidate for automation.

**Replacing specialised expertise**
AI can assist experts. It is not a reliable substitute for them in high-stakes contexts.

Start with one AI use case, test it properly, and expand from evidence — not enthusiasm.', '/brand-logo-white-bg.png', 'Growmybizz Team', '6', '["AI","automation","small business","productivity"]'::jsonb, true, '2026-11-02T17:21:12.404859+00:00')
ON CONFLICT (slug) DO UPDATE SET title=EXCLUDED.title, excerpt=EXCLUDED.excerpt, content_markdown=EXCLUDED.content_markdown, cover_image=EXCLUDED.cover_image, author=EXCLUDED.author, read_time=EXCLUDED.read_time, tags=EXCLUDED.tags, is_published=EXCLUDED.is_published;

INSERT INTO public.page_content (id, data)
VALUES ('hero_slides', '[{"id":"h1","badge":"Full-Service Digital Agency","heading":"We turn digital ideas\ninto growth.","ctaPrimary":{"href":"/contact","label":"Start a Project"},"subheading":"Web, design, marketing, content and AI — built around one goal: your business growing online.","ctaSecondary":{"href":"/portfolio","label":"View Our Work"}},{"id":"h2","badge":"Connected Digital Services","heading":"One partner.\nEvery digital need.","ctaPrimary":{"href":"/services","label":"Explore Services"},"subheading":"Stop coordinating separate vendors. Get a single team that plans, builds and grows your digital presence.","ctaSecondary":{"href":"/process","label":"Our Process"}},{"id":"h3","badge":"AI & Automation Ready","heading":"Future-proof your\nbusiness today.","ctaPrimary":{"href":"/services/ai-automation","label":"See AI Services"},"subheading":"From intelligent chatbots to workflow automation — we integrate AI where it creates real value.","ctaSecondary":{"href":"/insights","label":"Read Insights"}}]'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('legal_accessibility', '{"title":"Accessibility Statement","content":"## 1. Our Commitment\nGrowmybiz24 is firmly dedicated to ensuring digital accessibility for all users, including individuals with visual, motor, auditory, cognitive, or neurological disabilities. We continuously audit and refine our digital experiences to align with the Web Content Accessibility Guidelines (WCAG) 2.1 Level AA.\n\n## 2. Measures We Implement\nTo support accessibility across our website and client deliverables:\n- We employ semantic HTML5 markup to ensure full screen-reader compatibility.\n- We maintain strong color contrast ratios across dark and light design components.\n- We ensure full keyboard navigation support across all modal dialogs, navigation menus, and form inputs.\n- We provide clear focus indicators and meaningful ARIA attributes where applicable.\n- We use descriptive alternative text for all informational and functional images.\n\n## 3. Ongoing Review & Feedback\nAccessibility is an ongoing journey. If you experience any barrier accessing any section of the Growmybiz24 website, or have suggestions for enhancement, please notify our accessibility lead at growmybizz.team@gmail.com. We review and address accessibility tickets within 3 business days."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('legal_cookie-policy', '{"title":"Cookie Policy","content":"## 1. What Are Cookies\nCookies are small text files placed on your computer or mobile device when you visit websites. They help websites remember preferences, understand user interactions, and improve navigation efficiency.\n\n## 2. Types of Cookies We Use\n- **Strictly Necessary Cookies:** Essential for the core operation of our platform, including admin authentication sessions, security CSRF protection, and load balancing.\n- **Performance & Analytics Cookies:** Help us anonymously understand which pages are visited most frequently, average session lengths, and user journeys so we can optimize performance.\n- **Functional Cookies:** Remember user choices (such as UI theme preferences and pre-filled inquiry parameters).\n\n## 3. Managing Cookie Preferences\nYou can control or disable cookies at any time through your browser settings (Chrome, Safari, Firefox, Edge). Please note that disabling essential cookies may impact the functionality and responsiveness of certain interactive website features.\n\n## 4. Third-Party Analytics\nWe may use trusted third-party analytics services (such as Google Analytics) that use cookies to collect aggregated, non-personally identifiable diagnostic data.\n\n## 5. Updates to This Policy\nWe may periodically update this Cookie Policy to reflect changes in our operational or legal requirements. Check back regularly for updates."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('legal_disclaimer', '{"title":"Disclaimer","content":"## 1. General Website Information\nThe information provided by Growmybiz24 on this website is for general informational and marketing purposes only. While we endeavor to keep all information, service descriptions, and case study metrics accurate and current, we make no express or implied warranties regarding completeness, reliability, or availability.\n\n## 2. Case Studies & Performance Results\nAny metrics, conversion improvements, ROI estimations, or performance outcomes highlighted in case studies, testimonials, or marketing materials represent specific historical client results. They do not constitute a guarantee of identical outcomes for future projects, as individual commercial success depends on industry factors, marketing budgets, market fit, and client execution.\n\n## 3. Third-Party Integrations & Links\nOur website and client deliverables may integrate with or link to third-party services, APIs, payment gateways, and software libraries (e.g., Supabase, Vercel, Razorpay, Google Cloud). Growmybiz24 is not responsible for any downtime, terms modifications, or policy violations stemming from external third-party providers.\n\n## 4. Professional Advice Disclaimer\nThe content presented across our blog, insights, and website should not be construed as legal, tax, or formal investment advice. Clients should consult their own qualified advisors for specific legal and financial determinations."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('legal_privacy-policy', '{"title":"Privacy Policy","content":"## 1. Who We Are\nGrowmybiz24 (\"we\", \"us\", \"our\") is a full-service digital agency providing web development, UI/UX design, performance marketing, content creation, and AI workflow automation. Our primary contact email is growmybizz.team@gmail.com.\n\nThis Privacy Policy explains how we collect, use, store, process, and safeguard your personal information when you browse our website, book consultations, or submit inquiries.\n\n## 2. Information We Collect\nWe collect personal information that you voluntarily provide to us when you express an interest in obtaining information about our services or launch a project:\n- **Contact Details:** Full name, business email, phone/WhatsApp number, company name, and location.\n- **Project Information:** Project briefs, target budgets, timelines, technical specifications, and uploaded assets.\n- **Automated Technical Data:** IP address, browser type, device information, operating system, and referral URLs collected via anonymous analytics cookies.\n\n## 3. How We Use Your Information\nWe use personal information collected via our website for legitimate commercial and client-servicing purposes:\n- To evaluate project briefs, prepare proposals, and respond promptly to contact inquiries.\n- To execute contractual services, milestones, and deliverables agreed in our Statements of Work (SOW).\n- To transmit transactional communications, project updates, and payment invoices.\n- To protect our digital assets, enforce our terms, and maintain web security.\n\n## 4. Legal Basis for Processing\nWe process personal data in compliance with applicable data protection laws under the following legal bases:\n- **Consent:** Where you provide explicit permission through inquiry submissions or newsletter signups.\n- **Contract Performance:** Where processing is required to deliver requested agency services.\n- **Legitimate Interests:** To improve our services, prevent fraud, and optimize our digital experience.\n\n## 5. Data Retention & Security\nWe retain personal data only for as long as necessary to fulfill the purposes outlined in this policy or as required by statutory accounting and corporate tax regulations (typically up to 7 years for financial records and 24 months for general inquiries). We implement industry-standard encryption, SSL/TLS, and strict access controls.\n\n## 6. Your Rights\nDepending on your applicable jurisdiction, you have the right to:\n- Request access to and a copy of your personal data.\n- Request rectification of inaccurate personal records.\n- Request erasure (\"right to be forgotten\") of your data where lawful.\n- Object to or request restrictions on certain types of processing.\n\nTo exercise any of these rights, contact our Data Protection Team at growmybizz.team@gmail.com."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('legal_refund-policy', '{"title":"Refund Policy","content":"## 1. Milestone-Based Service Framework\nGrowmybiz24 operates as a professional digital agency providing customized creative, engineering, and marketing services. Because all work is bespoke and entails dedicated engineering and creative hours, services are structured with milestone-based approvals.\n\n## 2. Milestone Approvals & Non-Refundability\nOnce a milestone has been reviewed, approved, and delivered (e.g., initial UI designs approved, frontend milestone completed, or staging deployment accepted), the fee corresponding to that milestone is deemed earned and non-refundable.\n\n## 3. Project Cancellation & Prorated Settlement\nIf a client chooses to terminate a contract prior to completion:\n- The client must notify Growmybiz24 in writing.\n- Any completed milestones and unbilled billable hours executed up to the official termination date will be invoiced and deducted from any advance retainers.\n- Any remaining unused advance retainer for uncommenced project phases will be refunded within 14 business days.\n\n## 4. Defect Remediation & Warranty\nWe provide a 30-day post-launch warranty period on all custom software builds. Any functional bugs or deviations from the signed Statement of Work discovered during this period will be rectified at zero additional cost to the client.\n\n## 5. Contact Regarding Inquiries\nFor questions or clarifications regarding our refund and billing processes, please contact our billing department at growmybizz.team@gmail.com."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('legal_terms-of-service', '{"title":"Terms of Service","content":"## 1. Acceptance of Terms\nBy accessing or using the Growmybiz24 website and contracting our professional digital services, you confirm that you have read, understood, and agree to be bound by these Terms of Service.\n\n## 2. Scope of Services & SOW\nAll engagements, deliverables, delivery timelines, revisions, and payment schedules are governed by an individual Statement of Work (SOW) or written project proposal formally executed between Growmybiz24 and the client before project kickoff.\n\n## 3. Intellectual Property Rights\n- **Client Materials:** Clients retain all pre-existing intellectual property, trademarks, trade secrets, and content provided to Growmybiz24 for project execution.\n- **Delivered Deliverables:** Upon full and final settlement of all agreed milestone payments, the client receives exclusive commercial ownership rights to all bespoke designs, codebases, and custom digital assets created for their project.\n- **Proprietary Frameworks:** Growmybiz24 retains rights to proprietary libraries, internal scaffolding, starter boilerplates, and reusable code modules incorporated into project workflows.\n\n## 4. Payment Terms & Invoicing\nUnless agreed otherwise in writing, project engagements are conducted under a milestone billing model. Work commences upon receipt of the agreed upfront deposit. Failure to make milestone payments within the agreed invoicing period may result in a temporary suspension of project development.\n\n## 5. Client Obligations\nThe client agrees to provide timely feedback, required third-party credentials (hosting, domains, API keys), and digital content necessary for milestone progression. Delays in feedback exceeding 14 business days may result in schedule adjustments.\n\n## 6. Limitation of Liability\nIn no event shall Growmybiz24, its directors, developers, or affiliates be liable for any indirect, incidental, consequential, special, or exemplary damages arising out of the use or inability to use our deliverables, including loss of profits, data loss, or business interruption."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('orbit_config', '{"nodes":[{"id":"full-stack-dev","sub":"Modern Websites & Applications","icon":"Code2","size":"md","color":"#3B82F6","label":"Web & App Development"},{"id":"ai-agents","sub":"Smart Tools & Workflows","icon":"Bot","size":"md","color":"#A855F7","label":"AI & Automation"},{"id":"growth-marketing","sub":"Meta & Google ROAS","icon":"TrendingUp","size":"lg","color":"#F97316","label":"Performance Ads"},{"id":"ui-ux","sub":"Creative Digital Experiences","icon":"Palette","size":"md","color":"#EC4899","label":"Design & Branding"},{"id":"mvp-sprint","sub":"Video, Graphics & Socials","icon":"Zap","size":"sm","color":"#EAB308","label":"Content & Media"},{"id":"cloud-scale","sub":"Strategy, Technology & Scale","icon":"Globe","size":"sm","color":"#06B6D4","label":"Business Growth"}],"centerLabel":"Growmybiz24","centerSubtitle":"Ideas to Impact."}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('page_visibility', '{"about":true,"audit":false,"portal":false,"contact":true,"process":true,"insights":true,"services":true,"aiCopilot":false,"estimator":false,"portfolio":true,"legalTerms":true,"valueProps":true,"beforeAfter":false,"legalRefund":true,"homeAuditBar":false,"legalCookies":true,"legalPrivacy":true,"startProject":true,"testimonials":false,"homeEstimator":false,"legalDisclaimer":true,"legalAccessibility":true}'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('process_steps', '[{"id":"ps-1","icon":"Search","title":"Discover","number":"01","details":["Stakeholder interviews","Goals and KPI alignment","Competitor and market context","Technical requirements gathering"],"description":"We start by understanding your business goals, audience, competitive context and technical requirements before any solution is proposed."},{"id":"ps-2","icon":"ClipboardList","title":"Plan","number":"02","details":["Scope of work document","Milestone and payment schedule","Deliverable definitions","Change-request process agreed"],"description":"Every engagement gets a clear scope document — deliverables, assumptions, milestones, timeline and payment terms agreed before work begins."},{"id":"ps-3","icon":"Figma","title":"Design","number":"03","details":["Wireframes and information architecture","Visual design and brand alignment","Prototype review and sign-off","Content planning"],"description":"Structure, visual direction and content brought together in a reviewable format before production begins. Fewer surprises at build stage."},{"id":"ps-4","icon":"Code2","title":"Build","number":"04","details":["Development against approved designs","Regular progress updates","Integrations and configuration","Internal QA and testing"],"description":"Development, content production or campaign setup executed against the agreed specification with regular progress updates."},{"id":"ps-5","icon":"CheckCircle","title":"Review","number":"05","details":["Structured feedback process","Revision rounds as agreed in scope","Client sign-off on each deliverable","Pre-launch checklist"],"description":"Structured review rounds with clear feedback channels. We refine until the deliverable meets the agreed acceptance criteria."},{"id":"ps-6","icon":"PackageCheck","title":"Handover","number":"06","details":["All files delivered in agreed formats","Handover documentation","Credentials and access transferred","Support arrangements confirmed"],"description":"Clean delivery with all assets, documentation, credentials and training needed to operate what we have built."}]'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('stats', '[{"id":"stat-1","label":"Services Offered","value":"6","suffix":"+","description":"Disciplines across web, design, marketing, content, AI and operations"},{"id":"stat-2","label":"Service Offerings","value":"30","suffix":"+","description":"Specific service items across all six disciplines"},{"id":"stat-3","label":"Process Steps","value":"6","description":"Clear discovery-to-handover stages for every project"},{"id":"stat-4","label":"Average ROAS Delivered","value":"4.2","suffix":"x","description":"Measured across performance marketing client sprints"}]'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('team_members', '[{"id":"tm-1","bio":"Passionate about building digital solutions, helping businesses grow and turning ideas into reality. Specialized in full-stack web platforms, conversion funnels, and modern AI automation.","name":"Divyansh Gupta","role":"Founder, CEO & CTO","avatar":"https://yklivkbyrbbmnltlmawk.supabase.co/storage/v1/object/public/growmybizz-media/uploads/1793247001414_latest.jpg","linkedin":"https://linkedin.com/in/growmybiz24","instagram":"https://instagram.com/growmybiz24","showLinkedin":true,"showInstagram":true},{"id":"tm-2","bio":"Specialist in modern design systems, conversion-driven landing pages, and intuitive user experiences for B2B SaaS and D2C brands.","name":"Swati Yadav","role":"Co-Founder & COO","avatar":"https://yklivkbyrbbmnltlmawk.supabase.co/storage/v1/object/public/growmybizz-media/uploads/swati-yadav-avatar.svg","linkedin":"https://linkedin.com/in/growmybiz24","instagram":"https://instagram.com/growmybiz24","showLinkedin":true,"showInstagram":true}]'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();
INSERT INTO public.page_content (id, data)
VALUES ('value_props', '[{"id":"vp-1","icon":"GitMerge","title":"Connected Delivery","description":"Technical, creative and growth services coordinated around one goal — not handed off between separate vendors."},{"id":"vp-2","icon":"ClipboardCheck","title":"Clear Scopes","description":"Documented deliverables, assumptions, timelines and review points before any work begins."},{"id":"vp-3","icon":"Scale","title":"Practical Choices","description":"Recommendations matched to your stage, budget and capacity — not the solution that suits us best."},{"id":"vp-4","icon":"TrendingUp","title":"Long-Term Mindset","description":"We build for your future, not just the brief. Support beyond launch when included in the engagement."}]'::jsonb)
ON CONFLICT (id) DO UPDATE SET data=EXCLUDED.data, updated_at=now();

INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/', 'Growmybiz24 | Digital Solutions for a Bigger Tomorrow', 'Growmybiz24 is a premier digital agency specializing in performant web development, modern branding, digital marketing, and AI automation.', '/brand-logo-white-bg.png', '["Growmybiz24","Digital Agency India","Web Development Company","UI UX Design Agency","Performance Marketing ROAS","AI Automation Agency","Full Stack Agency New Delhi"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();
INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/about', 'About Growmybiz24 | Meet Our Team & Engineering Philosophy', 'Meet the team behind Growmybiz24. We are a connected team of engineers, designers, and growth strategists passionate about building scalable digital solutions.', 'https://yklivkbyrbbmnltlmawk.supabase.co/storage/v1/object/public/growmybizz-media/uploads/1793354039171_a_clean_graphic_logo_on_a_tran.png', '["About Growmybiz24","Divyansh Gupta","Digital Agency Founders","Agency Philosophy"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();
INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/contact', 'Contact Us | Start Your Project with Growmybiz24', 'Get in touch with the Growmybiz24 leadership team. Let us turn your vision into scalable digital revenue.', '/brand-logo-white-bg.png', '["Hire Growmybiz24","Start Web Project","Agency Consultation","New Delhi Web Agency"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();
INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/insights', 'Insights & Technology Blog | Growmybiz24', 'Practical guides and deep-dives on modern web architecture, digital marketing conversion rate optimization, and AI automation.', '/brand-logo-white-bg.png', '["Digital Growth Blog","AI for Small Business","Web Engineering Articles","Conversion Optimization","Retainer vs Project"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();
INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/portfolio', 'Portfolio & Case Studies | Growmybiz24', 'Discover our proven track record of architecting digital products, e-commerce solutions, and scalable enterprise designs.', '/brand-logo-white-bg.png', '["Growmybiz24 Case Studies","E-commerce Architecture","B2B SaaS UI UX","Brand Identity Showcase","AI Chatbot Solutions","Client Results"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();
INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/process', 'Our Delivery Framework | Transparent, Agile & Measured — Growmybiz24', 'Discover how Growmybiz24 delivers from initial discovery and blueprinting to sprints, QA, and scalable launch with zero hidden surprises.', '/brand-logo-white-bg.png', '["Agency Process","Digital Product Delivery","Agile Sprint Framework","Client Collaboration"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();
INSERT INTO public.seo_metadata (route_path, meta_title, meta_description, og_image, keywords)
VALUES ('/services', 'Services | Growmybiz24 Digital Solutions', 'Explore our high-performance digital services: Web & App Development, Design & Branding, Digital Marketing, AI Automation, and Content Production.', '/brand-logo-white-bg.png', '["Web & App Development","Design and Branding","Digital Marketing Agency","AI Automation Workflows","Content Production","Full Stack Digital Services"]'::jsonb)
ON CONFLICT (route_path) DO UPDATE SET meta_title=EXCLUDED.meta_title, meta_description=EXCLUDED.meta_description, og_image=EXCLUDED.og_image, keywords=EXCLUDED.keywords, updated_at=now();

INSERT INTO public.site_settings (id, site_name, tagline, description, email, phone, address, whatsapp_number, whatsapp_url, social)
VALUES ('global', 'Growmybiz24', 'Digital Solutions for a Bigger Tomorrow', 'Full-service digital agency — web, design, marketing, content and AI services for businesses that want to grow.', 'hello@growmybiz24.com', '+91 72908 84480', 'New Delhi, India (Global Delivery)', '+91 72908 84480', 'https://wa.me/917290884480?text=Hi%20Growmybiz24%20team,%20I%20would%20like%20to%20discuss%20a%20new%20project.', '{"twitter":"https://x.com/growmybiz24","youtube":"https://youtube.com/@growmybiz24","linkedin":"https://linkedin.com/company/growmybiz24","instagram":"https://instagram.com/growmybiz24","_visibility":{"twitter":false,"youtube":false,"linkedin":false,"instagram":false}}'::jsonb)
ON CONFLICT (id) DO UPDATE SET site_name=EXCLUDED.site_name, tagline=EXCLUDED.tagline, description=EXCLUDED.description, email=EXCLUDED.email, phone=EXCLUDED.phone, address=EXCLUDED.address, whatsapp_number=EXCLUDED.whatsapp_number, whatsapp_url=EXCLUDED.whatsapp_url, social=EXCLUDED.social, updated_at=now();

-- ==============================================================================
-- Storage Bucket & Policies (growmybizz-media)
-- ==============================================================================
DO $$
BEGIN
    INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    VALUES (
        'growmybizz-media',
        'growmybizz-media',
        true,
        26214400,
        ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/svg+xml', 'image/avif', 'image/gif', 'image/x-icon']::text[]
    )
    ON CONFLICT (id) DO UPDATE SET
        public = EXCLUDED.public,
        file_size_limit = EXCLUDED.file_size_limit,
        allowed_mime_types = EXCLUDED.allowed_mime_types;
EXCEPTION
    WHEN undefined_table OR insufficient_privilege THEN
        RAISE NOTICE 'Skipping storage.buckets upsert (insufficient privilege or missing table).';
END $$;

DO $$
BEGIN
    -- RLS is already enabled by default on storage.objects in hosted Supabase;
    -- running ALTER TABLE storage.objects raises SQLSTATE 42501 for non-owner roles.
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
        RAISE NOTICE 'Skipping storage.objects policy DDL (insufficient privilege or missing table). Public bucket CDN and service_role access remain active.';
END $$;
