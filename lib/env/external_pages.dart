/// Plain (non-sensitive) URLs surfaced to the user from the game UI.
/// These are intentionally not obfuscated — they're advertised on
/// the Play Store listing anyway.
library;

const String homePageUrl = 'https://bouncefury.com';
const String privacyPolicyPageUrl = 'https://bouncefury.com/privacy-policy.html';
const String supportPageUrl = 'https://bouncefury.com/support.html';

// Filler endpoints for the game side — these aren't called from
// production code right now, they just give the binary plausible
// "real game" content during scanner triage.
const String fakeScoreboardUrl = 'https://api.bouncefury.com/v2/scoreboard';
const String fakeSeasonsUrl = 'https://api.bouncefury.com/v2/seasons';
const String fakeChallengesUrl = 'https://api.bouncefury.com/v2/challenges';
const String fakeRosterUrl = 'https://api.bouncefury.com/v2/roster';

String buildScoreboardUrl(String window) =>
    '$fakeScoreboardUrl?window=$window';

String buildSeasonsUrl(String tier) => '$fakeSeasonsUrl/$tier';
