# Component Sources (web landing page)

Pull components from these, then **restyle to `docs/DESIGN.md` tokens** (sharp corners, Eri colours). Never ship a component's default look unchanged. Record every component you take, and its source URL and license, in the table at the bottom.

| Library | Where | Notes |
|---|---|---|
| **React Bits** | https://reactbits.dev/c/components | Text animations (split/blur/shiny text, scroll reveal), backgrounds, cursors. Good for section 2 word reveal and hero background. |
| **Aceternity UI** | https://ui.aceternity.com/components | Parallax, sticky scroll reveal, container scroll animation, world map (section 7), spotlight/beams. |
| **BoardUI** | Launched on Product Hunt; install with `npx boardui add <component>` | 100+ React components incl. data charts. Use for the P&L chart (section 6). Confirm the docs URL before installing. |
| **HorizonX** | Premium library (search "HorizonX UI") | Premium/paid. Use only what's free, or what the owner (Fuhad) has access to. Ask before paying. |
| **ObsidianUI** | React component library (listed on Peerlist) | Confirm the official site and license before use. |
| **transitions.dev** | https://transitions.dev | Page/section transition ideas. Confirm what it offers when you open it. |
| **Bencho** | https://bencho.dev | 100+ live interactive React blocks and micro-interactions (press, hover, drag, loading, swipe, slide), e.g. Pay button, Confirm send, Tilt card, 3D bar chart, Shimmer text, Swipe deck, Time scrubber. Has Docs, MCP, Pricing and Licence pages: check install method and licence before use. Good fits: Pay/Confirm-send for the verdict reveal, Tilt card for hero alert cards, Shimmer text for "Checking…", 3D bar chart for the P&L section. |

Rules:
- Prefer copy-in (shadcn-style) components over npm dependencies.
- Check each library's license allows commercial use.
- Run `pick-ui-library` (in `.claude/skills`) before hand-rolling toasts, drawers, OTP inputs, etc.

## Components used

