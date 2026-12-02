# Eri: demo video script (about 4 minutes)

Mavuly asks for a 3–5 minute video, and judges must understand Eri **within 30 seconds**. So the first 30 seconds are the problem and the promise; everything after is proof that it works, on a real phone, with real money.

**One sentence to remember:** *Customers send fake "I've paid" screenshots; Eri reads the real bank alerts on your phone, logs every sale on its own, and tells you when the money never came.*

---

## Before you record (30 minutes of prep saves an hour of retakes)

- [ ] **Phone:** Eri installed and signed in, OPay + Moniepoint ticked, "Keep Eri running" on. Do Not Disturb **off** (alerts must show), but clear old notifications.
- [ ] **Products** (Products tab): *Ankara Gown* ₦25,000, cost ₦17,500, 4 in stock; *Adire Two-piece* ₦18,000, cost ₦12,000, 6 in stock.
- [ ] **A friend ready to send money** to your OPay or Moniepoint (two transfers, see scenes 4 and 5): ₦25,000 with the note **"ankara gown"** (they can reverse it after, or use a smaller real product price), and a second amount that doesn't match any product.
- [ ] **A fake receipt:** a screenshot of a "Transfer successful" receipt with the amount edited (₦4,500 → ₦45,000). Or use **Check receipt → Sample: edited** (debug build only).
- [ ] **A real chat** (WhatsApp) where "the customer" writes *"I don pay, check am 🙏"* and sends the fake screenshot. Use a second phone or a friend.
- [ ] **Screen recorder:** Android's built-in one (pull down Quick Settings → Screen record, with audio off). Record each scene separately; you'll join them.
- [ ] **Voice-over:** record separately in a quiet room (phone voice memo is fine), then lay it over the clips (CapCut is free). Add captions: many judges watch muted.
- [ ] Battery above 50%, brightness up, portrait, 1080p.

---

## The script

| # | Time | On screen | Voice-over (say it like you'd tell a friend) |
|---|---|---|---|
| 1 | 0:00–0:20 | WhatsApp: customer writes *"I don pay, check am 🙏"* + the edited screenshot. Zoom on **₦45,000 · Transfer successful**. | "Every day, Nigerian vendors on Instagram and WhatsApp get this message. A screenshot that says they've been paid. Sometimes it's real. Often, it's edited. And by the time you find out, the goods are gone." |
| 2 | 0:20–0:35 | Website hero: **Proof, not screenshots.** → tap **Download for Android**. | "This is Eri. It reads the real bank alerts on your phone, logs every sale on its own, and tells you when the money never came. Proof, not screenshots." |
| 3 | 0:35–1:00 | Sign-up → **Which bank apps do you use?** (tick OPay, Moniepoint) → **Keep Eri running** → Allow notification access. Keep it fast. | "Setup takes a minute. Create your account, so your books are backed up. Tick the bank apps you get paid into. Eri reads only those: never your SMS, never your chats. And it never asks for your bank login." |
| 4 | 1:00–1:45 | Friend sends ₦25,000 with note "ankara gown". Show the **OPay alert** dropping in, then open Eri → **Today**: the money tile rolls up, the row shows the buyer's description, **Sold: Ankara Gown · +₦7,500 profit · 3 left**. | "Watch. A customer pays twenty-five thousand naira and writes 'ankara gown'. The bank alert lands… and Eri has already logged the sale. It read the note, matched the product, took one gown out of stock and worked out my profit. I didn't touch anything." |
| 5 | 1:45–2:15 | Second transfer with no product match → it appears in **Needs you** with one-tap suggestions → tap one → the **Undo toast** with its fuse → (optional) tap Undo. | "When Eri isn't sure, it doesn't guess with my money. It asks, with one-tap suggestions. And every choice can be undone." |
| 6 | 2:15–2:55 | **Check receipt** → share the fake screenshot → the mark spins, then draws **✕ Looks edited** (₦4,500 → ₦45,000), phone buzzes. Then the real receipt → **✓ Landed**. Show **Warn other vendors**. | "Now the fake screenshot from the start. I share it to Eri. It reads it right here on the phone and compares it with the money that actually came… Looks edited. Forty-five thousand on the screenshot, four thousand five hundred in my bank. A real receipt? Landed. And with one tap, I can warn other Eri vendors, sharing only a fingerprint, never names or pictures." |
| 7 | 2:55–3:25 | **Books**: Today → drag to **This week** → **This month**. Show expenses (dispatch, ads) from debit alerts and **Net**. | "And the books keep themselves. Today, this week, this month: sales, cost, delivery, expenses from my debit alerts, and my real profit, from money that actually reached my bank." |
| 8 | 3:25–3:45 | **Settings**: account card, **Backed up today**. (Optional: sign in on a second phone, books come back.) | "Everything's backed up to my account. If I lose this phone, I sign in on a new one and my products, sales and books come back." |
| 9 | 3:45–4:10 | Back to the website / README architecture diagram, then the logo and **Proof, not screenshots.** with the download link and GitHub URL. | "Eri is built for every Nigerian vendor who sells in the DMs and gets paid by transfer. It's free to download today, the code is open on GitHub, and it's been tested with real transfers on a real phone. Stop shipping to screenshots. Eri. Proof, not screenshots." |

---

## If something goes wrong while recording

- **The alert takes a while:** keep recording; cut the wait in editing. Don't fake it: real alerts are the point.
- **No second transfer handy:** scene 5 can use **Alert log → Simulate alert** (debug build), but say "a test payment" in the voice-over.
- **The receipt can't be read:** use **Check receipt → Sample: edited** and **Sample: real**.
- **Too long?** Trim scene 8 first, then scene 5. Never cut scenes 1, 4 or 6: they are the story.

## On-screen captions (for muted viewing)

1. "Customers send 'I've paid' screenshots. Many are fake."
2. "Eri reads your real bank alerts."
3. "Only the bank apps you pick. No SMS. No chats. No bank login."
4. "Payment lands → sale logged, stock updated, profit worked out. Zero taps."
5. "Not sure? One tap. Always undoable."
6. "Fake receipt? Caught."
7. "Books for today, this week, this month."
8. "Backed up to your account."
9. "Eri. Proof, not screenshots. Download free: eri-zeta.vercel.app"
