// African texture for the site, drawn in-house (no stock imagery):
//  - Adire: Yoruba indigo resist-dye cloth from Abeokuta and Ibadan. Its hand-drawn motifs are repeated in a grid:
//    concentric circles (like Olokun), rows of dots, crosses and lines, and a running wave. Eri's blue and navy
//    are already the colours of indigo adire, so the pattern sits on them naturally.
//  - Aso-oke: the hand-woven Yoruba strip cloth worn for celebrations. Its bands of colour with fine weave ticks
//    become a thin stripe used as an accent.
// Both are decoration: aria-hidden, drawn in currentColor or fixed brand tones, no motion.

/** A repeating adire panel. Size and colour come from the parent (className: e.g. "text-white/15"). */
export function AdirePattern({ id, className = "", tile = 96 }: { id: string; className?: string; tile?: number }) {
  return (
    <svg aria-hidden className={`pointer-events-none ${className}`} width="100%" height="100%">
      <defs>
        <pattern id={id} width={tile} height={tile} patternUnits="userSpaceOnUse" viewBox="0 0 96 96">
          <g fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round">
            {/* top left: concentric circles with a seed in the middle */}
            <circle cx="24" cy="24" r="15" />
            <circle cx="24" cy="24" r="9" />
            <circle cx="24" cy="24" r="2.5" fill="currentColor" stroke="none" />
            {/* top right: a cross of lines with a dot in each quarter */}
            <path d="M60 24h24M72 12v24" />
            <circle cx="65" cy="17" r="1.6" fill="currentColor" stroke="none" />
            <circle cx="79" cy="17" r="1.6" fill="currentColor" stroke="none" />
            <circle cx="65" cy="31" r="1.6" fill="currentColor" stroke="none" />
            <circle cx="79" cy="31" r="1.6" fill="currentColor" stroke="none" />
            {/* bottom left: a ladder (rungs between two rails) */}
            <path d="M10 58v28M38 58v28M10 64h28M10 72h28M10 80h28" />
            {/* bottom right: a running wave over a row of dots */}
            <path d="M56 66q6-7 12 0t12 0 12 0" />
            <path d="M56 76q6-7 12 0t12 0 12 0" />
            {[58, 66, 74, 82, 90].map((x) => (
              <circle key={x} cx={x} cy="86" r="1.4" fill="currentColor" stroke="none" />
            ))}
          </g>
        </pattern>
      </defs>
      <rect width="100%" height="100%" fill={`url(#${id})`} />
    </svg>
  );
}

/** A thin aso-oke woven stripe: bands of indigo, gold, green and red with fine weave ticks. */
export function AsoOkeStripe({ className = "" }: { className?: string }) {
  return (
    <span
      aria-hidden
      className={`pointer-events-none block ${className}`}
      style={{
        backgroundImage: [
          // the weave: fine dark ticks across every band
          "repeating-linear-gradient(90deg, transparent 0 5px, rgb(0 0 0 / 0.18) 5px 6px)",
          // the bands
          "repeating-linear-gradient(90deg, #132334 0 22px, #e8a317 22px 30px, #3b5bff 30px 46px, #e8a317 46px 50px, #2b7a47 50px 62px, #c62b29 62px 68px, #132334 68px 80px)",
        ].join(", "),
      }}
    />
  );
}
