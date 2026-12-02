import { SectionTag, h2Class } from "@/components/stage-frame";
import { Reveal } from "@/components/reveal";

// §8: what stays on the phone vs what's backed up to the seller's account, in plain words (no field names, no
// "hashes"). Mirrors docs/DATA_MODEL.md: raw alert text never leaves; the backup holds the parsed fields only.
// Static: nothing here needs motion.
const stays = [
  "The full bank message, word for word",
  "Your balance and your account number",
  "Your WhatsApp chats and SMS: Eri never reads them",
  "Receipt pictures you check",
];
const backedUp: [string, string][] = [
  ["How much", "₦25,000 came in"],
  ["From who", "CHIOMA OKAFOR"],
  ["What they wrote", "“ankara gown”"],
  ["When", "21 Nov, 2:14 PM"],
];

export function Privacy() {
  return (
    <section id="privacy" className="relative px-5 py-28 sm:px-8 sm:py-40" aria-labelledby="privacy-title">
      <div className="mx-auto w-full max-w-6xl">
        <Reveal group>
        <SectionTag>Your privacy</SectionTag>
        <h2 id="privacy-title" className={`mt-5 max-w-3xl ${h2Class}`}>
          Your bank messages stay on your phone.
        </h2>
        <p className="mt-4 max-w-xl text-sm text-muted-foreground sm:text-base">
          Eri reads your alerts right there on your phone. Only what your books need is backed up to your account,
          so a new phone gets your sales back. Nothing else goes anywhere.
        </p>
        </Reveal>

        <Reveal group className="mt-12 grid items-stretch gap-4 md:grid-cols-[1fr_auto_1fr] md:gap-0">
          {/* inside the phone */}
          <div className="rounded-3xl bg-card p-6 shadow-soft sm:p-8">
            <p className="text-sm font-semibold">Stays on your phone</p>
            <div className="mt-4 rounded-2xl bg-muted p-4 text-[13px] leading-relaxed text-muted-foreground">
              GTBank: Acct 01******89 Cr NGN25,000.00 from CHIOMA OKAFOR Desc: ankara gown Avail Bal: NGN412,300.00
            </div>
            <ul className="mt-4 space-y-2 text-sm">
              {stays.map((s) => (
                <li key={s} className="flex gap-2">
                  <span className="mt-[0.4em] size-1.5 shrink-0 rounded-full bg-foreground" aria-hidden />
                  {s}
                </li>
              ))}
            </ul>
          </div>

          {/* the line */}
          <div className="flex items-center justify-center py-3 md:w-24 md:py-0" aria-hidden>
            <div className="relative h-px w-full border-t-2 border-dashed border-primary/60 md:h-full md:w-px md:border-l-2 md:border-t-0">
              <span className="absolute left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 whitespace-nowrap rounded-full bg-primary px-3 py-1 text-[11px] font-semibold text-primary-foreground">
                only this
              </span>
            </div>
          </div>

          {/* what's backed up */}
          <div className="rounded-3xl border border-border bg-card/60 p-6 sm:p-8">
            <p className="text-sm font-semibold text-primary">Backed up to your Eri account</p>
            <dl className="mt-4 divide-y divide-border rounded-2xl bg-card px-4 text-sm">
              {backedUp.map(([k, v]) => (
                <div key={k} className="flex justify-between gap-4 py-2.5">
                  <dt className="text-muted-foreground">{k}</dt>
                  <dd className="truncate text-right font-medium">{v}</dd>
                </div>
              ))}
            </dl>
            <p className="mt-4 text-sm text-muted-foreground">
              That&rsquo;s all. No balance, no account number, no chats. Eri never asks for your bank login or PIN,
              and nobody else can open your backup.
            </p>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
