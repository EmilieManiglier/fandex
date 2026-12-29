type AnalyticsEventData = Record<string, string | number | boolean>;

type UmamiPayload = {
  url?: string;
  referrer?: string;
  [key: string]: unknown;
};

type UmamiTrack = {
  (name: string, data?: AnalyticsEventData): void;
  // Without a name, a page view is sent with the payload returned by the callback
  (payload?: (props: UmamiPayload) => UmamiPayload): void;
};

declare global {
  interface Window {
    umami?: { track: UmamiTrack };
    umamiBeforeSend?: (type: string, payload: UmamiPayload) => UmamiPayload | false;
  }
}

// Read by the Umami script before each send: any value disables the tracking on this browser
export const ANALYTICS_OPT_OUT_KEY = 'umami.disabled';

// Only these query parameters are kept: the others may hold a reset password token or a free search text
const ALLOWED_QUERY_PARAMS = ['work_type', 'sort', 'page', 'source'];
const EXCLUDED_PATH_PREFIXES = ['/admin', '/design-system'];

// The tracker sends either a path or a full URL depending on its version: the same form is sent back
function sanitizeUrl(parsed: URL, isAbsolute: boolean) {
  const params = new URLSearchParams(
    [...parsed.searchParams].filter(([key]) => ALLOWED_QUERY_PARAMS.includes(key))
  );
  const query = params.toString();
  const path = `${parsed.pathname}${query ? `?${query}` : ''}`;

  return isAbsolute ? `${parsed.origin}${path}` : path;
}

// Keeps the origin and path of the previous site only, its query may hold personal data
function sanitizeReferrer(referrer: string) {
  try {
    const parsed = new URL(referrer);
    return `${parsed.origin}${parsed.pathname}`;
  } catch {
    return '';
  }
}

export function sanitizeAnalyticsPayload(_type: string, payload: UmamiPayload) {
  if (!payload.url) return payload;

  const parsed = new URL(payload.url, window.location.origin);
  if (EXCLUDED_PATH_PREFIXES.some((prefix) => parsed.pathname.startsWith(prefix))) return false;

  return {
    ...payload,
    url: sanitizeUrl(parsed, /^https?:\/\//.test(payload.url)),
    ...(payload.referrer && { referrer: sanitizeReferrer(payload.referrer) })
  };
}

// With the automatic tracking off, the tracker keeps the URL of the first page: the visited one is given.
// The previous page is sent as referrer, as the automatic tracking does, so that the source of the visit
// is not counted again on every page.
export function trackPageView(path?: string, previousPath?: string) {
  try {
    if (!path || !previousPath) {
      window.umami?.track();
      return;
    }

    window.umami?.track((props) => {
      const isAbsolute = /^https?:\/\//.test(props.url ?? '');
      const toUrl = (value: string) =>
        isAbsolute ? new URL(value, window.location.origin).href : value;

      return {
        ...props,
        url: toUrl(path),
        referrer: new URL(previousPath, window.location.origin).href
      };
    });
  } catch {
    // The tracking must never break the navigation
  }
}

// Never send anything that identifies the user (id, username, email, free text):
// the audience measurement is exempted from consent only as long as it stays anonymous
export function trackEvent(name: string, data?: AnalyticsEventData) {
  if (import.meta.server) return;

  try {
    window.umami?.track(name, data);
  } catch {
    // The tracking must never break the action that triggered it
  }
}

export function isAnalyticsOptedOut() {
  try {
    return !!window.localStorage.getItem(ANALYTICS_OPT_OUT_KEY);
  } catch {
    return false;
  }
}

export function setAnalyticsOptOut(optedOut: boolean) {
  try {
    if (optedOut) window.localStorage.setItem(ANALYTICS_OPT_OUT_KEY, '1');
    else window.localStorage.removeItem(ANALYTICS_OPT_OUT_KEY);
    return true;
  } catch {
    return false;
  }
}
