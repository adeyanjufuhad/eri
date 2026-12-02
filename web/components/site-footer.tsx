"use client";

import { useRef } from "react";
import { gsap, useGSAP } from "@/lib/gsap";
import { Wordmark } from "@/components/logo";
import { APK_URL } from "@/lib/download";
import { AdirePattern, AsoOkeStripe } from "@/components/african";
import { Reveal } from "@/components/reveal";

const links: [string, string][] = [
  ["#how", "The problem"],
  ["#sale", "How it works"],
  ["#fakes", "Fake receipts"],
  ["#canary", "Warn other sellers"],
  ["#books", "Books"],
  ["#privacy", "Your privacy"],
];
const banks = ["GTBank", "OPay", "Moniepoint", "Kuda", "PalmPay", "Zenith", "UBA", "Access"];

// The closing band: the one dark surface on the page (--footer). Last call to action, every section one
// click away, and a giant wordmark that rises into place as the footer scrolls in (scrubbed; static for
// reduced motion).
export function SiteFooter() {
  const root = useRef<HTMLElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add("(prefers-reduced-motion: no-preference)", () => {
        gsap.fromTo(
          "[data-bigmark]",
          { yPercent: 45 },
          {
            yPercent: 0,
            ease: "none",
            scrollTrigger: { trigger: root.current, start: "top bottom", end: "bottom bottom", scrub: 0.6 },
          },
        );
      });
      return () => mm.revert();
    },
    { scope: root },
  );

  return (
    <footer ref={root} className="relative isolate overflow-hidden rounded-t-[32px] bg-footer text-white sm:rounded-t-[48px]">
      {/* aso-oke: a woven stripe along the top edge */}
      <AsoOkeStripe className="absolute inset-x-0 top-0 h-2" />
      {/* adire, faint on the dark band */}
      <AdirePattern id="adire-footer" tile={104} className="absolute inset-0 -z-10 text-white/[0.045]" />
      <div className="mx-auto max-w-6xl px-4 pt-20 sm:px-8 sm:pt-28">
        {/* last call */}
        <Reveal group className="flex flex-col gap-8 border-b border-white/10 pb-14 md:flex-row md:items-end md:justify-between">
          <h2 className="max-w-2xl font-display text-[clamp(2.25rem,5.5vw,4.5rem)] font-semibold leading-[1.02] tracking-[-0.035em]">
            Stop shipping
            <br />
            to <span className="text-[#8a95ff]">screenshots.</span>
          </h2>
          <div className="flex flex-col items-start gap-3 sm:flex-row sm:items-center">
            <a
              href={APK_URL}
              className="rounded-full bg-primary px-6 py-3.5 text-center text-sm font-semibold text-white transition-[background-color,transform] duration-150 ease-out hover:bg-primary-bright active:scale-[0.97]"
            >
              Download for Android
            </a>
            <a
              href="#how"
              className="px-2 py-3.5 text-center text-sm font-semibold text-white/80 underline decoration-white/25 underline-offset-4 transition-colors duration-150 ease-out hover:text-white hover:decoration-white"
            >
              See how it works
            </a>
          </div>
        </Reveal>

        {/* brand, one row of links, the banks Eri reads */}
        <div className="grid gap-10 py-14 md:grid-cols-[1.2fr_1fr] md:items-end">
          <div>
            <Wordmark className="h-8 w-auto text-white" />
            <p className="mt-4 max-w-sm text-sm leading-relaxed text-white/60">
              Proof, not screenshots. Eri reads the bank alerts on your Android phone and keeps your books honest.
              Built for Nigerian sellers on Instagram, WhatsApp and TikTok.
            </p>
            <nav aria-label="Footer" className="mt-6 flex flex-wrap gap-x-5 gap-y-2">
              {links.map(([href, label]) => (
                <a key={href} href={href} className="text-sm text-white/75 transition-colors duration-150 ease-out hover:text-white">
                  {label}
                </a>
              ))}
            </nav>
          </div>
          <div>
            <p className="text-sm text-white/45">Reads alerts from</p>
            <p className="mt-2 text-sm text-white/80">
              {banks.join(" · ")} <span className="text-white/45">and more soon</span>
            </p>
          </div>
        </div>

        {/* status row */}
        <div className="flex flex-col gap-3 border-t border-white/10 py-5 text-xs text-white/50 sm:flex-row sm:items-center sm:justify-between">
          <span className="flex items-center gap-2">
            <span className="size-1.5 rounded-full bg-[#58b575]" aria-hidden /> Your bank messages stay on your phone
          </span>
          <span>Android · Built for Mavuly Hackathon 2026</span>
          <a href="#" className="text-white/70 transition-colors duration-150 ease-out hover:text-white">
            Back to top ↑
          </a>
        </div>
      </div>

      {/* the sign-off: a giant wordmark running edge to edge, cropped by the bottom of the page */}
      {/* cropped at ~81% of the letters' height, just below the scan-line slot, like the hero's "PROOF" */}
      <div aria-hidden className="mt-4 aspect-[112/39] overflow-hidden px-2 sm:px-4">
        <div data-bigmark>
          <Wordmark className="block h-auto w-full text-white" />
        </div>
      </div>
    </footer>
  );
}
