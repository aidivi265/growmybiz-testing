import type { Metadata } from 'next';
import Link from 'next/link';
import Image from 'next/image';
import { ArrowRight, Users, Target, Compass, Sparkles } from 'lucide-react';
import { siteConfig } from '@/data';
import { notFound } from 'next/navigation';
import { fetchTeamMembers, fetchValueProps, fetchSiteSettings, fetchPageCopy, fetchPageVisibility } from '@/lib/dal';
import { Section, SectionHeader, Card, Breadcrumb } from '@/components/ui';
import { Icon } from '@/components/Icon';
import { SYNE_FONT } from '@/lib/fonts';

export const metadata: Metadata = {
  title: 'About Us | Leadership, Engineering Culture & Mission',
  description: 'Led by Founder, CEO & CTO Divyansh Gupta — Growmybiz24 builds full-stack web platforms, UI/UX systems, SEO growth engines, and AI automation.',
  alternates: {
    canonical: '/about',
  },
  openGraph: {
    title: 'About Us | Leadership, Engineering Culture & Mission | Growmybiz24',
    description: 'Led by Founder, CEO & CTO Divyansh Gupta — Growmybiz24 builds full-stack web platforms, UI/UX systems, SEO growth engines, and AI automation.',
    url: '/about',
    type: 'website',
    images: [
      {
        url: '/brand-logo-white-bg.png',
        width: 1200,
        height: 630,
        alt: 'Growmybiz24 Leadership & Mission',
      },
    ],
  },
};

const DEFAULT_ABOUT = {
  story_heading: 'The opportunity: make digital execution simpler.',
  story_body:
    'Digital growth is fragmented. Businesses need a connected digital presence — but often coordinate separate providers, tools and workflows that do not speak to each other.\n\nGrowmybiz24 was created to solve that. One team, connected across web, design, marketing, content and AI. The same strategic context applied across every service.\n\nWe are building this the right way: starting focused, proving capability through real work, and expanding with evidence rather than promises.',
  mission: 'To engineer transparent, measurable digital solutions that scale businesses sustainably.',
};

export const revalidate = 60;

