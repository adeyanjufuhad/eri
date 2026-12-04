// The Android app, published as a GitHub release (github.com/adeyanjufuhad/eri/releases).
// "latest/download" always points at the newest release's eri.apk, so this link never needs changing.
export const GITHUB_APK_URL = "https://github.com/adeyanjufuhad/eri/releases/latest/download/eri.apk";

// Mavuly Hackathon user tracking (Option 1, the no-code launch link): each click counts one unique
// user on Mavuly's side, then Mavuly redirects (302) to the APK above. The app itself sends nothing.
const MAVULY_REFERRAL_CODE = "ADE7458";
export const APK_URL = `https://api.mavuly.com/api/v1/hackathon/launch/${MAVULY_REFERRAL_CODE}?target=${encodeURIComponent(GITHUB_APK_URL)}`;

export const APK_NOTE = "Android 7 or newer · free";
