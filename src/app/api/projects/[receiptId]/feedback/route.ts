import { NextResponse } from 'next/server';
import { cookies } from 'next/headers';
import { verifySessionToken, ADMIN_COOKIE_NAME } from '@/lib/adminAuth';
import {
  getProjectByReceiptId,
  submitProjectFeedback,
  verifyProjectAuthorization,
  sanitizeProjectResponse,
} from '@/lib/projectStore';
import { checkRateLimit } from '@/lib/rateLimit';
import { sanitizeString } from '@/lib/sanitizer';

async function checkAdminAuth(): Promise<boolean> {
  const cookieStore = await cookies();
  const token = cookieStore.get(ADMIN_COOKIE_NAME)?.value;
  return verifySessionToken(token);
}

export async function POST(
  request: Request,
  context: { params: Promise<{ receiptId: string }> }
) {
  try {
    // 1. Payload size limit
    const contentLength = request.headers.get('content-length');
    if (contentLength && parseInt(contentLength, 10) > 25600) {
      return NextResponse.json({ error: 'Payload too large.' }, { status: 413 });
    }

    const { receiptId } = await context.params;
    if (!receiptId) {
      return NextResponse.json({ error: 'Receipt ID is required.' }, { status: 400 });
    }

    // 2. IP Rate Limiting (5 feedback submissions per 15 minutes per receipt)
    const forwardedFor = request.headers.get('x-forwarded-for');
    const ip = forwardedFor ? forwardedFor.split(',')[0].trim() : '127.0.0.1';
    const rateCheck = await checkRateLimit(`project_feedback_${ip}_${receiptId}`, {
      limit: 5,
      windowMs: 15 * 60 * 1000,
    });
    if (!rateCheck.success) {
      return NextResponse.json(
        { error: 'Too many requests. Please wait before submitting feedback again.' },
        { status: 429 }
      );
    }

    const project = await getProjectByReceiptId(receiptId);
    if (!project) {
      return NextResponse.json({ error: 'Project not found.' }, { status: 404 });
    }

    const body = await request.json();

    // 3. Enforce Client Token or Admin Authorization
    const isAdmin = await checkAdminAuth();
    const clientToken = request.headers.get('x-client-token') || body.token;
    const isAuthorized = verifyProjectAuthorization(project, clientToken, isAdmin);
    if (!isAuthorized) {
      return NextResponse.json(
        { error: 'Unauthorized. Valid client access token or admin session is required to submit feedback.' },
        { status: 403 }
      );
    }

    // 4. Validate & Sanitize Feedback Fields
    const rawRating = Number(body.rating);
    const clampedRating = Number.isFinite(rawRating)
      ? Math.min(5, Math.max(1, Math.round(rawRating)))
      : 5;

    const feedback = {
      rating: clampedRating,
      satisfactionLevel: sanitizeString(body.satisfactionLevel, 100) || 'Highly Satisfied',
      bestAspect: sanitizeString(body.bestAspect, 500) || 'Engineering speed and transparent communication',
      suggestions: sanitizeString(body.suggestions, 2000) || 'None, excellent experience.',
      allowTestimonial: Boolean(body.allowTestimonial),
      interestedInRetainer: Boolean(body.interestedInRetainer),
      submittedAt: new Date().toISOString(),
    };

    const updated = await submitProjectFeedback(receiptId, feedback);
    if (!updated) {
      return NextResponse.json({ error: 'Could not record feedback.' }, { status: 404 });
    }

    return NextResponse.json({
      success: true,
      message: 'Thank you for your valuable feedback! Growmybiz24 appreciates your partnership.',
      project: sanitizeProjectResponse(updated),
    });
  } catch (error: unknown) {
    console.error('Error recording feedback:', error);
    return NextResponse.json({ error: 'Server error saving feedback.' }, { status: 500 });
  }
}
