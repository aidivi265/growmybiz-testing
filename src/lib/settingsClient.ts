'use client';

import type { SiteConfig } from '@/types';
import type { BookingConfig } from '@/data/bookingConfig';
import type { CurrencyConfig } from '@/data/currencyConfig';
import type { PageVisibility } from '@/lib/pageVisibility';

export interface ClientCtaContent {
  heading: string;
  subheading: string;
  primary_cta_label: string;
  primary_cta_href: string;
}

export interface ClientSettingsServiceItem {
  id: string;
  title: string;
  slug: string;
}

export interface ClientSettingsPayload {
  success: boolean;
  settings: SiteConfig;
  bookingConfig?: BookingConfig;
  currencyConfig?: CurrencyConfig;
  pageVisibility?: PageVisibility & Record<string, boolean>;
  ctaContent?: ClientCtaContent;
  services?: ClientSettingsServiceItem[];
}

let cachedSettingsPromise: Promise<ClientSettingsPayload | null> | null = null;
let cachedSettingsData: ClientSettingsPayload | null = null;
let lastFetchTime = 0;
const CACHE_TTL = 30 * 1000; // 30s in-memory client cache

export function invalidateClientSettings() {
  cachedSettingsData = null;
  cachedSettingsPromise = null;
  lastFetchTime = 0;
}

export async function getClientSettings(
  forceRefresh = false
): Promise<ClientSettingsPayload | null> {
  const now = Date.now();
  if (!forceRefresh && cachedSettingsData && now - lastFetchTime < CACHE_TTL) {
    return cachedSettingsData;
  }

  if (!forceRefresh && cachedSettingsPromise) {
    return cachedSettingsPromise;
  }

  cachedSettingsPromise = fetch('/api/settings', { cache: 'no-store' })
    .then((res): Promise<ClientSettingsPayload | null> =>
      res.ok ? (res.json() as Promise<ClientSettingsPayload>) : Promise.resolve(null)
    )
    .then((data) => {
      cachedSettingsData = data;
      lastFetchTime = Date.now();
      cachedSettingsPromise = null;
      return data;
    })
    .catch((err: unknown) => {
      cachedSettingsPromise = null;
      console.warn('Settings client fetch notice:', err);
      return null;
    });

  return cachedSettingsPromise;
}
