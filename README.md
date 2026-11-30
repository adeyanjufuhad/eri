# Eri

**Proof, not screenshots.**

Eri reads the bank alerts on an online vendor's Android phone (only from the bank apps the vendor picks), logs every real sale automatically with what the buyer wrote on the transfer, keeps stock and daily / weekly / monthly profit up to date, and checks "I've paid" screenshots against the money that really landed, before goods leave the shop.

*Ẹ̀rí* is Yoruba for proof, evidence, witness.

## Who it's for

Instagram, WhatsApp and TikTok vendors in Nigeria who ship goods after a customer sends a payment screenshot, and who lose track of sales, stock and profit across several bank apps.

## Status

Mavuly Hackathon 2026 entry. Built from 23 November 2026; submissions close 11:59 PM on 6 December 2026 (extended).
Planning docs are in [`/docs`](docs); day-by-day notes in [`docs/PROGRESS.md`](docs/PROGRESS.md).

- [7-day plan](docs/PLAN.md)
- [Data model](docs/DATA_MODEL.md)
- [Design system & landing page storyboard](docs/DESIGN.md)

## Privacy

Eri reads notifications only from the bank apps the vendor ticks: never chat apps, never SMS. Raw notification text never leaves the phone. Eri syncs only parsed fields (amount, time, counterparty, match), plus a hash for deduplication.

## Credits

Design/animation skills in `.claude/skills` by [Emil Kowalski](https://github.com/emilkowalski/skills) (MIT).
