/** Official TV activation catalog for Roku Ready. URLs were checked against each service's help pages. */

export const APPS = [
  {
    id: "disneyplus",
    name: "Disney+",
    short: "D+",
    color: "#113ccf",
    url: "https://www.disneyplus.com/begin",
    hint: "TV shows an 8-digit code. Enter it on the Disney+ Begin page.",
    domains: ["disneyplus.com"],
  },
  {
    id: "netflix",
    name: "Netflix",
    short: "N",
    color: "#e50914",
    url: "https://www.netflix.com/tv2",
    hint: "TV shows a code or QR. Confirm the matching code at netflix.com/tv2.",
    domains: ["netflix.com"],
  },
  {
    id: "max",
    name: "Max",
    short: "M",
    color: "#002be7",
    url: "https://www.max.com/signin",
    hint: "TV shows a 6-character code. Enter it after opening Max sign-in.",
    domains: ["max.com", "hbomax.com"],
  },
  {
    id: "hulu",
    name: "Hulu",
    short: "H",
    color: "#1ce783",
    url: "https://www.hulu.com/activate",
    hint: "Choose Activate on a computer, then enter the TV code.",
    domains: ["hulu.com"],
  },
  {
    id: "prime",
    name: "Prime Video",
    short: "PV",
    color: "#00a8e1",
    url: "https://www.amazon.com/mytv",
    hint: "TV shows a 5–6 character code. Register the device on Amazon.",
    domains: ["amazon.com", "primevideo.com"],
  },
  {
    id: "appletv",
    name: "Apple TV+",
    short: "TV",
    color: "#111111",
    url: "https://activate.apple.com/",
    hint: "Choose Sign In On Mobile Device, then enter the Apple code.",
    domains: ["apple.com"],
  },
  {
    id: "peacock",
    name: "Peacock",
    short: "P",
    color: "#000000",
    url: "https://www.peacocktv.com/tv",
    hint: "TV shows a code. Sign in and enter it on the Peacock activate page.",
    domains: ["peacocktv.com"],
  },
  {
    id: "paramount",
    name: "Paramount+",
    short: "P+",
    color: "#0064ff",
    url: "https://www.paramountplus.com/roku",
    hint: "Roku shows a Paramount+ code. Enter it on the Roku activation page.",
    domains: ["paramountplus.com"],
  },
  {
    id: "youtube",
    name: "YouTube",
    short: "YT",
    color: "#ff0000",
    url: "https://www.youtube.com/activate",
    hint: "TV shows a Google code. Enter it to connect YouTube.",
    domains: ["youtube.com", "google.com"],
  },
  {
    id: "espn",
    name: "ESPN+",
    short: "E+",
    color: "#d00",
    url: "https://www.espn.com/activate",
    hint: "TV shows an ESPN code. Enter it, then sign in.",
    domains: ["espn.com"],
  },
  {
    id: "spotify",
    name: "Spotify",
    short: "S",
    color: "#1db954",
    url: "https://www.spotify.com/pair",
    hint: "Choose Log in with PIN, then enter the 6-digit TV code.",
    domains: ["spotify.com"],
  },
  {
    id: "pbskids",
    name: "PBS KIDS",
    short: "PBS",
    color: "#2638c4",
    url: "https://www.pbs.org/tv/",
    hint: "Open PBS KIDS Video, then enter the TV code on PBS.org/tv.",
    domains: ["pbs.org"],
  },
  {
    id: "youtubekids",
    name: "YouTube Kids",
    short: "YK",
    color: "#ff0000",
    url: "https://www.youtube.com/activate",
    hint: "Sign in to YouTube, then pick the Kids profile on Who's watching?",
    domains: ["youtube.com", "google.com"],
  },
  {
    id: "tubi",
    name: "Tubi",
    short: "T",
    color: "#f96806",
    url: "https://tubitv.com/activate",
    hint: "TV shows a Tubi code. Enter it on the Tubi activate page.",
    domains: ["tubitv.com"],
  },
  {
    id: "pluto",
    name: "Pluto TV",
    short: "PL",
    color: "#000000",
    url: "https://pluto.tv/activate",
    hint: "TV shows a Pluto TV code. Enter it on the Pluto activate page.",
    domains: ["pluto.tv"],
  },
];

export const PRESETS = [
  {
    id: "main",
    name: "Main TV",
    blurb: "The full household lineup for the living-room Roku.",
    appIds: [
      "disneyplus",
      "netflix",
      "max",
      "hulu",
      "prime",
      "appletv",
      "peacock",
      "paramount",
      "youtube",
      "espn",
      "spotify",
    ],
  },
  {
    id: "kids",
    name: "Kids' Room",
    blurb: "A shorter list for a child's TV, with PBS KIDS and YouTube Kids.",
    appIds: ["disneyplus", "pbskids", "youtubekids", "netflix", "appletv"],
  },
  {
    id: "guest",
    name: "Guest / Airbnb",
    blurb: "Guest Mode walkthrough plus quick activation links for visitors.",
    appIds: ["netflix", "disneyplus", "hulu", "prime", "max", "youtube", "appletv"],
    guestMode: true,
  },
];

export const APP_BY_ID = Object.fromEntries(APPS.map((app) => [app.id, app]));
export const PRESET_BY_ID = Object.fromEntries(PRESETS.map((preset) => [preset.id, preset]));

export function isHttpsUrl(value) {
  try {
    const url = new URL(value);
    return url.protocol === "https:";
  } catch {
    return false;
  }
}

export function catalogPayload() {
  return {
    apps: APPS.map(({ domains, ...app }) => app),
    presets: PRESETS,
  };
}
