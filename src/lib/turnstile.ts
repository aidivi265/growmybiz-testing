/**
 * Cloudflare Turnstile Server-Side Bot Verification
 * 
 * Validates the Turnstile challenge response token against Cloudflare's
 * siteverify API endpoint. Blocks automated scrapers, headless spam bots,
 * and form spammers with zero friction or puzzle solving for real humans.
 */

interface TurnstileVerifyResponse {
  success: boolean;
  'error-codes'?: string[];
  challenge_ts?: string;
  hostname?: string;
  action?: string;
  cdata?: string;
}

export interface TurnstileVerifyOptions {
  allowedActions?: string[];
}

function getExpectedHostnames(): Set<string> {
  const configured = (process.env.TURNSTILE_HOSTNAMES || '')
    .split(',')
    .map((h) => h.trim().toLowerCase())
    .filter(Boolean);

  if (configured.length > 0) {
    if (process.env.NODE_ENV === 'production') {
      return new Set(configured.filter((h) => h !== 'localhost' && h !== '127.0.0.1'));
    }
    return new Set(configured);
  }

  const defaults = [
    'growmybiz24.com',
    'www.growmybiz24.com',
    'growmybizz.vercel.app',
    'growmybiz24-divyanshguptatechin.vercel.app',
  ];
  if (process.env.VERCEL_URL) {
    defaults.push(process.env.VERCEL_URL.trim().toLowerCase());
  }
  if (process.env.VERCEL_BRANCH_URL) {
    defaults.push(process.env.VERCEL_BRANCH_URL.trim().toLowerCase());
  }
  if (process.env.NODE_ENV !== 'production') {
    defaults.push('localhost', '127.0.0.1');
  }
  return new Set(defaults.filter(Boolean));
}

export async function verifyTurnstileToken(
  token?: string | null,
  remoteIp?: string,
  options?: TurnstileVerifyOptions
): Promise<{ success: boolean; error?: string }> {
  const secretKey =
    process.env.TURNSTILE_SECRET_KEY ||
    // Official Cloudflare testing secret (always passes in development)
    (process.env.NODE_ENV !== 'production'
      ? '1x0000000000000000000000000000000AA'
      : '');

  // If Turnstile is unconfigured in production environment, log notice and permit fallback
  if (!secretKey) {
    if (process.env.NODE_ENV === 'production') {
      console.warn(
        '[SECURITY NOTICE] TURNSTILE_SECRET_KEY is not configured in environment. Skipping Turnstile gate.'
      );
    }
    return { success: true };
  }

  if (
    !token ||
    typeof token !== 'string' ||
    token.trim().length === 0 ||
    token.length > 2048
  ) {
    // If running in development without a token, allow test pass
    if (process.env.NODE_ENV !== 'production') {
      return { success: true };
    }
    return {
      success: false,
      error: 'Security verification token is missing. Please complete the verification.',
    };
  }

  try {
    const formData = new URLSearchParams();
    formData.append('secret', secretKey);
    formData.append('response', token.trim());
    if (remoteIp && remoteIp !== '127.0.0.1') {
      formData.append('remoteip', remoteIp);
    }

    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), 5000); // 5s timeout budget

    const res = await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: formData.toString(),
      signal: controller.signal,
      cache: 'no-store',
    });

    clearTimeout(timeoutId);

    if (!res.ok) {
      console.error('[SECURITY] Turnstile siteverify responded with HTTP status:', res.status);
      return { success: false, error: 'Verification service error. Please try again.' };
    }

    const data: TurnstileVerifyResponse = await res.json();

    if (data.success) {
      if (
        options?.allowedActions?.length &&
        data.action &&
        !options.allowedActions.includes(data.action)
      ) {
        console.warn('[SECURITY] Turnstile action mismatch:', data.action);
        return {
          success: false,
          error: 'Bot verification action mismatch. Please reload and try again.',
        };
      }

      if (process.env.TURNSTILE_SECRET_KEY && data.hostname) {
        const expectedHostnames = getExpectedHostnames();
        const host = data.hostname.trim().toLowerCase();
        if (expectedHostnames.size > 0 && !expectedHostnames.has(host)) {
          console.warn('[SECURITY] Turnstile hostname mismatch:', host);
          return {
            success: false,
            error: 'Bot verification hostname mismatch. Please reload and try again.',
          };
        }
      }

      return { success: true };
    }

    console.warn('[SECURITY] Turnstile verification failed. Error codes:', data['error-codes']);
    return {
      success: false,
      error: 'Bot verification failed. Please reload the page and try again.',
    };
  } catch (err: any) {
    if (err?.name === 'AbortError') {
      console.warn('[SECURITY] Turnstile siteverify timed out after 4s.');
    } else {
      console.error('[SECURITY] Error contacting Turnstile siteverify:', err);
    }

    // Fail closed once TURNSTILE_SECRET_KEY is configured in production
    if (process.env.NODE_ENV === 'production' && process.env.TURNSTILE_SECRET_KEY) {
      return {
        success: false,
        error: 'Security verification service temporarily unavailable. Please try again.',
      };
    }

    return { success: true };
  }
}
