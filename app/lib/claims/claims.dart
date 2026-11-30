import 'package:eri/core/money.dart';
import 'package:eri/matching/text_match.dart';

// "I don pay, check am" (PLAN.md Day 3). Opt-in: Eri reads WhatsApp / Instagram notification PREVIEWS on the
// phone, keeps only the ones that claim a payment, and waits for the money. Pure Dart, no network.

/// Chat apps whose previews are read only when the vendor turns on chat checks. Keep in sync with
/// CHAT_APPS in android/.../EriNotificationListener.kt.
const chatApps = {
  'com.whatsapp': 'WhatsApp',
  'com.whatsapp.w4b': 'WhatsApp Business',
  'com.instagram.android': 'Instagram',
};

/// How long Eri waits for the money after "I've paid" (payment_claims.expires_at default).
const claimWindow = Duration(minutes: 10);

class DetectedClaim {
  const DetectedClaim({required this.sender, this.amountKobo});
  final String sender;
  final int? amountKobo;
}

// What counts as "I've paid". Tightened 30 Nov after a real phone showed false warnings from group chats, a
// caption ("So I just send that") and an all-caps WhatsApp broadcast.

// First person + a paying verb: "I've paid", "I don pay", "we have transferred", "I made the payment".
final _paid = RegExp(
  r"\b(?:i|we)(?:\s*['’]ve|\s+(?:have|has|just|don|do|done|already))*\s+(?:just\s+|already\s+)?"
  r"(?:paid|pay|transferred|transfer|made (?:the )?(?:payment|transfer))\b",
  caseSensitive: false,
);

// First person + "sent/send": only a claim when money is mentioned ("I don send the money", "I sent 25k");
// people send pictures and documents too.
final _sent = RegExp(
  r"\b(?:i|we)(?:\s*['’]ve|\s+(?:have|has|just|don|do|done|already))*\s+(?:just\s+|already\s+)?(?:sent|send)\b",
  caseSensitive: false,
);
final _moneyCue = RegExp(
  r"₦|\bngn\b|\bn\s?\d|\b\d{1,4}\s?k\b|\b(?:money|cash|payment|transfer|alert|account|acct|bank|naira)\b"
  r"|\b(?:sent|send) am\b", // pidgin "I don send am"; a bare "am" also matches "Na'am"
  caseSensitive: false,
);

// Unmistakable on their own: "check your account", "alert don enter", "transfer don land".
final _strong = RegExp(
  r"check (?:your|ur|ya) (?:account|acct|acc|alert|bank)"
  r"|alert (?:don|has) (?:come|enter|land)"
  r"|(?:transfer|payment) don (?:go|enter|land)",
  caseSensitive: false,
);

// Loose phrases ("payment made", "sent it", "done the transfer"): claims only in a short message, so an
// advert's "payment made easy" or a long broadcast doesn't count.
final _loose = RegExp(
  r"(?:payment|transfer|money) (?:has been |don |is )?(?:made|sent|done|successful|gone)"
  r"|sent (?:it|am|the money)\b"
  r"|done (?:the )?(?:transfer|payment)",
  caseSensitive: false,
);
const _shortMessage = 80;

// Someone telling you they paid writes a line or two, not a newsletter.
const _maxLength = 280;

// promises and questions are not claims: "I will pay", "I go send am", "have you received?", "I haven't paid"
final _notYet = RegExp(
  r"\b(will|would|i go (?:pay|send|transfer)|gonna|going to|about to|wan|want to|plan to|before i|when i|once i|after i|haven'?t|have not|didn'?t|not yet|yet to|can'?t|cannot|abeg wait|tomorrow|tmrw|later|soon|tonight|next week|by evening)\b"
  r"|\?\s*$",
  caseSensitive: false,
);

final _amount = RegExp(
  r'(?:₦|ngn|\bn)\s?(\d{1,3}(?:,\d{3})+|\d+)(?:\.\d{1,2})?|\b(\d{1,4})\s?k\b',
  caseSensitive: false,
);

