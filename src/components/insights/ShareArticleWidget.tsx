'use client';

import { useState } from 'react';
import { Check, Copy, Share2 } from 'lucide-react';

interface ShareArticleWidgetProps {
  title: string;
  slug: string;
}

export default function ShareArticleWidget({ title, slug }: ShareArticleWidgetProps) {
  const [copied, setCopied] = useState(false);

  const getUrl = () => {
    if (typeof window !== 'undefined') return window.location.href;
    return `https://growmybiz24.com/insights/${slug}`;
  };

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(getUrl());
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      // Fallback ignored if clipboard blocked
    }
  };

  const handleWhatsAppShare = () => {
    const shareText = `${title} — ${getUrl()}`;
    window.open(`https://wa.me/?text=${encodeURIComponent(shareText)}`, '_blank', 'noopener,noreferrer');
  };

  const handleLinkedInShare = () => {
    window.open(
      `https://www.linkedin.com/sharing/share-offsite/?url=${encodeURIComponent(getUrl())}`,
      '_blank',
      'noopener,noreferrer'
    );
  };

  return (
    <div
      className="p-4 rounded-xl border border-[#DDE3EC]"
      style={{ background: '#F7F9FC' }}
    >
      <div className="flex items-center justify-center gap-1.5 text-[#0F1C31] text-xs font-semibold mb-2">
        <Share2 size={13} className="text-[#477BDB]" />
        <span>Share this guide</span>
      </div>
      <div className="flex items-center justify-center gap-2">
        <button
          type="button"
          onClick={handleCopy}
          className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg bg-white border border-[#DDE3EC] hover:border-[#477BDB] text-[11px] font-semibold text-[#0F1C31] transition-colors cursor-pointer"
        >
          {copied ? <Check size={12} className="text-emerald-600" /> : <Copy size={12} className="text-[#477BDB]" />}
          <span>{copied ? 'Copied' : 'Copy link'}</span>
        </button>
        <button
          type="button"
          onClick={handleWhatsAppShare}
          className="px-2.5 py-1.5 rounded-lg bg-[#25D366]/10 hover:bg-[#25D366]/20 border border-[#25D366]/30 text-[11px] font-semibold text-[#15803D] transition-colors cursor-pointer"
        >
          WhatsApp
        </button>
        <button
          type="button"
          onClick={handleLinkedInShare}
          className="px-2.5 py-1.5 rounded-lg bg-[#0A66C2]/10 hover:bg-[#0A66C2]/20 border border-[#0A66C2]/25 text-[11px] font-semibold text-[#0A66C2] transition-colors cursor-pointer"
        >
          LinkedIn
        </button>
      </div>
    </div>
  );
}
