import React from 'react';
import { fetchLegalDoc } from '@/lib/dal';
import { sanitizeSafeHref } from '@/lib/sanitizer';

interface LegalDocViewProps {
  slug: string;
  defaultTitle?: string;
  children?: React.ReactNode;
}

function renderFormattedInline(text: string): React.ReactNode {
  const parts: React.ReactNode[] = [];
  const regex = /(\*\*[^*]+\*\*|\[[^\]]+\]\([^)]+\)|[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,})/g;
  let lastIndex = 0;
  let match: RegExpExecArray | null;

  while ((match = regex.exec(text)) !== null) {
    if (match.index > lastIndex) {
      parts.push(text.slice(lastIndex, match.index));
    }
    const token = match[0];
    if (token.startsWith('**') && token.endsWith('**')) {
      parts.push(
        <strong key={match.index} className="font-semibold text-[#0F1C31]">
          {token.slice(2, -2)}
        </strong>
      );
    } else if (token.startsWith('[') && token.includes('](') && token.endsWith(')')) {
      const closingBracket = token.indexOf('](');
      const label = token.slice(1, closingBracket);
      const href = token.slice(closingBracket + 2, -1);
      const safeHref = sanitizeSafeHref(href);
      if (safeHref) {
        const isInternal = safeHref.startsWith('/') || safeHref.startsWith('#');
        parts.push(
          <a
            key={match.index}
            href={safeHref}
            className="text-[#477BDB] hover:underline"
            {...(!isInternal ? { target: '_blank', rel: 'noopener noreferrer' } : {})}
          >
            {label}
          </a>
        );
      } else {
        parts.push(label);
      }
    } else if (token.includes('@')) {
      parts.push(
        <a key={match.index} href={`mailto:${token}`} className="text-[#477BDB] hover:underline">
          {token}
        </a>
      );
    } else {
      parts.push(token);
    }
    lastIndex = match.index + token.length;
  }

  if (lastIndex < text.length) {
    parts.push(text.slice(lastIndex));
  }

  return parts.length > 0 ? parts : text;
}

type LegalBlock =
  | { type: 'h1' | 'h2' | 'h3'; text: string }
  | { type: 'ul'; items: string[] }
  | { type: 'p'; text: string };

function parseLegalMarkdown(markdown: string): LegalBlock[] {
  const lines = markdown.replace(/\r\n/g, '\n').split('\n');
  const blocks: LegalBlock[] = [];
  let listItems: string[] = [];
  let paraLines: string[] = [];

  const flushList = () => {
    if (listItems.length > 0) {
      blocks.push({ type: 'ul', items: listItems });
      listItems = [];
    }
  };

  const flushPara = () => {
    if (paraLines.length > 0) {
      blocks.push({ type: 'p', text: paraLines.join(' ') });
      paraLines = [];
    }
  };

  for (const rawLine of lines) {
    const trimmed = rawLine.trim();
    if (!trimmed) {
      flushList();
      flushPara();
      continue;
    }

    if (trimmed.startsWith('### ')) {
      flushList();
      flushPara();
      blocks.push({ type: 'h3', text: trimmed.slice(4).trim() });
    } else if (trimmed.startsWith('## ')) {
      flushList();
      flushPara();
      blocks.push({ type: 'h2', text: trimmed.slice(3).trim() });
    } else if (trimmed.startsWith('# ')) {
      flushList();
      flushPara();
      blocks.push({ type: 'h1', text: trimmed.slice(2).trim() });
    } else if (/^[-*]\s+/.test(trimmed)) {
      flushPara();
      listItems.push(trimmed.replace(/^[-*]\s+/, ''));
    } else {
      flushList();
      paraLines.push(trimmed);
    }
  }

  flushList();
  flushPara();
  return blocks;
}

export default async function LegalDocView({ slug, children }: LegalDocViewProps) {
  const dynamicContent = await fetchLegalDoc(slug, '');

  if (dynamicContent && dynamicContent.trim().length > 0) {
    const blocks = parseLegalMarkdown(dynamicContent);
    return (
      <div className="prose-legal space-y-5 text-[#3D4F63]">
        {blocks.map((block, idx) => {
          if (block.type === 'h1') {
            return (
              <h1 key={idx} className="text-2xl font-bold text-[#0F1C31] pt-4 first:pt-0">
                {renderFormattedInline(block.text)}
              </h1>
            );
          }
          if (block.type === 'h2') {
            return (
              <h2 key={idx} className="text-lg sm:text-xl font-bold text-[#0F1C31] pt-4 first:pt-0">
                {renderFormattedInline(block.text)}
              </h2>
            );
          }
          if (block.type === 'h3') {
            return (
              <h3 key={idx} className="text-base sm:text-lg font-semibold text-[#0F1C31] pt-2">
                {renderFormattedInline(block.text)}
              </h3>
            );
          }
          if (block.type === 'ul') {
            return (
              <ul key={idx} className="list-disc pl-5 space-y-2 text-[#3D4F63] text-sm sm:text-[0.9375rem] leading-relaxed">
                {block.items.map((item, iIdx) => (
                  <li key={iIdx}>{renderFormattedInline(item)}</li>
                ))}
              </ul>
            );
          }
          return (
            <p key={idx} className="text-[#3D4F63] text-sm sm:text-[0.9375rem] leading-relaxed">
              {renderFormattedInline(block.text)}
            </p>
          );
        })}
      </div>
    );
  }

  return <>{children}</>;
}
