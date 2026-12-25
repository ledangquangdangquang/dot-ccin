// Focus mode (Mod+f, modules/focus.nix): while $XDG_RUNTIME_DIR/focus-mode exists, tabs on entertainment pages go to focus.html.
// Entertainment = endless feeds, short clips, movies, games, comics. Things opened on purpose stay reachable:
// messages, study groups, a single Reddit/X/Voz thread from a search, YouTube search and non-entertainment videos.
{
  const HOME = "http://127.0.0.1:8918/"; // The Daily Tab; newtab-server.py redirects new ones, scan() moves the open ones
  const PAGE = HOME + "focus.html";
  const ALL = /^/;
  // host without www./m./web./old./new. -> blocked paths
  const SITES = {
    "youtube.com": /^\/($|shorts|gaming|feed\/(?!history|playlists|library|you))/,
    "facebook.com": /^\/(?!messages|groups\/(?!feed|discover)|login|dialog\/|v\d|checkpoint|two_step|share|permalink\.php|[^/]+\/posts\/)/,
    "instagram.com": /^\/(?!direct|accounts|oauth|p\/)/,
    "x.com": /^\/(?!messages|i\/(oauth|flow|chat)|[^/]+\/status\/)/,
    "twitter.com": /^\/(?!i\/oauth|[^/]+\/status\/)/,
    "reddit.com": /^\/(?!(r|user)\/[^/]+\/(comments|s)\/|login|api\/|message|chat)/,
    "voz.vn": /^\/(?!t\/)/,
  };
  for (const host of `
    tiktok.com threads.net threads.com pinterest.com 9gag.com tumblr.com kenh14.vn
    netflix.com primevideo.com disneyplus.com max.com hbomax.com crunchyroll.com viki.com iq.com wetv.vip
    bilibili.com bilibili.tv twitch.tv kick.com nimo.tv dailymotion.com
    vieon.vn fptplay.vn galaxyplay.vn tv360.vn
    store.steampowered.com steamcommunity.com store.epicgames.com roblox.com poki.com crazygames.com y8.com
    itch.io chess.com lichess.org webtoons.com wattpad.com
  `.trim().split(/\s+/)) SITES[host] = ALL;
  // pirate movie/comic/football sites change domain all the time: match the name ("truyenthong" = media, not comics)
  const NAMES = /phim|truyen(?!thong)|manga|anime|hoathinh|gamevui|xoilac/;
  const SCHOOL = /\.(edu|gov)(\.vn)?$/;
  const FUN = ["Entertainment", "Music", "Gaming", "Comedy", "Film & Animation", "Sports", "Shows", "Movies", "Trailers"];

  const isBlocked = (host, path) => {
    host = host.replace(/^(www|m|web|old|new)\./, "");
    return SITES[host]?.test(path) || (NAMES.test(host) && !SCHOOL.test(host));
  };
  // shortcut: reads the category out of the watch page, videos pass if YouTube changes its markup
  const isFunVideo = (html) => FUN.includes(JSON.parse(html.match(/"category":("[^"]*")/)?.[1] ?? "null"));

  const videos = new Map(); // YouTube URL -> blocked; passes until its category is known
  const checkVideo = (win, url) => {
    if (!videos.has(url)) {
      videos.set(url, false);
      win.fetch(url, { credentials: "omit" })
        .then((res) => res.text())
        .then((html) => videos.set(url, isFunVideo(html)))
        .catch(() => videos.delete(url)); // offline: ask again
    }
    return videos.get(url);
  };

  const load = (browser, url) => browser.fixupAndLoadURIString(url, {
    triggeringPrincipal: Services.scriptSecurityManager.createNullPrincipal({}),
  });

  const scan = (win, flag) => {
    const on = flag.exists();
    for (const tab of win.gBrowser.tabs) {
      if (!tab.linkedPanel) continue; // not loaded yet
      const browser = tab.linkedBrowser;
      const uri = browser.currentURI;
      if (!on) {
        // false: also go back to pages never clicked on
        if (uri.spec !== PAGE) continue;
        if (browser.canGoBackIgnoringUserInteraction) browser.goBack(false);
        else load(browser, HOME);
      } else if (uri.schemeIs("http") || uri.schemeIs("https")) {
        const isVideo = /(^|\.)youtube\.com$/.test(uri.host) && /^\/(watch|live\/)/.test(uri.filePath);
        const isHome = [HOME, HOME + "index.html"].includes(uri.specIgnoringRef);
        if (isHome || isBlocked(uri.host, uri.filePath) || (isVideo && checkVideo(win, uri.specIgnoringRef))) load(browser, PAGE);
      }
    }
  };

  try {
    const flag = Components.classes["@mozilla.org/file/local;1"].createInstance(Components.interfaces.nsIFile);
    flag.initWithPath(Services.env.get("XDG_RUNTIME_DIR") + "/focus-mode");
    // Polling also catches in-page navigation (YouTube home -> Shorts) and tabs open before the toggle
    Services.obs.addObserver((win) => win.setInterval(scan, 1000, win, flag), "browser-delayed-startup-finished");
  } catch (e) {
    Components.utils.reportError(e);
  }
}
