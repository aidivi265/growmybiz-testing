import { escapeHtml, isValidEmail, sanitizeSafeHref } from '@/lib/sanitizer';

export interface LeadNotificationPayload {
  sourceLabel: string;
  subject: string;
  name: string;
  email?: string | null;
  phone?: string | null;
  company?: string | null;
  service: string;
  budget?: string | null;
  timeline?: string | null;
  summary: string;
  whatsappUrl?: string;
}

export interface LeadEmailResult {
  delivered: boolean;
  id: string | null;
}

function cleanHeaderValue(value?: string): string {
  return (value || '').replace(/[^\x20-\x7E]/g, '').trim();
}

/**
 * Dispatches an HTML-escaped notification email to the team via Resend.
 * Uses a bounded 5s timeout and fails softly so primary lead capture never errors out.
 */
export async function sendLeadNotificationEmail(
  payload: LeadNotificationPayload
): Promise<LeadEmailResult> {
  const resendApiKey = cleanHeaderValue(process.env.RESEND_API_KEY);
  const notificationEmail =
    cleanHeaderValue(process.env.NOTIFICATION_EMAIL) || 'growmybiz24@gmail.com';
  const fromEmail = (
    process.env.RESEND_FROM_EMAIL || 'Growmybiz24 <noreply@growmybiz24.com>'
  )
    .replace(/[\uFEFF\r\n]/g, '')
    .trim();

  if (!resendApiKey || !notificationEmail) {
    return { delivered: false, id: null };
  }

  try {
    const formattedDate = new Date().toLocaleString('en-IN', {
      timeZone: 'Asia/Kolkata',
      dateStyle: 'medium',
      timeStyle: 'short',
    });

    const escapedSource = escapeHtml(payload.sourceLabel);
    const escapedName = escapeHtml(payload.name);
    const escapedEmail = payload.email ? escapeHtml(payload.email) : '';
    const escapedPhone = payload.phone ? escapeHtml(payload.phone) : '';
    const escapedCompany = payload.company ? escapeHtml(payload.company) : '';
    const escapedService = escapeHtml(payload.service);
    const escapedBudget = payload.budget ? escapeHtml(payload.budget) : '';
    const escapedTimeline = payload.timeline ? escapeHtml(payload.timeline) : '';
    const escapedSummary = escapeHtml(payload.summary).replace(/\n/g, '<br />');
    const safeWhatsapp = sanitizeSafeHref(payload.whatsappUrl);
    const replyEmail =
      payload.email && isValidEmail(payload.email.trim())
        ? payload.email.trim()
        : undefined;

    const html = `
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>${escapeHtml(payload.subject)}</title>
</head>
<body style="margin:0;padding:0;background-color:#F4F6F9;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background-color:#F4F6F9;padding:28px 14px;">
    <tr>
      <td align="center">
        <table role="presentation" width="100%" style="max-width:620px;background-color:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #E2E8F0;">
          <tr>
            <td style="background:linear-gradient(135deg,#1A2B4A 0%,#243B66 100%);padding:28px 28px;">
              <span style="display:inline-block;background:rgba(71,123,219,0.25);color:#A8C7FA;font-size:11px;font-weight:700;text-transform:uppercase;letter-spacing:0.08em;padding:4px 10px;border-radius:20px;margin-bottom:8px;">${escapedSource}</span>
              <h1 style="color:#ffffff;font-size:22px;font-weight:800;margin:4px 0 0 0;">New Growmybiz24 Lead</h1>
              <p style="color:rgba(255,255,255,0.72);font-size:13px;margin:6px 0 0 0;">Received ${escapeHtml(formattedDate)} (IST)</p>
            </td>
          </tr>
          <tr>
            <td style="padding:28px;">
              <table width="100%" cellspacing="0" cellpadding="0" style="border-collapse:collapse;margin-bottom:20px;">
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;width:130px;">Client</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;font-weight:700;">${escapedName}</td>
                </tr>
                ${escapedCompany ? `
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;">Company</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;">${escapedCompany}</td>
                </tr>` : ''}
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;">Email</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;">${escapedEmail ? `<a href="mailto:${escapedEmail}" style="color:#477BDB;text-decoration:none;">${escapedEmail}</a>` : 'Not provided'}</td>
                </tr>
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;">Phone</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;">${escapedPhone || 'Not provided'}</td>
                </tr>
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;">Service / Scope</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;font-weight:600;">${escapedService}</td>
                </tr>
                ${escapedBudget ? `
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;">Budget</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;">${escapedBudget}</td>
                </tr>` : ''}
                ${escapedTimeline ? `
                <tr style="border-bottom:1px solid #F1F5F9;">
                  <td style="padding:10px 0;color:#64748B;font-size:13px;">Timeline</td>
                  <td style="padding:10px 0;color:#0F1C31;font-size:14px;">${escapedTimeline}</td>
                </tr>` : ''}
              </table>
              <div style="background:#F8FAFC;border:1px solid #E2E8F0;border-radius:12px;padding:16px;font-size:13px;line-height:1.6;color:#1E293B;margin-bottom:20px;">
                ${escapedSummary}
              </div>
              ${safeWhatsapp ? `
              <a href="${escapeHtml(safeWhatsapp)}" target="_blank" rel="noopener noreferrer" style="display:inline-block;background-color:#25D366;color:#ffffff;text-decoration:none;padding:11px 18px;border-radius:10px;font-weight:700;font-size:13px;">
                Open WhatsApp Chat
              </a>` : ''}
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`.trim();

    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${resendApiKey}`,
      },
      body: JSON.stringify({
        from: fromEmail,
        to: [notificationEmail],
        ...(replyEmail ? { reply_to: replyEmail } : {}),
        subject: payload.subject.replace(/[\r\n]/g, ' ').slice(0, 180),
        html,
      }),
      signal: AbortSignal.timeout(5000),
    });

    if (!response.ok) {
      const errText = await response.text();
      console.warn('[Resend Lead Alert] Delivery notice:', errText);
      return { delivered: false, id: null };
    }

    const data = await response.json();
    return { delivered: true, id: data?.id || null };
  } catch (err) {
    console.warn('[Resend Lead Alert] Non-blocking notification error:', err);
    return { delivered: false, id: null };
  }
}
