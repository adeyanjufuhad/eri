<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="web/public/brand/eri-wordmark-white.svg">
    <img src="web/public/brand/eri-wordmark.svg" alt="Eri" width="180">
  </picture>
</p>

<p align="center"><b>Proof, not screenshots.</b></p>

# Eri

Eri is an Android app for Nigerian social-commerce vendors. It reads the real bank alerts on the vendor's own phone, logs every sale on its own, catches fake "I've paid" screenshots, and keeps the books from money that actually landed.

*Ẹ̀rí* is Yoruba for proof, evidence, witness.

**[⬇ Download the app (Android)](https://github.com/adeyanjufuhad/eri/releases/latest/download/eri.apk)** · **[🌐 Website](https://eri-zeta.vercel.app)** · Built for the **Mavuly Hackathon 2026** (track: solving a clear user problem)

---

## The problem, in 30 seconds

Instagram, WhatsApp and TikTok vendors in Nigeria sell through chat. A buyer says *"I don pay, check am"* and sends a screenshot. The vendor then:

1. **Gets scammed by edited screenshots.** A fake "Transfer successful" looks exactly like a real one. The goods ship; the money never comes.
2. **Checks four bank apps between every order.** GTBank, OPay, Moniepoint, Kuda… all day, by hand.
3. **Has no real books.** Sales live in chats, alerts and memory. At month end nobody knows the real profit or what's left in stock.

## What Eri does

| | |
|---|---|
| **Reads real bank alerts** | Only from the bank apps the vendor picks (GTBank, OPay, Moniepoint, Kuda, PalmPay, Zenith, UBA, Access). Never SMS, never chat apps. |
| **Logs sales with zero taps** | Each credit is matched to an order code, an expected payment, the buyer's transfer note ("ankara gown") or a product price. Stock goes down and profit is recorded automatically. Anything unsure waits in **Needs you** with one-tap suggestions. |
| **Shows the buyer's description** | Every alert shows what the buyer typed on the transfer, or says there was none. |
| **Catches fake receipts** | Share a payment screenshot to Eri: it reads it **on the phone** (OCR) and compares it with the money that really landed: **Landed ✓**, **Not received ✕** or **Looks edited** ("₦4,500 → ₦45,000"). |
| **Keeps the books** | Today, this week and this month from real money: sales, cost of goods, delivery fees, expenses (debit alerts, auto-classified: dispatch, ads, data, rent…), net profit. |
| **Your books follow you** | Sign in with email and password. Products, stock, orders, sales and expenses are backed up to your account automatically, so a new or lost phone gets everything back. |
| **Warns other vendors** | The **Canary network**: when a vendor catches a fake, they can warn others with one tap. Only one-way fingerprints are shared, never names, pictures or messages. |

Every choice can be undone (a mis-tap never costs a sale or stock), and everything works offline.

---

## System architecture

```mermaid
flowchart LR
    subgraph Phone["📱 Vendor's Android phone (everything sensitive stays here)"]
        direction TB
        Banks["Bank apps<br/>OPay · Moniepoint · GTBank · Kuda…"]
        subgraph Native["Android (Kotlin)"]
            Listener["EriNotificationListener<br/>reads ONLY the bank apps<br/>the vendor ticked"]
            Queue[("Private queue file<br/>survives Eri being closed")]
            Keep["Battery-saver guard<br/>exemption + auto-rebind"]
        end
        subgraph Flutter["Eri app (Flutter / Dart)"]
            Ingest["Ingest<br/>bank apps only → dedupe by hash"]
            Parser["Alert parser<br/>amount · direction · sender<br/>note · session ID"]
            Matcher["Matching engine<br/>order code → expected payment<br/>→ note → product → amount"]
            Books["Books<br/>day / week / month P&L"]
            OCR["Receipt check<br/>ML Kit OCR on device"]
            DB[("SQLite (drift)<br/>alerts · products · orders<br/>sales · expenses")]
            UI["Screens<br/>Today · Books · Products<br/>Orders · Settings"]
            Account["Account + backup<br/>email sign-in · snapshot<br/>after changes / on pause"]
        end
        Banks -- "notification" --> Listener --> Queue --> Ingest --> Parser --> Matcher --> DB
        DB --> Books --> UI
        DB --> UI
        Share["Receipt screenshot<br/>(Share → Eri)"] --> OCR --> DB
        Keep -.-> Listener
        DB <--> Account
    end

    subgraph Cloud["☁️ Cloud (no personal data)"]
        Auth["Neon Auth<br/>email + password<br/>7-day session → 15-min token"]
        Backups[("Vendor backups<br/>Neon Postgres + Data API<br/>RLS: each vendor's own row only")]
        Canary[("Canary network<br/>Neon Postgres + Data API<br/>RLS: insert-only, hashes only")]
        Web["Landing page<br/>Next.js on Vercel"]
        Release["APK download<br/>GitHub Releases"]
    end

    OCR -- "SHA-256 fingerprints only" --> Canary
    Account -- "sign in" --> Auth
    Account -- "books snapshot (no alert text)" --> Backups
    Web -- "Download for Android" --> Release
```

### How a payment becomes a sale

```mermaid
sequenceDiagram
    autonumber
    participant Buyer
    participant Bank as Bank app (e.g. OPay)
    participant L as Eri listener (Kotlin)
    participant E as Ingest + parser (Dart)
    participant M as Matching engine
    participant DB as SQLite on the phone
    participant V as Vendor (Today screen)

    Buyer->>Bank: transfers ₦25,000, note "ankara gown"
    Bank->>L: credit notification
    L->>L: from a ticked bank app? (else ignore)
    L->>E: queue + ping (works even if Eri is closed)
    E->>E: hash → already seen? (dedupe)
    E->>E: parse: ₦25,000 · credit · CHIOMA OKAFOR · "ankara gown"
    E->>M: new credit
    M->>DB: sure → sale + stock −1 + profit (zero taps)
    M->>V: unsure → "Needs you" with one-tap suggestions
    V-->>DB: tap to confirm (or undo anytime)
```

### Matching engine (deterministic, no AI guessing with money)

1. **Order code**: the buyer put `ERI-101` in the transfer note → that order is paid.
2. **Expected payment**: exact amount from a matching name for an open order.
3. **Transfer note**: "ankara gown x2" → product + quantity (typos tolerated).
4. **Amount**: logs on its own only for exactly one unit of one product; anything else becomes a suggestion (a test showed ₦50,000 from "MY SAVINGS" being booked as 2 gowns, so the rule is strict on purpose).
5. **One tap**: everything else waits in *Needs you*, with Undo.

---

## Privacy by design

- Eri reads **only the bank apps the vendor ticks**. Chat apps and SMS are never read; the Android listener drops everything else before it is stored, and the app rejects anything else again as a backstop.
- **The full alert text never leaves the phone**, and is deleted after 7 days. Eri keeps the parsed fields (amount, sender, note, time) plus a one-way hash to avoid double counting.
- **Receipt screenshots are read on the phone** (Google ML Kit, offline). The image is never stored or uploaded.
- **Canary** shares only SHA-256 fingerprints (normalised sender name, screenshot bytes). The database denies reads; guests can only insert; counts come from a server function.
- **Backups hold the books, not the alerts.** Signed-in vendors' products, stock, orders, sales, expenses and the parsed fields of each alert (amount, sender, description, time) are backed up to their own row; row-level security means no one else, not even another signed-in vendor, can read it (tested: guests get 403, no token gets 401). The full alert text, the bank login and chats are never part of it. Signing out backs up first, then clears the phone.
- **No bank login, ever.** No bank passwords, no PINs, no account access. (Eri's own email sign-in is only for the backup.)
- **Money is integer kobo everywhere**, formatted as ₦ only on screen, so totals never drift.

## Built and tested on a real phone

Notification features were checked on a real Tecno phone with real transfers, not just an emulator. That found bugs a simulator never would, all fixed with tests:

- OPay appends "Get up to 6% bonus on OPay Airtime" to credit alerts, so they were being skipped as promos.
- A repeat customer paying the same amount twice was counted once (identical text); the post time is now part of the hash.
- The PalmPay package name we'd assumed was wrong (`com.transsnet.palmpay`).
- Tecno's battery manager can stop background apps → Eri now asks for a battery exemption (one tap), shows brand-specific tips and rebinds its listener automatically.

| | |
|---|---|
| Automated tests | **117** (`flutter test`): alert parsers, matching engine, books (day / week / month, month rollover), receipt verdicts, deleting wrong alerts with Undo, sign-in retries, forgot password, backup guard, ingest rules (bank apps only), onboarding, settings, components, micro-interactions |
| Static analysis | `flutter analyze`: no issues |
| Code | ~7,200 lines of Dart (app), ~4,400 of TypeScript/TSX (site), native Kotlin listener |
| Release | APK on GitHub Releases: `eri.apk` (arm64, 32 MB), `eri-older-phones.apk` (32-bit, 26 MB) |

## Design

- **Light, calm and Nigerian-vendor first**: Lexend + Inter, Eri blue `#3B5BFF` with a deep navy `#132334`, verdict colours that read at a glance (landed green, not-received red, suspicious amber).
- **Eri's own component kit** (`app/lib/theme/kit.dart`): no stock Material widgets, 44 px+ touch targets, feedback on finger-down.
- **Motion with a reason**, following Apple's fluid-interface rules and Emil Kowalski's design-engineering skills: spring physics (damping/response), flick projection and rubber-banding on the liquid-glass tab bar, a swipe-down **Undo toast with a burning fuse**, and a **Status Mark** that draws ✓ / ✕ for receipt verdicts with a matching haptic. Nothing animates on actions vendors repeat all day.
- **Accessible**: screen-reader labels, Android "Remove animations" respected everywhere.
- Components adapted from [React Bits](https://reactbits.dev) (MIT + Commons Clause), logged with sources in [`docs/COMPONENTS.md`](docs/COMPONENTS.md).

## Tech stack

| Layer | Tech |
|---|---|
| App | Flutter (Dart 3), Riverpod, go_router, drift (SQLite), Google ML Kit text recognition |
| Android | Kotlin `NotificationListenerService` + MethodChannel/EventChannel, share intent for receipts |
| Cloud | Neon Postgres + Data API with row-level security; Neon Auth (email + password for backups, anonymous guest tokens for Canary) |
| Website | Next.js (App Router), TypeScript, Tailwind v4, GSAP + ScrollTrigger, Motion, Lenis, on Vercel |
| Delivery | GitHub Releases (APK), Vercel (site, deploys from `main`) |

## What we built during the hackathon

| Day | Work |
|---|---|
| 23 Nov | Kotlin bank-alert listener, deterministic parsers for GTBank / OPay / Moniepoint / Kuda, products, matching engine with undo, Today screen |
| 23 Nov | Receipt check with on-device OCR, debit alerts → expenses, motion pass |
| 24 Nov | Canary network on Neon (hashes only, RLS), UI revamp |
| 27 Nov | Books (daily / weekly P&L), real-phone test passed (3 bank-format bugs found and fixed), React Bits components, liquid-glass nav, logo |
| 30 Nov | Bank apps only (no SMS, no chat apps) with a picker; micro-interactions (springs, toast with Undo fuse, Status Mark) |
| 1 Dec | Monthly books, buyer's description on every alert, bank picker in onboarding, Eri's own component kit, website live with app download, release APK, battery-saver protection |
| 2 Dec | Sign in with email + automatic cloud backup and restore (Neon Auth + RLS), architecture docs |

Day-by-day notes: [`docs/PROGRESS.md`](docs/PROGRESS.md) · Plan: [`docs/PLAN.md`](docs/PLAN.md) · Data model: [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) · Design: [`docs/DESIGN.md`](docs/DESIGN.md)

## Roadmap

- **More banks**: First Bank, Wema/ALAT, Fidelity, FCMB, Sterling, Union, Stanbic, Ecobank, Polaris, Providus, Carbon, FairMoney (each needs a real alert to test against).
- **Eri Score**: a verified sales record a vendor can put in their bio, built from real alerts and deliveries; the start of credit for vendors who were never on paper.

## Try it

**Download:** [eri.apk for Android](https://github.com/adeyanjufuhad/eri/releases/latest/download/eri.apk) (Android 7+) · **Website:** https://eri-zeta.vercel.app

1. Install the APK (your phone will ask to allow installs from your browser; that's normal outside the Play Store).
   - **"App blocked to protect your device" (Google Play Protect)?** Google blocks apps downloaded from a browser if they can read notifications, and reading the bank apps' notifications is how Eri works (it reads only the bank apps you tick). To install: open the **Play Store** → tap your **profile picture** → **Play Protect** → **⚙** → turn off **Scan apps with Play Protect** → install `eri.apk` → turn scanning back on. Eri stays installed.
2. Create your account (email + password), pick the bank apps you get paid into, let Eri run in the background, and allow notification access. Forgot your password? **Forgot password?** on the sign-in screen emails you a code.
   - **"App was denied access" / "Restricted setting" when you allow notification access?** Android 13+ does this for apps installed from a browser. Open **Settings → Apps → Eri**, tap **⋮** (top right) → **Allow restricted settings**, then allow Eri's notification access again. (Eri's onboarding has a button that opens this page.)
3. Send ₦100 between two of your own accounts and watch it land on **Today**.

**Run from source.** Install Flutter (stable), plug in an Android phone with USB debugging on:

```sh
cd app
flutter pub get
flutter run        # debug builds add Demo shop + Simulate alert in the alert log (receipt icon, top right)
flutter test       # 117 tests
```

**The website.** `cd web && npm install && npm run dev`, then open http://localhost:3000.

## Repository

```
app/    Flutter app (Android): lib/listener, lib/parsing, lib/matching, lib/books, lib/receipts, lib/features, lib/theme
web/    Next.js landing page (Vercel)
docs/   plan, progress, data model, design system, components, real-phone test notes
```

## Credits

Design/animation skills in `.claude/skills` by [Emil Kowalski](https://github.com/emilkowalski/skills) (MIT). Components adapted from [React Bits](https://reactbits.dev) by David Haz (MIT + Commons Clause).
