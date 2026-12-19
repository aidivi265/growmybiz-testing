import { NextResponse } from 'next/server';
import { cookies } from 'next/headers';
import { verifySessionToken, ADMIN_COOKIE_NAME } from '@/lib/adminAuth';
import { supabaseAdmin } from '@/lib/supabaseServer';

export async function POST(request: Request) {
  try {
    // 1. Verify Admin Session
    const cookieStore = await cookies();
    const token = cookieStore.get(ADMIN_COOKIE_NAME)?.value;
    if (!verifySessionToken(token)) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    // 2. Parse Multipart Form Data
    const formData = await request.formData();
    const file = formData.get('file') as File | null;

    if (!file) {
      return NextResponse.json({ error: 'No file provided' }, { status: 400 });
    }

    // 3. Validate File Size (Max 25MB)
    const MAX_FILE_SIZE = 25 * 1024 * 1024;
    if (file.size > MAX_FILE_SIZE) {
      return NextResponse.json({ error: 'File exceeds 25MB size limit. Please upload a photo under 25MB.' }, { status: 400 });
    }

    // 4. Validate MIME Type & File Extension
    const originalName = file.name.replace(/[^a-zA-Z0-9.-]/g, '_');
    const extension = (originalName.split('.').pop() || 'png').toLowerCase();
    const cleanBaseName = originalName.substring(0, originalName.lastIndexOf('.')) || 'media';
    const filePath = `uploads/${Date.now()}_${cleanBaseName.slice(0, 30)}.${extension}`;

    const mimeMap: Record<string, string> = {
      jpg: 'image/jpeg',
      jpeg: 'image/jpeg',
      png: 'image/png',
      webp: 'image/webp',
      svg: 'image/svg+xml',
      avif: 'image/avif',
      gif: 'image/gif',
      ico: 'image/x-icon',
    };

    const contentType = Object.prototype.hasOwnProperty.call(mimeMap, extension)
      ? mimeMap[extension]
      : null;
    if (!contentType) {
      return NextResponse.json(
        { error: `Unsupported file extension ".${extension}".` },
        { status: 400 }
      );
    }

    // 5. Upload to Supabase Storage Bucket ('growmybizz-media')
    const buffer = Buffer.from(await file.arrayBuffer());
    if (extension === 'svg') {
      const svgText = buffer.toString('utf8');
      const unsafeSvgPattern =
        /<\s*(?:script|foreignObject|iframe|object|embed)\b|\son[a-z]+\s*=|(?:javascript|vbscript):|data\s*:\s*text\/html/i;
      if (!svgText.includes('<svg') || unsafeSvgPattern.test(svgText)) {
        return NextResponse.json(
          { error: 'SVG contains disallowed executable or active scripting content.' },
          { status: 400 }
        );
      }
    }

    let { error: uploadError } = await supabaseAdmin.storage
      .from('growmybizz-media')
      .upload(filePath, buffer, {
        contentType,
        upsert: true,
      });

    // Self-healing: if bucket does not exist, initialize public bucket and retry upload
    const uploadErrDetails = uploadError as unknown as { statusCode?: number | string; status?: number } | null;
    if (
      uploadError &&
      (uploadError.message?.toLowerCase().includes('not found') ||
        uploadErrDetails?.statusCode === 404 ||
        uploadErrDetails?.status === 404)
    ) {
      console.warn('[Storage Notice] Bucket "growmybizz-media" not found. Self-healing public bucket initialization...');
      const { error: createError } = await supabaseAdmin.storage.createBucket('growmybizz-media', {
        public: true,
        fileSizeLimit: MAX_FILE_SIZE,
        allowedMimeTypes: Object.values(mimeMap),
      });

      if (!createError) {
        const retryResult = await supabaseAdmin.storage
          .from('growmybizz-media')
          .upload(filePath, buffer, {
            contentType,
            upsert: true,
          });
        uploadError = retryResult.error;
      }
    }

    if (uploadError) {
      console.error('Supabase upload error:', uploadError);
      return NextResponse.json(
        { error: `Upload failed: ${uploadError.message}` },
        { status: 500 }
      );
    }

    // 6. Get Public URL
    const { data: publicUrlData } = supabaseAdmin.storage
      .from('growmybizz-media')
      .getPublicUrl(filePath);

    return NextResponse.json({
      success: true,
      url: publicUrlData.publicUrl,
      path: filePath,
      size: file.size,
      mimeType: contentType,
    });
  } catch (error: unknown) {
    console.error('Media upload error:', error);
    return NextResponse.json(
      { error: error instanceof Error ? error.message : 'Internal server error during upload.' },
      { status: 500 }
    );
  }
}
