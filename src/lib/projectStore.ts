import fs from 'fs';
import path from 'path';
import crypto from 'crypto';
import { supabaseAdmin } from './supabaseServer';
import { escapeHtml } from './sanitizer';
import type { ProjectRecord, QuotationDetails, MilestoneItem, MockupData, ClientFeedback } from '@/types/project';

const LOCAL_STORAGE_DIR = path.join(process.cwd(), '.projects');
const LOCAL_STORAGE_FILE = path.join(LOCAL_STORAGE_DIR, 'projects.json');

// Ensure local backup directory exists
function ensureLocalBackup() {
  if (process.env.VERCEL) return;
  try {
    if (!fs.existsSync(LOCAL_STORAGE_DIR)) {
      fs.mkdirSync(LOCAL_STORAGE_DIR, { recursive: true });
    }
    if (!fs.existsSync(LOCAL_STORAGE_FILE)) {
      fs.writeFileSync(LOCAL_STORAGE_FILE, JSON.stringify([], null, 2), 'utf-8');
    }
  } catch (err) {
    console.warn('[PROJECT STORE] Local backup directory init notice:', err);
  }
}

// Read from local backup file
export function readLocalProjectsBackup(): ProjectRecord[] {
  if (process.env.VERCEL) return [];
  ensureLocalBackup();
  try {
    if (fs.existsSync(LOCAL_STORAGE_FILE)) {
      const data = fs.readFileSync(LOCAL_STORAGE_FILE, 'utf-8');
      return JSON.parse(data) || [];
    }
  } catch (err) {
    console.error('[PROJECT STORE] Local read notice:', err);
  }
  return [];
}

// Save to local backup file
export function writeLocalProjectsBackup(projects: ProjectRecord[]): void {
  if (process.env.VERCEL) return;
  ensureLocalBackup();
  try {
    fs.writeFileSync(LOCAL_STORAGE_FILE, JSON.stringify(projects, null, 2), 'utf-8');
  } catch (err) {
    console.error('[PROJECT STORE] Local write notice:', err);
  }
}

// Generate unique receipt ID: GMB-PRJ-2026-XXXX
export function generateReceiptId(): string {
  const random4 = crypto.randomInt(1000, 10000);
  return `GMB-PRJ-2026-${random4}`;
}

// Generate high-entropy 32-char secret client token
export function generateClientAccessToken(): string {
  return `sec_${crypto.randomBytes(16).toString('hex')}`;
}

// Supabase Document Key for page_content table
function getSupabaseDocKey(receiptId: string): string {
  return `project_${receiptId.trim().toUpperCase()}`;
}

// Fetch a single project by receipt ID (Authoritative from Supabase)