export default async function AboutPage() {
  const [members, values, settings, aboutCopy, visibility] = await Promise.all([
    fetchTeamMembers(),
    fetchValueProps(),
    fetchSiteSettings(),
    fetchPageCopy('about_content', DEFAULT_ABOUT),
    fetchPageVisibility(),
  ]);

  if (visibility.about === false) {
    notFound();
  }

  const storyParagraphs = (aboutCopy.story_body || DEFAULT_ABOUT.story_body)
    .split('\n\n')
    .filter(Boolean);

  const aboutJsonLd = {
    '@context': 'https://schema.org',
    '@type': 'AboutPage',
    url: 'https://growmybiz24.com/about',
    name: 'About Growmybiz24',
    mainEntity: {
      '@type': 'Organization',
      name: settings?.siteName || siteConfig.siteName,
      url: 'https://growmybiz24.com',
      email: settings?.email || siteConfig.email,
      telephone: settings?.phone || siteConfig.phone,
      founder: members.map((m) => ({
        '@type': 'Person',
        name: m.name,
        jobTitle: m.role,
        description: m.bio,
      })),
    },
  };

  return (
    <>
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(aboutJsonLd) }}
      />
      {/* ── Page Header ── */}
      <div
        className="pt-24 pb-14 relative overflow-hidden"
        style={{ background: 'linear-gradient(135deg, #0F1C31 0%, #1A2B4A 55%, #243B66 100%)' }}
      >
        <div className="absolute inset-0 dot-bg-dark" />
        <div className="relative z-10 max-w-7xl mx-auto px-4 sm:px-6 lg:px-10">
          <Breadcrumb dark items={[{ label: 'Home', href: '/' }, { label: 'About Us' }]} />
          <div className="mt-7 max-w-3xl">
            <span className="section-label block mb-4">About us</span>
            <h1
              style={{
                fontFamily: SYNE_FONT,
                fontSize: 'clamp(2.2rem, 5vw, 3.4rem)',
                fontWeight: 800,
                color: '#fff',
                lineHeight: 1.05,
                letterSpacing: '-0.03em',
              }}
            >
              Built to help businesses<br />grow online.
            </h1>
            <p className="text-slate-300 text-base leading-relaxed mt-3 max-w-xl">
              {settings?.description || 'A full-service digital agency that brings web, design, marketing, content and AI together — so growing businesses do not have to coordinate separate vendors.'}
            </p>
          </div>
        </div>
      </div>

      {/* Story / Mission */}
      <Section>
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-12 lg:gap-20 items-center">
          <div>
            <span className="eyebrow block mb-3">Our story</span>
            <h2
              style={{
                fontFamily: SYNE_FONT,
                fontWeight: 800,
                fontSize: 'clamp(1.5rem, 2.5vw, 2rem)',
                letterSpacing: '-0.025em',
                lineHeight: 1.15,
                color: '#0F1C31',
                marginBottom: '1.25rem',
              }}
            >
              {aboutCopy.story_heading || DEFAULT_ABOUT.story_heading}
            </h2>
            <div className="space-y-4 text-[#6B7E95] leading-relaxed">
              {storyParagraphs.map((p: string, idx: number) => (
                <p key={idx}>{p}</p>
              ))}
            </div>

            {aboutCopy.mission && (
              <div className="mt-6 p-4 rounded-xl bg-[#EBF1FB] border border-[#D0E0F9] flex items-start gap-3">
                <Sparkles size={18} className="text-[#477BDB] shrink-0 mt-0.5" />
                <div>
                  <p className="text-xs font-bold text-[#477BDB] uppercase tracking-wider mb-1">Our Mission</p>
                  <p className="text-sm font-medium text-[#0F1C31] leading-relaxed">{aboutCopy.mission}</p>
                </div>
              </div>
            )}

            <Link href="/contact" className="btn btn-primary btn-md mt-7">
              Work with us <ArrowRight size={14} />
            </Link>
          </div>

          {/* Agency Studio Card */}
          <div className="rounded-2xl overflow-hidden border border-[#1E2E4D] bg-gradient-to-br from-[#0F1C31] via-[#1A2B4A] to-[#243B66] p-7 sm:p-8 flex flex-col justify-between relative shadow-xl">
            <div
              className="absolute inset-0 opacity-20 pointer-events-none"
              style={{
                backgroundImage:
                  'linear-gradient(rgba(255,255,255,0.06) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,0.06) 1px, transparent 1px)',
                backgroundSize: '44px 44px',
              }}
            />
            <div className="relative z-10 flex items-center justify-between gap-4 pb-5 border-b border-white/10">
              <div>
                <p className="text-[11px] font-mono font-bold uppercase tracking-wider text-cyan-400">
                  Growmybiz24 Studio
                </p>
                <p className="text-white font-bold text-lg mt-0.5" style={{ fontFamily: SYNE_FONT }}>
                  {settings?.siteName || siteConfig.siteName}
                </p>
                <p className="text-slate-300 text-xs mt-0.5">
                  {settings?.tagline || siteConfig.tagline}
                </p>
              </div>
              <div className="w-12 h-12 rounded-xl bg-gradient-to-br from-[#477BDB] to-[#38BDF8] flex items-center justify-center shrink-0 shadow-lg shadow-blue-500/25">
                <Target size={22} className="text-white" />
              </div>
            </div>

            <div className="relative z-10 grid grid-cols-2 gap-3 my-6">
              {[
                { label: 'Core Stack', val: 'Next.js 16 · Supabase · AI' },
                { label: 'Pricing Model', val: 'Fixed Quote · 50-30-20' },
                { label: 'Client Access', val: 'Live Milestone Portal' },
                { label: 'Coverage', val: 'India & Global Remote' },
              ].map((spec) => (
                <div key={spec.label} className="p-3 rounded-xl bg-white/[0.05] border border-white/10">
                  <p className="text-[10px] font-mono uppercase tracking-wider text-slate-400">{spec.label}</p>
                  <p className="text-xs font-semibold text-white mt-1 leading-snug">{spec.val}</p>
                </div>
              ))}
            </div>

            <div className="relative z-10 flex items-center justify-between text-xs text-slate-300 pt-4 border-t border-white/10">
              <span className="inline-flex items-center gap-1.5 text-emerald-400 font-semibold">
                <span className="w-2 h-2 rounded-full bg-emerald-400" />
                Direct senior execution
              </span>
              <span className="text-slate-400">Zero subcontracting</span>
            </div>
          </div>
        </div>
      </Section>

      {/* Values */}
      <Section dark>
        <SectionHeader
          dark
          eyebrow="What guides us"
          title="Our working principles."
          subtitle="These are not aspirational statements. They are operational commitments we hold ourselves to on every project."
        />
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
          {values.map((vp) => (
            <Card key={vp.id} dark className="p-6 hover:border-white/[0.1] transition-colors">
              <div className="flex items-start gap-4">
                <div className="w-10 h-10 rounded-xl bg-white/[0.04] flex items-center justify-center shrink-0">
                  <Icon name={vp.icon} size={18} className="text-[#477BDB]" />
                </div>
                <div>
                  <h3 className="text-white font-semibold mb-1.5">{vp.title}</h3>
                  <p className="text-white/70 text-sm leading-relaxed">{vp.description}</p>
                </div>
              </div>
            </Card>
          ))}
        </div>
      </Section>

      {/* Team */}
      <Section>
        <SectionHeader
          eyebrow="The team"
          title="Who you will work with."
          subtitle="Direct specialists and domain architects dedicated to transparent execution."
        />
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5">
          {members.map((member) => (
            <div
              key={member.id}
              className="p-6 rounded-2xl border border-[#E8EDF4] hover:shadow-lg hover:shadow-black/[0.06] transition-all duration-200"
            >
              {member.avatar ? (
                <div className="w-14 h-14 rounded-2xl overflow-hidden relative mb-4 border border-[#E8EDF4] shadow-sm">
                  <Image src={member.avatar} alt={member.name} fill className="object-cover" unoptimized />
                </div>
              ) : (
                <div
                  className="w-14 h-14 rounded-2xl bg-gradient-to-br from-[#0F1C31] to-[#1E293B] flex items-center justify-center mb-4 border border-[#E8EDF4] text-white font-bold text-sm tracking-wider shadow-sm select-none"
                  style={{ fontFamily: SYNE_FONT }}
                >
                  {member.name.split(' ').map((n) => n[0]).join('').slice(0, 2).toUpperCase()}
                </div>
              )}
              <h3 className="font-semibold text-[#0F1C31] mb-0.5">{member.name}</h3>
              <p className="text-[#477BDB] text-sm mb-3">{member.role}</p>
              <p className="text-[#6B7E95] text-sm leading-relaxed">{member.bio}</p>
              
              {/* Member Social Profiles (only displayed if explicitly marked visible) */}
              <div className="flex items-center gap-3 mt-4">
                {member.linkedin && member.showLinkedin !== false && (
                  <a
                    href={member.linkedin}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1 text-xs font-semibold text-[#6B7E95] hover:text-[#477BDB] transition-colors"
                  >
                    <span>LinkedIn</span>
                    <ArrowRight size={11} />
                  </a>
                )}
                {member.instagram && member.showInstagram !== false && (
                  <a
                    href={member.instagram}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1 text-xs font-semibold text-[#6B7E95] hover:text-[#E1306C] transition-colors"
                  >
                    <span>Instagram</span>
                    <ArrowRight size={11} />
                  </a>
                )}
              </div>
            </div>
          ))}

          {/* Scalable team card */}
          <div className="p-6 rounded-2xl border border-dashed border-[#E8EDF4] flex flex-col items-center justify-center text-center min-h-[200px]">
            <div className="w-12 h-12 rounded-2xl bg-[#F7F9FC] flex items-center justify-center mb-3">
              <Users size={18} className="text-[#6B7E95]" />
            </div>
            <p className="text-[#0F1C31] text-sm font-semibold mb-1">Team Growing</p>
            <p className="text-[#6B7E95] text-xs">Collaborators added as agency client engagements scale</p>
          </div>
        </div>
      </Section>

      {/* What we serve */}
      <Section dark>
        <SectionHeader
          dark
          eyebrow="Who we help"
          title="Built for growing teams."
        />
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          {[
            {
              icon: Target,
              title: 'Startups & Founders',
              desc: 'Turn an idea into a launch-ready brand and digital presence.',
            },
            {
              icon: Compass,
              title: 'Small & Local Businesses',
              desc: 'Improve discoverability, enquiries and online customer experience.',
            },
            {
              icon: ArrowRight,
              title: 'E-commerce Brands',
              desc: 'Clearer journeys from discovery to enquiry or purchase.',
            },
            {
              icon: Users,
              title: 'Growing Teams',
              desc: 'Specialist digital execution without building every capability in-house.',
            },
          ].map((segment, i) => (
            <div key={i} className="p-5 rounded-2xl border border-white/[0.06] hover:border-white/[0.1] transition-colors">
              <div className="w-9 h-9 rounded-lg bg-white/[0.04] flex items-center justify-center mb-4">
                <segment.icon size={16} className="text-white/40" />
              </div>
              <h3 className="text-white text-sm font-semibold mb-1.5">{segment.title}</h3>
              <p className="text-white/70 text-sm leading-relaxed">{segment.desc}</p>
            </div>
          ))}
        </div>
        <div className="mt-10 text-center">
          <p className="text-white/60 text-sm">Market focus: India first, with delivery designed to support international clients.</p>
        </div>
      </Section>
    </>
  );
}
