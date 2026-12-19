import { NextResponse } from 'next/server';
import { cookies } from 'next/headers';
import { verifySessionToken, ADMIN_COOKIE_NAME } from '@/lib/adminAuth';
import {
  getProjectByReceiptId,
  updateProjectMockup,
  verifyProjectAuthorization,
  sanitizeProjectResponse,
} from '@/lib/projectStore';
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
    const { receiptId } = await context.params;
    const body = await request.json();

    const project = await getProjectByReceiptId(receiptId);
    if (!project) {
      return NextResponse.json({ error: 'Project not found.' }, { status: 404 });
    }

    const isAdmin = await checkAdminAuth();

    // If client is approving the mockup
    if (body.status === 'approved') {
      const clientToken = request.headers.get('x-client-token') || body.token;
      const isAuthorized = verifyProjectAuthorization(project, clientToken, isAdmin);

      if (!isAuthorized) {
        return NextResponse.json(
          { error: 'Unauthorized. Valid client access token required to execute design approval.' },
          { status: 403 }
        );
      }
    } else {
      // Submitting or modifying a mockup requires admin auth
      if (!isAdmin) {
        return NextResponse.json(
          { error: 'Unauthorized. Admin credentials required to submit or modify project mockups.' },
          { status: 401 }
        );
      }
    }

    const sanitizedPayload =
      body.status === 'approved' && !isAdmin
        ? {
            id: sanitizeString(body.id, 100) || undefined,
            status: 'approved' as const,
            signedAt: new Date().toISOString(),
            signedBy: sanitizeString(body.signedBy, 120) || project.clientName,
          }
        : {
            id: sanitizeString(body.id, 100) || undefined,
            title: sanitizeString(body.title, 200) || undefined,
            previewUrl: sanitizeString(body.previewUrl, 500) || undefined,
            description: sanitizeString(body.description, 1000) || undefined,
            status: body.status,
            signedAt: body.signedAt ? sanitizeString(body.signedAt, 64) : undefined,
            signedBy: body.signedBy ? sanitizeString(body.signedBy, 120) : undefined,
          };

    const updated = await updateProjectMockup(receiptId, sanitizedPayload);
    if (!updated) {
      return NextResponse.json({ error: 'Failed to update project mockups.' }, { status: 404 });
    }

    return NextResponse.json({
      success: true,
      message: body.status === 'approved'
        ? 'Design mockups approved! Milestone 2 (30%) is now unlocked.'
        : 'Mockup details updated successfully.',
      project: sanitizeProjectResponse(updated),
    });
  } catch (error: unknown) {
    console.error('Error updating mockup:', error);
    return NextResponse.json({ error: 'Server error updating mockup.' }, { status: 500 });
  }
}