export const DEMO_PROJECT_RECORD: ProjectRecord = {
  id: 'demo-project-1001',
  receiptId: 'GMB-PRJ-2026-1001',
  clientAccessToken: 'sec_demo_growmybiz24_portal_key_2026',
  createdAt: '2026-03-01T10:00:00.000Z',
  updatedAt: new Date().toISOString(),
  clientName: 'Demo Client',
  clientEmail: 'demo@growmybiz24.com',
  clientPhone: '+91 98765 43210',
  companyName: 'Acme Growth Labs',
  city: 'Bengaluru',
  country: 'India',
  serviceCategory: 'web-app-development',
  serviceTitle: 'Full-Stack Web Application',
  primaryGoal: 'Scale inbound conversion and automate customer onboarding',
  inspirationUrls: ['https://linear.app', 'https://stripe.com'],
  projectScale: 'Full-Stack Platform (10-15 modules)',
  featureWishlist: ['User Authentication', 'Interactive Cost Calculator', 'Payment Gateway', 'Real-time Analytics'],
  integrations: ['Supabase', 'Stripe / Razorpay', 'Resend Email API'],
  budgetRange: '₹1,50,000 - ₹3,00,000',
  budgetNumericEstimate: 200000,
  currency: 'INR',
  targetTimeline: '4-6 weeks',
  urgencyLevel: 'standard',
  assetsReady: {
    logo: true,
    copy: true,
    photos: true,
    domain: true,
  },
  status: 'phase_2_in_progress',
  quotation: {
    id: 'quote_demo_1001',
    projectId: 'demo-project-1001',
    receiptId: 'GMB-PRJ-2026-1001',
    title: 'Enterprise Web Platform & Conversion Suite',
    validityDays: 30,
    currency: 'INR',
    totalAmount: 200000,
    executiveSummary: 'End-to-end full stack web application engineered with Next.js 16, Supabase PostgreSQL, and automated client workflows.',
    proposedArchitecture: ['Next.js App Router', 'Tailwind CSS UI', 'Supabase Auth & Database', 'Vercel Serverless'],
    deliverables: [
      { id: 'del_1', title: 'Interactive High-Converting UI/UX', description: 'Complete responsive design system with dark/light fidelity.', includedRevisions: '3 rounds' },
      { id: 'del_2', title: 'Full-Stack Next.js Architecture', description: 'Server components, dynamic data loading, and optimized routing.', includedRevisions: 'Included' },
      { id: 'del_3', title: 'Payment & Authentication Integration', description: 'Secure role-based auth and Razorpay / UPI billing.', includedRevisions: 'Included' },
    ],
    exclusions: ['Third-party API recurring licensing fees', 'Content authoring beyond agreed sitemap'],
    milestones: [
      {
        number: 1,
        title: 'Project Kickoff & UI/UX Design Approval (50%)',
        percentage: 50,
        amount: 100000,
        trigger: 'Project initiation and Figma approval',
        status: 'paid',
        invoiceNumber: 'EST-1001-01',
        paidAt: '2026-03-05T12:00:00.000Z',
        receiptSlipId: 'SLIP-DEMO-1001-M1',
        transactionRef: 'TXN_UPI_DEMO_998822'
      },
      {
        number: 2,
        title: 'Frontend & API Integration Milestone (30%)',
        percentage: 30,
        amount: 60000,
        trigger: 'Staging deployment with functional workflows',
        status: 'unlocked',
        invoiceNumber: 'EST-1001-02'
      },
      {
        number: 3,
        title: 'Final UAT Testing & Production Handover (20%)',
        percentage: 20,
        amount: 40000,
        trigger: 'Production launch and codebase handover',
        status: 'locked',
        invoiceNumber: 'EST-1001-03'
      }
    ],
    createdAt: '2026-03-02T10:00:00.000Z',
    updatedAt: '2026-03-02T10:00:00.000Z'
  },
  mockups: [
    {
      id: 'mock_demo_1',
      title: 'Figma High-Fidelity Interactive Prototype',
      previewUrl: 'https://www.figma.com',
      description: 'Complete UI layout covering desktop, tablet, and mobile views.',
      status: 'approved',
      submittedAt: '2026-03-04T10:00:00.000Z',
      signedAt: '2026-03-05T11:30:00.000Z',
      signedBy: 'Demo Client'
    }
  ]
};

export async function getProjectByReceiptId(receiptId: string): Promise<ProjectRecord | null> {
  const cleanId = receiptId.trim().toUpperCase();
  if (cleanId === 'GMB-PRJ-2026-1001') {
    return DEMO_PROJECT_RECORD;
  }
  const docKey = getSupabaseDocKey(cleanId);

  // 1. Authoritative: Fetch from Supabase PostgreSQL (projects table or page_content)
  try {
    const { data: pData, error: pErr } = await supabaseAdmin
      .from('projects')
      .select('data')
      .eq('receipt_id', cleanId)
      .single();

    if (!pErr && pData && pData.data) {
      return pData.data as ProjectRecord;
    }
  } catch {
    // projects table might not exist yet; fall through
  }

  try {
    const { data, error } = await supabaseAdmin
      .from('page_content')
      .select('data')
      .eq('id', docKey)
      .single();

    if (!error && data && data.data) {
      return data.data as ProjectRecord;
    }
  } catch (err) {
    console.warn('[PROJECT STORE] Supabase single query notice:', err);
  }

  // 2. Fallback to local backup file
  const localProjects = readLocalProjectsBackup();
  const found = localProjects.find((p) => p.receiptId.toUpperCase() === cleanId);
  if (found) return found;

  // 3. Built-in interactive demo project fallback for testing & exploration
  if (cleanId === 'GMB-PRJ-2026-1001') {
    return DEMO_PROJECT_RECORD;
  }

  return null;
}

