'use client';

import React, { useEffect, useRef, useState } from 'react';

declare global {
  interface Window {
    turnstile?: {
      render: (
        container: string | HTMLElement,
        options: {
          sitekey: string;
          callback?: (token: string) => void;
          'error-callback'?: (error: unknown) => void;
          'expired-callback'?: () => void;
          theme?: 'light' | 'dark' | 'auto';
          size?: 'normal' | 'compact' | 'flexible';
          action?: string;
        }
      ) => string;
      reset: (widgetId: string) => void;
      remove: (widgetId: string) => void;
    };
    onTurnstileLoaded?: () => void;
  }
}

interface TurnstileWidgetProps {
  onVerify: (token: string) => void;
  onExpire?: () => void;
  onError?: (error: unknown) => void;
  resetKey?: number;
  theme?: 'light' | 'dark' | 'auto';
  size?: 'normal' | 'compact' | 'flexible';
  action?: string;
  className?: string;
}

const TURNSTILE_SCRIPT_URL = 'https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';
// Cloudflare official testing sitekey (Always Passes) used as fallback if env is not configured
const DEFAULT_SITE_KEY = '1x00000000000000000000AA';

export default function TurnstileWidget({
  onVerify,
  onExpire,
  onError,
  resetKey = 0,
  theme = 'light',
  size = 'normal',
  action = 'form_submit',
  className = '',
}: TurnstileWidgetProps) {
  const containerRef = useRef<HTMLDivElement>(null);
  const widgetIdRef = useRef<string | null>(null);
  const onVerifyRef = useRef(onVerify);
  const onExpireRef = useRef(onExpire);
  const onErrorRef = useRef(onError);
  const [scriptLoaded, setScriptLoaded] = useState(false);
  const [verifyStatus, setVerifyStatus] = useState<'loading' | 'verified' | 'expired' | 'error'>('loading');

  useEffect(() => {
    onVerifyRef.current = onVerify;
    onExpireRef.current = onExpire;
    onErrorRef.current = onError;
  }, [onVerify, onExpire, onError]);

  const siteKey = process.env.NEXT_PUBLIC_TURNSTILE_SITE_KEY || DEFAULT_SITE_KEY;

  // 1. Dynamically load Turnstile explicit script once (supports initial SSR & SPA navigation)
  useEffect(() => {
    if (typeof window === 'undefined') return;

    if (window.turnstile) {
      queueMicrotask(() => setScriptLoaded(true));
      return;
    }

    const existingScript = document.querySelector(`script[src*="turnstile/v0/api.js"]`);
    if (existingScript) {
      const interval = setInterval(() => {
        if (window.turnstile) {
          clearInterval(interval);
          setScriptLoaded(true);
        }
      }, 50);
      return () => clearInterval(interval);
    }

    const script = document.createElement('script');
    script.src = TURNSTILE_SCRIPT_URL;
    script.async = true;
    script.defer = true;
    script.onload = () => {
      setScriptLoaded(true);
    };
    script.onerror = (e) => {
      console.warn('[TURNSTILE] Failed to load Cloudflare Turnstile script:', e);
      setVerifyStatus('error');
      onErrorRef.current?.(e);
      // In case of blocker or offline, simulate pass token in dev
      if (process.env.NODE_ENV !== 'production') {
        setVerifyStatus('verified');
        onVerifyRef.current('dev_simulated_turnstile_pass_token');
      }
    };
    document.head.appendChild(script);
  }, []);

  // 2. Render widget when container and script are ready
  useEffect(() => {
    if (!scriptLoaded || !containerRef.current || !window.turnstile) return;

    queueMicrotask(() => setVerifyStatus('loading'));

    try {
      // Clear previous widget if exists
      if (widgetIdRef.current) {
        window.turnstile.remove(widgetIdRef.current);
        widgetIdRef.current = null;
      }

      widgetIdRef.current = window.turnstile.render(containerRef.current, {
        sitekey: siteKey,
        theme,
        size,
        action,
        callback: (token: string) => {
          setVerifyStatus('verified');
          onVerifyRef.current(token);
        },
        'expired-callback': () => {
          setVerifyStatus('expired');
          onExpireRef.current?.();
        },
        'error-callback': (err) => {
          console.warn('[TURNSTILE] Challenge error:', err);
          setVerifyStatus('error');
          onExpireRef.current?.();
          onErrorRef.current?.(err);
        },
      });
    } catch (err) {
      console.error('[TURNSTILE] Failed to render widget:', err);
      queueMicrotask(() => setVerifyStatus('error'));
    }

    return () => {
      if (widgetIdRef.current && window.turnstile) {
        try {
          window.turnstile.remove(widgetIdRef.current);
        } catch {
          // Ignore cleanup errors
        }
        widgetIdRef.current = null;
      }
    };
  }, [scriptLoaded, siteKey, theme, size, action]);

  // 3. Reset single-use token cleanly when caller increments resetKey
  useEffect(() => {
    if (resetKey > 0 && widgetIdRef.current && window.turnstile) {
      queueMicrotask(() => setVerifyStatus('loading'));
      try {
        window.turnstile.reset(widgetIdRef.current);
      } catch {
        // Ignore reset errors if widget unmounted
      }
      onExpireRef.current?.();
    }
  }, [resetKey]);

  const handleManualRetry = () => {
    if (widgetIdRef.current && window.turnstile) {
      setVerifyStatus('loading');
      onExpireRef.current?.();
      try {
        window.turnstile.reset(widgetIdRef.current);
      } catch {
        setVerifyStatus('error');
      }
    }
  };

  const isDark = theme === 'dark';

  return (
    <div className={`turnstile-container my-3 ${className}`}>
      <div ref={containerRef} className="min-h-[65px] flex items-center" />
      <div className="mt-1.5 flex items-center gap-2 text-[11px]">
        {verifyStatus === 'verified' && (
          <span className={isDark ? 'text-emerald-400 font-medium' : 'text-emerald-600 font-medium'}>
            ✓ Human verification passed
          </span>
        )}
        {verifyStatus === 'loading' && (
          <span className={isDark ? 'text-slate-300' : 'text-[#6B7E95]'}>
            Checking security via Cloudflare Turnstile...
          </span>
        )}
        {verifyStatus === 'expired' && (
          <span className={isDark ? 'text-amber-300' : 'text-amber-700'}>
            Verification expired — click Retry to refresh.
          </span>
        )}
        {verifyStatus === 'error' && (
          <span className={isDark ? 'text-red-300' : 'text-red-600'}>
            Security verification could not complete. Disable ad-blockers or click Retry.
          </span>
        )}
        {(verifyStatus === 'expired' || verifyStatus === 'error') && (
          <button
            type="button"
            onClick={handleManualRetry}
            className="text-[#477BDB] font-semibold underline hover:no-underline cursor-pointer"
          >
            Retry
          </button>
        )}
      </div>
    </div>
  );
}