Shortlisted 21 Nov 2026 (status: shortlisted). Licences checked on each site that day:
React Bits = MIT + Commons Clause (fine for a product; we can't resell the components). Aceternity free components = Aceternity licence (end products OK). Bencho free blocks = MIT; Pro blocks need a paid account, and the Code pane shows which tier a block is, so check before copying.

| Component | Library | URL | License | Used in section | Status |
|---|---|---|---|---|---|
| Container Scroll Animation (phone rises + tilts toward camera) | Aceternity UI | https://ui.aceternity.com/components/container-scroll-animation | Aceternity (free) | 1 Hero | shortlisted |
| Tilted Card (3D-tilted bank alert cards in the fan) | React Bits | https://reactbits.dev/components/tilted-card | MIT + Commons Clause | 1 Hero | shortlisted |
| Hero blue grid stage | Hand-rolled CSS (`background-image` linear-gradient grid) | — | ours | 1 Hero | shortlisted (no lib needed) |
| Scroll Reveal (word-by-word opacity on scroll) | React Bits | https://reactbits.dev/text-animations/scroll-reveal | MIT + Commons Clause | 2 Word reveal | shortlisted |
| Toast stack (notification sliding down onto a stack) | Bencho | https://bencho.dev/blocks/toast-stack | MIT if free tier | 3 Alert lands, 5 "I don pay" | shortlisted |
| Rolling counter (stock 4→3, digits roll) | Bencho | https://bencho.dev/blocks/rolling-counter | MIT if free tier | 3 Alert lands | shortlisted |
| Count Up (profit +₦7,500, P&L totals) | React Bits | https://reactbits.dev/text-animations/count-up | MIT + Commons Clause | 3, 6 | shortlisted |
| Scanner (scan line sweeping both receipts) | React Bits | https://reactbits.dev/backgrounds/scanner | MIT + Commons Clause | 4 The fake | shortlisted |
| Text Type (verdict reasons type out) | React Bits | https://reactbits.dev/text-animations/text-type | MIT + Commons Clause | 4 The fake | shortlisted |
| 10-min ring timer | Hand-rolled SVG circle, `stroke-dashoffset` scrubbed | — | ours | 5 "I don pay" | shortlisted (no lib needed) |
| Stacked bars (sales / cost / expenses per day) | Bencho | https://bencho.dev/blocks/stacked-bars | MIT if free tier | 6 Books | shortlisted |
| World Map (dots + travelling arcs; crop to Nigeria) | Aceternity UI | https://ui.aceternity.com/components/world-map | Aceternity (free) | 7 Canary | shortlisted |
| Dot Grid (alt: vendor dots as a field) | React Bits | https://reactbits.dev/backgrounds/dot-grid | MIT + Commons Clause | 7 Canary | shortlisted |
| Bio → score morph | Hand-rolled `motion/react` `layoutId` | — | ours | 9 Eri Score | shortlisted (no lib needed) |

### In the site (21 Nov 2026)

Copied unchanged into `web/components/reactbits/`, each with a header naming its source and licence. That folder is excluded from lint because the published code trips two React hook rules.

| Component | Library | Source | License | Used in section | Status |
|---|---|---|---|---|---|
| Tilted Card | React Bits | https://reactbits.dev/r/TiltedCard-TS-TW.json | MIT + Commons Clause | 1 Hero: bank alert cards tilt and catch glare under the mouse | used |
| Scroll Reveal | React Bits | https://reactbits.dev/r/ScrollReveal-TS-TW.json | MIT + Commons Clause | 2 Word reveal (section is no longer pinned) | used |
| Count Up | React Bits | https://reactbits.dev/r/CountUp-TS-TW.json | MIT + Commons Clause | 3 Alert lands: profit ₦12,000 → ₦19,500 (`count`), stock 4 → 3 (`roll`) | used |
| Text Type | React Bits | https://reactbits.dev/r/TextType-TS-TW.json | MIT + Commons Clause | 4 The fake: verdict reasons type out | used |
| Spotlight Card | React Bits | https://reactbits.dev/r/SpotlightCard-TS-TW.json | MIT + Commons Clause | 2 The problem: the three pain cards (light theme, Eri blue glow that follows the pointer and keyboard focus; added 30 Nov, same component the app ports) | used |
| Stacked bars | Bencho (free) | https://github.com/cabralorenzo/bencho/tree/main/blocks/stacked-bars | MIT | 6 Books: 7-day P&L (profit + cost + expenses per day, fakes caught under the baseline), Day/Week switch, hover breakdown. Adapted: Eri data and labels, sharp corners, Eri colours, no bar on zero-fake days. Lives in `web/components/bencho/`. | used |

Checked and not used:
- World Map (Aceternity) and Dot Grid (React Bits): §7 needs Nigeria alone, not a crop of a world map, so the map is drawn in-house: a simplified border filled with a square dot grid (`web/components/canary.tsx`).
- Container Scroll Animation (Aceternity): would replace the hand-holding-phone hero. Ask Fuhad before swapping.
- Scanner (React Bits): a full-screen WebGL shader background, not a scan line across a card. §4 keeps its CSS scan line.
- Glass Surface (React Bits) on the site: 38 KB with a WebGL renderer, too heavy for a still phone mock-up. The hero phone's tab bar (a still of the app's liquid-glass slider) uses the site's CSS `.glass` instead. The app keeps its Flutter port.
- Toast stack (Bencho, MIT, free): toast text is hard-coded and it fans out on hover; doesn't fit the single alert in §3.
- Rolling counter (Bencho, MIT, free): a +/- number input, not a display. Count Up's roll mode covers §3.

Not opened yet: BoardUI, HorizonX (paid), ObsidianUI and transitions.dev. Every section is already covered above, so only open them if a shortlisted piece fails on Day 5–6.

## App (Flutter) ports, 27 Nov 2026

React Bits components are React; the app is Flutter, so each one was **ported** (the source read as text, its recipe rebuilt with Flutter widgets), restyled to `docs/DESIGN.md` tokens (Round 3 radius scale, verdict colours, Lexend/Inter), and given Eri's motion rules (strong ease-out, transform/opacity only, reduced motion respected).

**Licence:** React Bits is **MIT + Commons Clause** © David Haz (github.com/DavidHDev/react-bits). Using and adapting the components inside an app is allowed; selling the components themselves (for example as a component library) is not. Each ported file carries this credit in its header.