// List all projects for admin (Authoritative from Supabase)
export async function getAllProjects(): Promise<ProjectRecord[]> {
  // Try dedicated projects table first
  try {
    const { data: pData, error: pErr } = await supabaseAdmin
      .from('projects')
      .select('data, updated_at')
      .order('created_at', { ascending: false });

    if (!pErr && pData && pData.length > 0) {
      const records = pData.map((d) => d.data as ProjectRecord).filter(Boolean);
      writeLocalProjectsBackup(records);
      return records;
    }
  } catch {
    // Fall back to page_content
  }

  try {
    const { data, error } = await supabaseAdmin
      .from('page_content')
      .select('data, updated_at')
      .like('id', 'project_%')
      .order('updated_at', { ascending: false });

    if (!error && data && data.length > 0) {
      const records = data.map((d) => d.data as ProjectRecord).filter(Boolean);
      writeLocalProjectsBackup(records);
      return records;
    }
  } catch (err) {
    console.warn('[PROJECT STORE] Supabase all query notice:', err);
  }

  // Fallback to local backup
  const local = readLocalProjectsBackup();
  return local.sort((a, b) => new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime());
}

// Save or update a project (Authoritative to Supabase)
export async function saveProject(project: ProjectRecord): Promise<ProjectRecord> {
  project.updatedAt = new Date().toISOString();
  if (project.receiptId.trim().toUpperCase() === 'GMB-PRJ-2026-1001') {
    return project;
  }
  if (!project.clientAccessToken) {
    project.clientAccessToken = generateClientAccessToken();
  }

  const cleanId = project.receiptId.trim().toUpperCase();
  const docKey = getSupabaseDocKey(cleanId);

  // 1. Authoritative: Upsert to Supabase PostgreSQL (projects table + page_content fallback)
  try {
    await supabaseAdmin
      .from('projects')
      .upsert({
        id: cleanId,
        receipt_id: cleanId,
        client_name: project.clientName,
        client_email: project.clientEmail,
        client_phone: project.clientPhone,
        company_name: project.companyName,
        service_title: project.serviceTitle,
        status: project.status,
        access_token: project.clientAccessToken,
        data: project,
        updated_at: project.updatedAt,
      });
  } catch {
    // Ignore error if projects table not created yet
  }

  try {
    const { error } = await supabaseAdmin
      .from('page_content')
      .upsert({
        id: docKey,
        data: project,
        updated_at: project.updatedAt,
      });

    if (error) {
      console.warn('[PROJECT STORE] Supabase upsert error:', error.message);
    }
  } catch (err) {
    console.warn('[PROJECT STORE] Supabase upsert exception:', err);
  }

  // 2. Redundant dual-write to local backup
  const projects = readLocalProjectsBackup();
  const index = projects.findIndex((p) => p.receiptId.toUpperCase() === cleanId);
  if (index >= 0) {
    projects[index] = project;
  } else {
    projects.unshift(project);
  }
  writeLocalProjectsBackup(projects);

  return project;
}

// Verify client access authorization (strict token or admin session only — no email bypass)
export function verifyProjectAuthorization(
  project: ProjectRecord,
  providedToken?: string | null,
  isAdmin: boolean = false
): boolean {
  if (isAdmin) return true;

  if (providedToken && project.clientAccessToken) {
    const cleanProvided = providedToken.trim();
    const cleanActual = project.clientAccessToken.trim();
    if (!cleanProvided || !cleanActual) return false;
    const bufA = Buffer.from(cleanProvided);
    const bufB = Buffer.from(cleanActual);
    if (bufA.length === bufB.length && crypto.timingSafeEqual(bufA, bufB)) {
      return true;
    }
  }

  return false;
}

