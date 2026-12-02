import { AsoOkeStripe } from "@/components/african";

// Shared look for every section after the hero: a quiet editorial marker (the step number in the display face, a
// short aso-oke woven tick, then the label), not a pill with a dot. One heading style for all sections.

export function SectionTag({ step, children }: { step?: number; children: React.ReactNode }) {
  return (
    <p className="flex items-center gap-3 text-sm font-medium text-muted-foreground">
      {step !== undefined && (
        <span className="font-display text-base font-semibold text-foreground tabular">
          {String(step).padStart(2, "0")}
        </span>
      )}
      <AsoOkeStripe className="h-1.5 w-8 rounded-[2px]" />
      <span>{children}</span>
    </p>
  );
}

// Section heading: Lexend semibold, sentence case, tight but not cramped.
export const h2Class =
  "font-display text-[clamp(2rem,4.4vw,3.5rem)] font-semibold leading-[1.05] tracking-[-0.03em] text-balance";
