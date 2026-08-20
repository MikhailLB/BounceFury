/// External URLs surfaced to the user from the app UI.
library;

const String homePageUrl = 'https://bouncefury.com';
const String privacyPolicyPageUrl = 'https://bouncefury.com/privacy-policy.html';
const String supportPageUrl = 'https://bouncefury.com/support.html';

const String scoreboardUrl = 'https://api.bouncefury.com/v2/scoreboard';
const String seasonsUrl = 'https://api.bouncefury.com/v2/seasons';
const String challengesUrl = 'https://api.bouncefury.com/v2/challenges';
const String rosterUrl = 'https://api.bouncefury.com/v2/roster';

String buildScoreboardUrl(String window) => '$scoreboardUrl?window=$window';

String buildSeasonsUrl(String tier) => '$seasonsUrl/$tier';