// Strip secret portal credentials before returning project payloads in API responses
export function sanitizeProjectResponse(
  project: ProjectRecord
): Omit<ProjectRecord, 'clientAccessToken' | 'authOtp'> {
  const { clientAccessToken: _clientAccessToken, authOtp: _authOtp, ...safeProject } = project;
  void _clientAccessToken;
  void _authOtp;
  return safeProject;
}

// Return sanitized project for public/unauthorized viewers (Zero PII leakage)
export function getSanitizedPublicProject(project: ProjectRecord) {
  return {
    receiptId: project.receiptId,
    serviceTitle: project.serviceTitle,
    status: project.status,
    createdAt: project.createdAt,
    isRestricted: true,
    message: 'To view client details, full commercial quotation, invoices, and design mockups, please enter your client email or access token.',
  };
}

// Helper: Smart AI/Algorithmic Quotation Generator
export function generateDefaultQuotation(project: ProjectRecord): QuotationDetails {
  let baseAmount = 65000;
  if (project.budgetRange.includes('25,000') || project.budgetRange.includes('50,000')) {
    baseAmount = 45000;
  } else if (project.budgetRange.includes('1,50,000') || project.budgetRange.includes('3,50,000')) {
    baseAmount = 180000;
  } else if (project.budgetRange.includes('3,50,000+')) {
    baseAmount = 350000;
  }

  const m1Amount = Math.round(baseAmount * 0.5);
  const m2Amount = Math.round(baseAmount * 0.3);
  const m3Amount = baseAmount - m1Amount - m2Amount;

  const milestones: MilestoneItem[] = [
    {
      number: 1,
      title: 'Milestone 1: Kickoff Advance',
      percentage: 50,
      amount: m1Amount,
      trigger: 'Upon formal quotation acceptance and agreement signing. Unlocks architecture setup and Phase 1 UI/UX design sprint.',
      status: 'unlocked',
      invoiceNumber: `EST-${project.receiptId.replace('GMB-PRJ-', '')}-01`,
      invoiceDate: new Date().toISOString().split('T')[0],
    },
    {
      number: 2,
      title: 'Milestone 2: Design Approval',
      percentage: 30,
      amount: m2Amount,
      trigger: 'Upon client sign-off on interactive Figma mockups. Unlocks Phase 2 full-stack development and backend engineering.',
      status: 'locked',
      invoiceNumber: `EST-${project.receiptId.replace('GMB-PRJ-', '')}-02`,
    },
    {
      number: 3,
      title: 'Milestone 3: Final Handover & Launch',
      percentage: 20,
      amount: m3Amount,
      trigger: 'Upon completion of UAT testing and staging verification. Releases production DNS pointing, live credentials, Git repository, and Handover Certificate.',
      status: 'locked',
      invoiceNumber: `EST-${project.receiptId.replace('GMB-PRJ-', '')}-03`,
    },
  ];

  return {
    id: `quot_${Date.now()}`,
    projectId: project.id,
    receiptId: project.receiptId,
    title: `${project.serviceTitle || 'Digital Engineering'} — Master Project Scope & Proposal`,
    validityDays: 14,
    currency: project.currency || 'INR',
    totalAmount: baseAmount,
    executiveSummary: `Growmybiz24 has formulated this comprehensive engineering scope for ${project.companyName || project.clientName}. The objective is to design, develop, and deploy a conversion-driven, high-speed digital product aligned with: "${project.primaryGoal || 'Accelerated business growth'}".`,
    proposedArchitecture: [
      'Frontend: Next.js 16 (App Router + React 19) with Tailwind CSS for mobile-first responsiveness',
      'Backend & Database: Cloud PostgreSQL with Supabase Edge Functions & Row-Level Security',
      'Performance: Core Web Vitals optimized (sub-1s LCP, zero CLS)',
      'Security: Automated rate-limiting, CSRF protection, and HTTPS/SSL certification',
      'Integrations: Automated transactional alerts (Resend API) and payment webhooks',
    ],
    deliverables: [
      {
        id: 'del-1',
        title: 'Phase 1: Architecture & UI/UX Design System',
        description: 'Interactive wireframes and high-fidelity prototype covering desktop and mobile layouts. Includes brand-aligned color schemes, typography, and interactive component states.',
        includedRevisions: '2 Rounds of Design Iteration',
      },
      {
        id: 'del-2',
        title: 'Phase 2: Core Engineering & Database Implementation',
        description: `Bespoke full-stack development covering ${project.projectScale || 'all agreed pages'}, user interactive flows, and data persistence models.`,
        includedRevisions: '2 Rounds of Layout Refinements',
      },
      {
        id: 'del-3',
        title: 'Phase 3: Integrations & Payments',
        description: `Integration of ${project.integrations?.length ? project.integrations.join(', ') : 'Payment Gateway, Transactional Email, and Admin Dashboard'}.`,
        includedRevisions: 'End-to-End QA Testing',
      },
      {
        id: 'del-4',
        title: 'Phase 4: UAT, SEO Hardening & Go-Live',
        description: 'Technical SEO metadata setup (OpenGraph, Schema.org markup, XML sitemaps), cross-browser testing, 7-day client UAT staging period, and DNS production launch.',
        includedRevisions: 'Final Launch Acceptance',
      },
    ],
    exclusions: [
      'Native iOS / Android app store binary builds (unless explicitly quoted in SOW)',
      'Third-party recurring subscription fees (e.g. domain registrar, cloud hosting server bills, paid API credits)',
      'Professional media creation, on-site photography, or bespoke 3D motion graphics',
      'Features or revisions requested outside this agreed specification without an executed Change Request (CR)',
    ],
    milestones,
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
  };
}

