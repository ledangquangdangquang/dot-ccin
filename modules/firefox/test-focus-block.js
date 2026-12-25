// Self-check: node test-focus-block.js
const assert = require("assert");
const src = require("fs").readFileSync(__dirname + "/focus-block.js", "utf8");
const { isBlocked, isFunVideo } = new Function(
  "Components",
  src.replace(/\n  try \{[\s\S]*$/, "\n  return { isBlocked, isFunVideo };\n}"),
)();
const blocked = (url) => !!isBlocked(new URL(url).host, new URL(url).pathname);

for (const url of [
  "https://www.youtube.com/", "https://www.youtube.com/shorts/abc", "https://m.youtube.com/feed/trending",
  "https://www.facebook.com/", "https://www.facebook.com/watch/", "https://www.facebook.com/groups/feed/",
  "https://www.instagram.com/reels/", "https://x.com/home", "https://www.reddit.com/r/funny/", "https://voz.vn/f/abc.17/",
  "https://www.tiktok.com/@a/video/1", "https://www.netflix.com/browse", "https://phimmoi.net/", "https://truyenqq.com/",
]) assert(blocked(url), "should block " + url);

for (const url of [
  "https://www.youtube.com/results", "https://www.youtube.com/watch", "https://music.youtube.com/", "https://studio.youtube.com/",
  "https://www.facebook.com/messages/t/1", "https://www.facebook.com/groups/123/", "https://www.facebook.com/v19.0/dialog/oauth",
  "https://developers.facebook.com/", "https://x.com/a/status/1", "https://x.com/i/oauth2/authorize",
  "https://www.reddit.com/r/NixOS/comments/1/x/", "https://voz.vn/t/abc.1/", "https://truyenthong.hust.edu.vn/",
  "https://github.com/", "https://claude.ai/", "https://discord.com/app",
]) assert(!blocked(url), "should allow " + url);

assert(isFunVideo('"category":"Film \\u0026 Animation"'));
assert(!isFunVideo('"category":"Education"'));
assert(!isFunVideo("<html>"));
console.log("ok");
