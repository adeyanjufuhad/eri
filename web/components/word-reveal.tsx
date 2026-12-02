"use client";

import ScrollReveal from "@/components/reactbits/ScrollReveal";
import { Reveal } from "@/components/reveal";

const lines: { text: string; accent?: boolean }[] = [
  { text: "Customers send screenshots." },
  { text: "Screenshots lie." },
  { text: "Bank alerts don’t.", accent: true },
];

// The three pains, each answered by one step further down the page.
const pains = [
  {
    title: "Fake “paid” screenshots",
    body: "An edited receipt looks exactly like a real one. You ship, and the money never comes.",
    fix: "Step 2 checks it",
    href: "#fakes",
  },
  {
    title: "Checking every bank app",
    body: "“I don pay, check am.” So you open GTBank, OPay, Moniepoint and Kuda between orders, all day.",
    fix: "Step 1 sees every payment",
    href: "#sale",
  },
  {
    title: "Books that don’t add up",
    body: "Sales live in chats, alerts and memory. At month end, nobody knows the real profit.",
    fix: "Step 4 writes them for you",
    href: "#books",
  },
];

// §2 The problem: React Bits Scroll Reveal lights the words as they scroll past (scrubbed), then the three
// pains follow as a numbered editorial list (hairlines, no cards), each pointing at the step that fixes it.
export function WordReveal() {
  return (
    <section id="how" className="relative px-5 py-[22vh] sm:px-8" aria-labelledby="problem-title">
      <div className="mx-auto w-full max-w-5xl">
        <h2 id="problem-title" className="sr-only">
          The problem
        </h2>
        {lines.map((l) => (
          <ScrollReveal
            key={l.text}
            baseOpacity={0.15}
            enableBlur={false}
            baseRotation={0}
            containerClassName="!my-0"
            textClassName={`font-display !text-[clamp(2.25rem,6.2vw,5.25rem)] !font-semibold !leading-[1.04] tracking-[-0.035em] ${l.accent ? "text-primary" : ""}`}
          >
            {l.text}
          </ScrollReveal>
        ))}

        <Reveal as="ol" group className="mt-20 border-t border-foreground/10 sm:mt-28">
          {pains.map((p, i) => (
            <li
              key={p.title}
              className="grid gap-x-8 gap-y-2 border-b border-foreground/10 py-7 sm:grid-cols-[4.5rem_1fr_auto] sm:items-baseline sm:py-9"
            >
              <span className="font-display text-[2.5rem] font-semibold leading-none tracking-[-0.04em] text-not-received/80 tabular">
                {String(i + 1).padStart(2, "0")}
              </span>
              <div className="max-w-xl">
                <h3 className="font-display text-xl font-semibold tracking-[-0.02em] sm:text-2xl">{p.title}</h3>
                <p className="mt-2 text-[15px] leading-relaxed text-muted-foreground sm:text-base">{p.body}</p>
              </div>
              <a
                href={p.href}
                className="w-fit text-sm font-semibold text-primary underline decoration-primary/30 underline-offset-4 transition-[text-decoration-color] duration-150 ease-out hover:decoration-primary"
              >
                {p.fix} <span aria-hidden>→</span>
              </a>
            </li>
          ))}
        </Reveal>

        <Reveal as="p" className="mt-14 max-w-2xl font-display text-[clamp(1.25rem,2.4vw,1.75rem)] font-semibold leading-snug tracking-[-0.02em]">
          Eri fixes all three from one place: <span className="text-primary">the bank alerts already on your phone.</span>
        </Reveal>
      </div>
    </section>
  );
}