// Process milestone payment
export async function recordMilestonePayment(
  receiptId: string,
  milestoneNumber: 1 | 2 | 3,
  transactionRef?: string
): Promise<ProjectRecord | null> {
  const project = await getProjectByReceiptId(receiptId);
  if (!project || !project.quotation) return null;

  const targetMilestone = project.quotation.milestones.find((m) => m.number === milestoneNumber);
  if (!targetMilestone) return null;

  // Mark paid
  targetMilestone.status = 'paid';
  targetMilestone.paidAt = new Date().toISOString();
  targetMilestone.transactionRef = transactionRef || `TXN-DEMO-SIM-${Date.now().toString().slice(-6)}`;
  targetMilestone.receiptSlipId = `SLIP-DEMO-${project.receiptId.replace('GMB-PRJ-', '')}-M${milestoneNumber}`;

  // Advance project state based on milestone
  if (milestoneNumber === 1) {
    project.status = 'phase_1_in_progress';
    const m2 = project.quotation.milestones.find((m) => m.number === 2);
    if (m2 && m2.status === 'locked') {
      m2.status = 'unlocked';
    }
  } else if (milestoneNumber === 2) {
    project.status = 'phase_2_in_progress';
    const m3 = project.quotation.milestones.find((m) => m.number === 3);
    if (m3 && m3.status === 'locked') {
      m3.status = 'unlocked';
    }
  } else if (milestoneNumber === 3) {
    project.status = 'completed';
  }

  await saveProject(project);
  return project;
}

// Submit or approve a mockup
export async function updateProjectMockup(
  receiptId: string,
  mockupData: Partial<MockupData>
): Promise<ProjectRecord | null> {
  const project = await getProjectByReceiptId(receiptId);
  if (!project) return null;

  if (!project.mockups) project.mockups = [];

  const existingIndex = project.mockups.findIndex((m) => m.id === mockupData.id);
  if (existingIndex >= 0) {
    project.mockups[existingIndex] = { ...project.mockups[existingIndex], ...mockupData };
  } else {
    project.mockups.push({
      id: mockupData.id || `mock_${Date.now()}`,
      title: mockupData.title || 'Initial UI/UX Prototype',
      previewUrl: mockupData.previewUrl || 'https://www.figma.com',
      description: mockupData.description || 'Full interactive mockups for review.',
      status: mockupData.status || 'ready_for_review',
      submittedAt: new Date().toISOString(),
    });
  }

  if (mockupData.status === 'approved') {
    project.status = 'design_ready';
  }

  await saveProject(project);
  return project;
}