/// Mostly capital letters: a broadcast or an advert, not a customer.
bool _shouting(String text) {
  final letters = text.replaceAll(RegExp(r'[^A-Za-z]'), '');
  if (letters.length < 20) return false;
  final upper = letters.replaceAll(RegExp(r'[^A-Z]'), '').length;
  return upper / letters.length > 0.7;
}

bool _saysPaid(String text) {
  if (_strong.hasMatch(text) || _paid.hasMatch(text)) return true;
  if (_sent.hasMatch(text) && _moneyCue.hasMatch(text)) return true;
  return text.length <= _shortMessage && _loose.hasMatch(text);
}

/// Reads one chat preview. Returns the claim, or null when the message isn't someone saying they paid.
/// [title] is the notification title: the sender ("Chioma Okafor"). Group chats are skipped: the listener drops
/// them on Android, and here a "Group: Sender" / "Sender @ Group" title or a "~ Name" sender (WhatsApp's mark
/// for a group member who isn't in your contacts) is skipped too.
DetectedClaim? detectClaim({required String title, required String text}) {
  final t = text.trim();
  if (t.length > _maxLength || _shouting(t)) return null;
  if (!_saysPaid(t) || _notYet.hasMatch(t)) return null;

  final sender = title.trim().replaceAll(RegExp(r'\s*\(\d+ messages?\)$'), '').trim();
  if (sender.isEmpty || sender.contains(': ') || sender.contains(' @ ') || sender.startsWith('~')) return null;

  int? kobo;
  final m = _amount.firstMatch(t);
  if (m != null) {
    kobo = m.group(1) != null ? parseKobo(m.group(1)!) : int.parse(m.group(2)!) * 100000; // 45k = ₦45,000
  }
  return DetectedClaim(sender: sender, amountKobo: kobo);
}

// ── resolving a claim against the money that actually landed ───────────────

class ClaimCredit {
  const ClaimCredit({required this.id, required this.amountKobo, required this.occurredAt, this.counterparty});
  final int id;
  final int amountKobo;
  final DateTime occurredAt;
  final String? counterparty;
}

enum ClaimStatus { pending, verified, mismatch, notReceived }

class ClaimResolution {
  const ClaimResolution(this.status, {this.bankEventId});
  final ClaimStatus status;
  final int? bankEventId;
}

/// Did the money from this claim arrive? Looks at credits from 30 minutes before the claim (people often
/// pay, then message) up to the end of the wait. [taken]: credits already used to prove another claim.
///  - from the same name and the amount fits (or no amount was said) → verified
///  - the exact amount, from an account with no name on the alert → verified
///  - from the same name but a different amount → mismatch ("said ₦45,000, ₦4,500 landed")
///  - nothing by the end of the wait → not received
ClaimResolution resolveClaim({
  required String sender,
  int? amountKobo,
  required DateTime claimedAt,
  required List<ClaimCredit> credits,
  required DateTime now,
  Set<int> taken = const {},
  Duration window = claimWindow,
}) {
  final from = claimedAt.subtract(const Duration(minutes: 30));
  final until = claimedAt.add(window);
  final near = credits.where(
    (c) => !taken.contains(c.id) && !c.occurredAt.isBefore(from) && !c.occurredAt.isAfter(until),
  );

  int? mismatchId;
  for (final c in near) {
    final named = c.counterparty != null && nameSimilarity(sender, c.counterparty!) >= 0.6;
    final amountOk = amountKobo == null || c.amountKobo == amountKobo;
    if (named && amountOk) return ClaimResolution(ClaimStatus.verified, bankEventId: c.id);
    if (c.counterparty == null && amountKobo != null && c.amountKobo == amountKobo) {
      return ClaimResolution(ClaimStatus.verified, bankEventId: c.id);
    }
    if (named && !amountOk) mismatchId ??= c.id;
  }
  if (now.isBefore(until)) return const ClaimResolution(ClaimStatus.pending);
  if (mismatchId != null) return ClaimResolution(ClaimStatus.mismatch, bankEventId: mismatchId);
  return const ClaimResolution(ClaimStatus.notReceived);
}
