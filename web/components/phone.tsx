import { naira } from "@/lib/naira";
import { Wordmark } from "@/components/logo";

type Verdict = "landed" | "not-received" | "suspicious";

const feed: { item: string; who: string; kobo: number; verdict: Verdict; label: string }[] = [
  { item: "Ankara Gown", who: "Chioma O.", kobo: 2_500_000, verdict: "landed", label: "Landed" },
  { item: "Adire Two-piece", who: "Amaka E.", kobo: 1_800_000, verdict: "landed", label: "Landed" },
  { item: "Receipt check", who: "Tunde B.", kobo: 4_500_000, verdict: "not-received", label: "Not received" },
  { item: "Aso-oke Cap", who: "Femi A.", kobo: 850_000, verdict: "landed", label: "Landed" },
];

const dot: Record<Verdict, string> = {
  landed: "bg-landed",
  "not-received": "bg-not-received",
  suspicious: "bg-suspicious",
};

// The device shell. Concentric corners: outer radius = inner (screen) radius + padding (bezel).
const SCREEN_RADIUS = 34;
const BEZEL = 10;

export function PhoneShell({ children }: { children: React.ReactNode }) {
  return (
    <div
      className="relative w-[280px] bg-foreground shadow-[0_40px_80px_-30px_rgb(15_20_29/0.55)] sm:w-[300px]"
      style={{ padding: BEZEL, borderRadius: SCREEN_RADIUS + BEZEL }}
    >
      <div className="relative overflow-hidden bg-background" style={{ borderRadius: SCREEN_RADIUS }}>
        <StatusBar />
        {children}
      </div>
    </div>
  );
}

function StatusBar() {
  return (
    <div className="flex items-center justify-between px-6 pt-3 text-[11px] font-semibold tabular">
      <span>9:41</span>
      <span className="h-[18px] w-[72px] rounded-full bg-foreground" aria-hidden />
      <span>87%</span>
    </div>
  );
}

// The photo's blank screen, as a fraction of hand-phone.webp (700×1266), measured from the source still.
const SCREEN = { left: "15.71%", top: "2.84%", width: "58.29%", height: "73.30%" };

// A real hand holding the phone (Flow still, cut out), with the live dashboard laid over its blank screen.
// Built at 446px wide so the screen is exactly 260px, the width the dashboard is designed at.
export function HandPhone({ children }: { children?: React.ReactNode }) {
  return (
    <div className="relative w-[446px]">
      {/* eslint-disable-next-line @next/next/no-img-element -- transparent cutout, sized by its container */}
      <img src="/media/hand-phone.webp" alt="" width={700} height={1266} fetchPriority="high" className="block w-full" />
      <div className="absolute overflow-hidden bg-background" style={{ ...SCREEN, borderRadius: 19 }}>
        <StatusBar />
        <Dashboard />
      </div>
      {children}
    </div>
  );
}

// A still of the app's Today screen (app/lib/features/home_screen.dart), so the site shows the app as it is:
// the wordmark row, the Magic Bento summary (money in is the only solid tile; then Sales/Profit and
// Net/Spent at unequal widths), the feed, and the liquid-glass tab bar with its thumb on Today.
// Today's numbers add up: ₦25,000 + ₦18,000 + ₦8,500 landed; Tunde's ₦45,000 receipt was fake.
const IN = 5_150_000;
const PROFIT = 1_540_000;
const SPENT = 150_000;

function Dashboard() {
  return (
    <div className="px-3.5 pt-3">
      <div className="flex items-center justify-between">
        <Wordmark className="h-[15px] w-auto" />
        <div className="flex gap-1.5" aria-hidden>
          <span className="size-6 rounded-full bg-card shadow-soft" />
          <span className="size-6 rounded-full bg-card shadow-soft" />
        </div>
      </div>
      <p className="mt-2.5 text-[11px] text-muted-foreground">Good afternoon</p>

      {/* Magic Bento, as in the app */}
      <div className="mt-2 rounded-[18px] bg-[#132334] px-3.5 pb-3.5 pt-3 text-white">
        <div className="flex items-baseline justify-between gap-2 text-[10px]">
          <span className="text-white/85">Real money in today</span>
          <span className="text-white/60">from bank alerts</span>
        </div>
        <p className="mt-1.5 font-display text-[30px] font-semibold leading-none tracking-[-0.03em] tabular">{naira(IN)}</p>
      </div>
      <div className="mt-1.5 grid grid-cols-[2fr_3fr] gap-1.5">
        <Tile label="Sales" value="3" />
        <Tile label="Profit" value={naira(PROFIT)} tone="text-landed" />
      </div>
      <div className="mt-1.5 grid grid-cols-[3fr_2fr] gap-1.5">
        <Tile label="Net today" value={naira(PROFIT - SPENT)} />
        <Tile label="Spent" value={naira(SPENT)} />
      </div>

      <ul className="mt-2.5 divide-y divide-border overflow-hidden rounded-[18px] bg-card shadow-soft">
        {feed.map((f) => (
          <li key={f.item} className="flex items-center gap-2.5 px-3 py-2">
            <span className={`size-1.5 shrink-0 rounded-full ${dot[f.verdict]}`} aria-hidden />
            <div className="min-w-0 flex-1">
              <p className="truncate text-[11px] font-semibold">{f.item}</p>
              <p className="truncate text-[9.5px] text-muted-foreground">{f.who}</p>
            </div>
            <div className="text-right">
              <p className="text-[11px] font-semibold tabular">
                {f.verdict === "landed" ? "+" : ""}
                {naira(f.kobo)}
              </p>
              <p className={`text-[9.5px] font-medium ${f.verdict === "landed" ? "text-landed" : "text-not-received"}`}>
                {f.label}
              </p>
            </div>
          </li>
        ))}
      </ul>

      {/* the liquid-glass slider nav (React Bits Glass Surface in the app): frosted bar, glass thumb on Today */}
      <div className="absolute inset-x-3 bottom-3" aria-hidden>
      <div className="glass grid h-11 grid-cols-3 items-center rounded-full px-1 text-[9.5px] font-semibold">
        <span className="absolute inset-y-1 left-1 w-[calc((100%-0.5rem)/3)] rounded-full bg-[#132334]/90 shadow-[inset_0_1px_0_rgb(255_255_255/0.15),0_4px_12px_-6px_rgb(15_20_29/0.35)]" />
        <span className="relative text-center text-white">Today</span>
        <span className="relative text-center text-muted-foreground">Products</span>
        <span className="relative text-center text-muted-foreground">Orders</span>
      </div>
      </div>
    </div>
  );
}

function Tile({ label, value, tone = "" }: { label: string; value: string; tone?: string }) {
  return (
    <div className="rounded-[14px] bg-card px-3 py-2 shadow-soft">
      <p className="text-[9.5px] text-muted-foreground">{label}</p>
      <p className={`mt-0.5 font-display text-[15px] font-semibold leading-tight tracking-[-0.02em] tabular ${tone}`}>{value}</p>
    </div>
  );
}