// Submit feedback
export async function submitProjectFeedback(
  receiptId: string,
  feedback: ClientFeedback
): Promise<ProjectRecord | null> {
  const project = await getProjectByReceiptId(receiptId);
  if (!project) return null;

  project.feedback = feedback;
  await saveProject(project);
  return project;
}


// ─── Client Authentication & Email OTP System ───────────────────────────────

/**
 * Generates and stores a 15-minute 6-digit OTP code for client email verification.
 */
export async function requestProjectOtp(
  receiptId: string,
  email: string
): Promise<{
  success: boolean;
  emailSent?: boolean;
  error?: string;
  devOtp?: string;
  expiresAt?: string;
  whatsappVerifyUrl?: string;
}> {
  const project = await getProjectByReceiptId(receiptId);
  if (!project) {
    return { success: false, error: 'Project not found.' };
  }

  const cleanEmail = email.trim().toLowerCase();
  const projectEmail = (project.clientEmail || '').trim().toLowerCase();

  if (cleanEmail !== projectEmail) {
    return {
      success: false,
      error: 'The provided email address does not match the project client email on record.',
    };
  }

  // Generate cryptographically random 6-digit code
  const code = crypto.randomInt(100000, 1000000).toString();
  const expiresAt = new Date(Date.now() + 15 * 60 * 1000).toISOString();

  project.authOtp = {
    code,
    expiresAt,
    attempts: 0,
  };

  await saveProject(project);

  // Dispatch 6-digit OTP email via Resend
  const cleanHeaderString = (str?: string) => (str || '').replace(/[^\x20-\x7E]/g, '').trim();
  const resendApiKey = cleanHeaderString(process.env.RESEND_API_KEY);
  const fromEmail = (process.env.RESEND_FROM_EMAIL || 'Growmybiz24 <noreply@growmybiz24.com>')
    .replace(/[\uFEFF]/g, '')
    .trim();

  let emailSent = false;
  if (resendApiKey) {
    try {
      const escapedName = escapeHtml(project.clientName || 'Client');
      const escapedReceipt = escapeHtml(project.receiptId);
      const escapedCode = escapeHtml(code);
      const htmlOtpEmail = `
<!DOCTYPE html>
<html lang="en">
<head><meta charset="utf-8"><title>Your Client Portal Verification Code</title></head>
<body style="margin:0;padding:0;background-color:#F4F6F9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#F4F6F9;padding:30px 15px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" style="max-width:540px;background-color:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #E2E8F0;">
          <tr>
            <td style="background:#0F1C31;padding:28px 30px;">
              <p style="margin:0 0 6px 0;color:#8cb5f5;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:0.08em;">Growmybiz24 Client Portal</p>
              <h1 style="margin:0;color:#ffffff;font-size:20px;font-weight:800;">Your 6-Digit Verification Code</h1>
            </td>
          </tr>
          <tr>
            <td style="padding:28px 30px;">
              <p style="margin:0 0 14px 0;color:#0F1C31;font-size:15px;">Hi ${escapedName},</p>
              <p style="margin:0 0 20px 0;color:#475569;font-size:14px;line-height:1.6;">
                Use the verification code below to unlock confidential access to project <strong>${escapedReceipt}</strong>.
              </p>
              <div style="background:#F8FAFC;border:1px solid #E2E8F0;border-radius:12px;padding:18px;text-align:center;margin-bottom:20px;">
                <span style="font-family:monospace;font-size:30px;font-weight:800;letter-spacing:0.22em;color:#0F1C31;">${escapedCode}</span>
              </div>
              <p style="margin:0;color:#64748B;font-size:12px;line-height:1.5;">
                This code expires in 15 minutes and can only be tried 5 times. If you did not request access, you can safely ignore this email.
              </p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`;

      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 5000);
      const resendRes = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${resendApiKey}`,
        },
        body: JSON.stringify({
          from: fromEmail,
          to: [cleanEmail],
          reply_to: cleanHeaderString(process.env.NOTIFICATION_EMAIL) || 'growmybiz24@gmail.com',
          subject: `Your Growmybiz24 Portal Code (${project.receiptId})`,
          html: htmlOtpEmail,
        }),
        signal: controller.signal,
      });
      clearTimeout(timeoutId);

      if (resendRes.ok) {
        emailSent = true;
      } else {
        const errBody = await resendRes.text();
        console.warn('[CLIENT AUTH OTP] Resend delivery failed:', resendRes.status, errBody.slice(0, 200));
      }
    } catch (err) {
      console.warn('[CLIENT AUTH OTP] Error dispatching OTP via Resend:', err);
    }
  } else {
    console.warn('[CLIENT AUTH OTP] RESEND_API_KEY not configured; OTP email not dispatched.');
  }

  let adminWhatsAppNumber = (process.env.ADMIN_WHATSAPP_NUMBER || '917290884480').replace(/[^0-9]/g, '');
  if (adminWhatsAppNumber.length === 10) {
    adminWhatsAppNumber = `91${adminWhatsAppNumber}`;
  }

  const clientWaMessage = encodeURIComponent(
    `Hi Growmybiz24 team! I am logging into my Client Portal.\n\n` +
    `📋 Project ID: ${project.receiptId}\n` +
    `👤 Client: ${project.clientName || 'Client'}\n` +
    `✉️ Email: ${cleanEmail}\n\n` +
    `Please assist me with my 6-digit portal verification code.`
  );
  const whatsappVerifyUrl = `https://wa.me/${adminWhatsAppNumber}?text=${clientWaMessage}`;

  console.log(`[CLIENT AUTH OTP GENERATED] Project: ${project.receiptId} | Email dispatched: ${emailSent} | Valid until: ${expiresAt}`);

  return {
    success: true,
    emailSent,
    expiresAt,
    whatsappVerifyUrl,
    devOtp: process.env.NODE_ENV !== 'production' ? code : undefined,
  };
}

/**
 * Validates a client-submitted 6-digit OTP code and returns the authorized clientAccessToken.
 */
export async function verifyProjectOtp(
  receiptId: string,
  email: string,
  code: string
): Promise<{ success: boolean; token?: string; error?: string }> {
  const project = await getProjectByReceiptId(receiptId);
  if (!project) {
    return { success: false, error: 'Project not found.' };
  }

  const cleanEmail = email.trim().toLowerCase();
  const projectEmail = (project.clientEmail || '').trim().toLowerCase();

  if (cleanEmail !== projectEmail) {
    return {
      success: false,
      error: 'The provided email address does not match the project client email on record.',
    };
  }

  if (!project.authOtp || !project.authOtp.code) {
    return {
      success: false,
      error: 'No active verification code found. Please request a new code.',
    };
  }

  // Check expiration
  if (Date.now() > new Date(project.authOtp.expiresAt).getTime()) {
    delete project.authOtp;
    await saveProject(project);
    return {
      success: false,
      error: 'Verification code has expired. Please request a new one.',
    };
  }

  // Check brute force attempts (max 5)
  if (project.authOtp.attempts >= 5) {
    delete project.authOtp;
    await saveProject(project);
    return {
      success: false,
      error: 'Too many incorrect attempts. Please request a new code.',
    };
  }

  // Constant-time compare code
  const inputBuf = Buffer.from(code.trim());
  const actualBuf = Buffer.from(project.authOtp.code.trim());

  if (inputBuf.length === actualBuf.length && crypto.timingSafeEqual(inputBuf, actualBuf)) {
    // Clear OTP on successful authentication
    delete project.authOtp;
    await saveProject(project);

    return {
      success: true,
      token: project.clientAccessToken,
    };
  }

  // Incorrect code: increment attempts
  project.authOtp.attempts = (project.authOtp.attempts || 0) + 1;
  await saveProject(project);

  return {
    success: false,
    error: `Incorrect verification code. ${5 - project.authOtp.attempts} attempts remaining.`,
  };
}
