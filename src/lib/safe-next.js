// Where to send someone after they log in or sign up (the ?next=... part of
// the address). Only pages on THIS site are allowed; anything else gives
// `fallback`.
//
// Why URL parsing and not a simple "starts with /" check: browsers silently
// remove tabs and line breaks from addresses, so a link with
// ?next=/%09/evil.example becomes //evil.example — which means "go to the
// website evil.example". Letting the browser's own URL parser read it first,
// then comparing the site (origin), closes that trick.
export function safeNext(raw, fallback = '/account') {
  if (!raw) return fallback;
  try {
    const url = new URL(raw, window.location.origin);
    if (url.origin !== window.location.origin) return fallback;
    return url.pathname + url.search + url.hash;
  } catch {
    return fallback;
  }
}