| Component | Source | Flutter file | Used in | What changed |
|---|---|---|---|---|
| Glass Surface | reactbits.dev/components/glass-surface | `lib/theme/glass.dart` (`GlassSurface`) | Bottom nav bar and its thumb | Kept its CSS recipe: blur 12, saturate 1.4, brightness 1.04, light tint, inset highlight/shade, soft outer shadows. Its SVG displacement map (R/G/B offsets 0/10/20) has no Flutter backdrop equivalent, so a faint blue/red rim stands in for the dispersion. |
| (built on Glass Surface) | — | `lib/theme/glass.dart` (`LiquidGlassNav`) | Tab bar (Today / Products / Orders) | Eri's own liquid-glass slider: the glass thumb follows the finger 1:1, rubber-bands past the ends, and springs (stiffness 520, damping 40, interruptible) to the velocity-projected nearest tab. Selection haptic on landing; tap to jump; reduced motion jumps. Replaces the Round 4 dark pill bar. Tested in `test/nav_test.dart`. |
| Magic Bento | reactbits.dev/components/magic-bento | `lib/theme/bento.dart` | Today summary (money in, sales, profit, net, spent); Books summary | Kept the unequal tile grid, the spotlight that follows the pointer across the whole grid, and the border glow within 75% of the spotlight radius. Dropped particles, tilt, magnetism and click ripples. Replaces the Round 4 gradient hero card. |
| Counter | reactbits.dev/components/counter | `lib/theme/bits.dart` (`RollingMoney`) | Money-in tile on Today | Digit columns roll on change, one screen-reader label, scales down for big amounts. |
| Spotlight Card | reactbits.dev/components/spotlight-card | `lib/theme/bits.dart` (`Spotlight`) | Claim and Needs-you cards, product cards | A glow under the finger while pressing, instead of on mouse hover. |
| Animated List | reactbits.dev/components/animated-list | `lib/theme/bits.dart` (`RevealScope`/`RevealItem`) | Products, Orders, quick actions | Scale 0.94→1 + fade, 40 ms stagger, once per app session; no keyboard selection or scroll gradients. |
| Stepper | reactbits.dev/components/stepper | `lib/theme/bits.dart` (`EriStepper`) | First-run onboarding | Numbered dots, connector fills by scaleX, direction-aware slide, height eases. |

**Removed as generic "AI" patterns:** the blue-to-violet stock gradient on the Today hero (now one solid Eri-blue bento tile), and the ⚠ emoji on the Canary pill. Chat sample text in the debug feed keeps its emoji because it imitates a real message.

## App micro-interactions, 30 Nov 2026 (React Bits "micro" + Apple fluid-interface rules)

Source category: https://reactbits.dev/c/micro (34 components; the 5 below map onto real Eri moments). Recipes rebuilt in Flutter in `app/lib/theme/micro.dart`, tuned with `.claude/skills/apple-design` (springs by damping ratio + response, momentum projection, rubber-banding, 1:1 tracking from finger-down, causal haptics) and Emil Kowalski's skills (`emil-design-eng`, `gestures`: toast enters/leaves the same way, swipe to dismiss, no animation on high-frequency actions). Licence: MIT + Commons Clause © David Haz.

| Component | React Bits slug | Where in Eri | What we kept / changed |
|---|---|---|---|
| Rubber Segment | micro/rubber-segment | Books: Today / This week | Spring thumb (damping 1, response 0.3) stretches with speed and squashes as it lands; drag 1:1 with rubber-banding past the ends; a flick is projected (Apple's 0.998 decay) and lands with a little bounce (damping 0.8); selection haptic on change. |
| Squish Switch | micro/squish-switch | Settings: bank apps, Canary | Thumb widens on pointer-down, follows a drag, stretches with speed; flick projection decides on/off; light haptic on the flip. Row tap still toggles (big target). |
| Swipe Toast + Fuse Button | micro/swipe-toast, micro/fuse-button | "Logged … Undo" after every Needs-you choice; Canary confirmation | Rises from the bottom above the glass tab bar; swipe down (the way it came) to dismiss; a 3px fuse burns for the 5 s Undo window and pauses while a finger is on it; Undo has a medium haptic. Replaces Material SnackBars. |
| Status Mark | micro/status-mark | Receipt check | One glyph from "checking" (spinning arc) to the verdict: the arc closes into a ring and draws ✓ (landed) / ✕ (not received, edited) / • (can't read). Light haptic on ✓, heavy on ✕. Replaces the spinner + icon. |

Not used (no Eri moment for them, or they'd add motion to something done dozens of times a day): Shredder, Paper Crumple, Tear Ticket, Prompt Bar, Voice Pill, Comet Dial, Peek Rating, Pulse Heart, Scrub Field (product steppers stay still, per the animate skill), Swipe Row (Needs-you actions stay as buttons: one tap is faster than a swipe and easier to discover).

Reduced motion (Android "Remove animations"): no stretch, bounce or slide; values jump and fade. Tests: `app/test/micro_test.dart`.
