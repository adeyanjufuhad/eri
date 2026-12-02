"use client";

import { Wordmark } from "@/components/logo";
import { APK_URL } from "@/lib/download";

const links = [
  ["how", "The problem"],
  ["sale", "How it works"],
  ["fakes", "Fake receipts"],
  ["books", "Books"],
  ["privacy", "Privacy"],
] as const;

// Floating liquid-glass bar, fixed at page level so it sits above every pinned section's stacking context.
// The glass: blur + saturation everywhere; in Chromium, an SVG displacement filter also refracts what scrolls
// underneath (see .glass in globals.css). The links are plain anchors: clicking one jumps to its section.
export function SiteNav() {
  return (
    <header className="fixed inset-x-3 top-3 z-50 sm:inset-x-6" data-enter="nav">
      <nav className="glass mx-auto flex h-14 max-w-5xl items-center justify-between gap-4 rounded-full pl-5 pr-2 sm:pl-6">
        <a href="#" aria-label="Eri home">
          <Wordmark className="h-6 w-auto sm:h-7" />
        </a>

        <div className="hidden items-center gap-1 lg:flex">
          {links.map(([id, label]) => (
            <a
              key={id}
              href={`#${id}`}
              className="rounded-full px-3 py-2 text-sm font-medium text-foreground/70 transition-colors duration-150 ease-out hover:text-foreground"
            >
              {label}
            </a>
          ))}
        </div>

        <a
          href={APK_URL}
          className="relative rounded-full bg-foreground px-5 py-2.5 text-sm font-semibold text-background transition-[background-color,transform] duration-150 ease-out hover:bg-primary active:scale-[0.97]"
        >
          <span className="sm:hidden">Get the app</span>
          <span className="max-sm:hidden">Download the app</span>
        </a>
      </nav>

      {/* refraction map for the glass (Chromium applies it via backdrop-filter: url(#eri-glass)) */}
      <svg aria-hidden width="0" height="0" className="absolute">
        <filter id="eri-glass" x="0" y="0" width="100%" height="100%" colorInterpolationFilters="sRGB">
          <feTurbulence type="fractalNoise" baseFrequency="0.006 0.02" numOctaves="2" seed="7" result="noise" />
          <feGaussianBlur in="noise" stdDeviation="2" result="soft" />
          <feDisplacementMap in="SourceGraphic" in2="soft" scale="26" xChannelSelector="R" yChannelSelector="G" result="bent" />
          <feGaussianBlur in="bent" stdDeviation="5" />
        </filter>
      </svg>
    </header>
  );
}
