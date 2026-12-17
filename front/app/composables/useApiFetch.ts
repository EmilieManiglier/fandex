import type { AnyServerRouteMethod, KeysOf, UseFetchOptions } from 'nuxt/app';
import type { NitroFetchOptions, NitroFetchRequest } from 'nitropack';

// Widen the HTTP method: by default `UseFetchOptions` only accepts 'get' for unknown (external) routes
type UseApiFetchOptions<T> = Omit<
  UseFetchOptions<T, T, KeysOf<T>, undefined, string, AnyServerRouteMethod>,
  'baseURL'
>;
type ApiFetchOptions = Omit<NitroFetchOptions<NitroFetchRequest>, 'baseURL'>;
type Fetcher = (request: string, options?: ApiFetchOptions) => Promise<unknown>;

const CSRF_COOKIE_NAME = '_fandex_csrf_token';

// Read straight from document.cookie: the cookie set by the failed response is not synced in useCookie yet
function readCsrfTokenCookie() {
  const match = document.cookie.match(new RegExp(`(?:^|;\\s*)${CSRF_COOKIE_NAME}=([^;]*)`));
  return match?.[1] ? decodeURIComponent(match[1]) : '';
}

// On the client, the cookie is the source of truth: the useCookie ref is synced asynchronously after a response
function currentCsrfToken(cookieToken: string | null | undefined) {
  return (import.meta.client && readCsrfTokenCookie()) || cookieToken || '';
}

function isStaleCsrfTokenError(error: unknown) {
  const { statusCode, data } = (error ?? {}) as {
    statusCode?: number;
    data?: { errors?: string[] };
  };

  return statusCode === 401 && data?.errors?.includes('invalid_authenticity_token') === true;
}

// The CSRF token expires whenever the API session changes (e.g. sign in on ActiveAdmin):
// the API then sends a fresh token along with the error, so the request is retried once with it
const retryOnStaleCsrfToken =
  (fetcher: Fetcher): Fetcher =>
  async (request, options = {}) => {
    try {
      return await fetcher(request, options);
    } catch (error) {
      if (!import.meta.client || !isStaleCsrfTokenError(error)) throw error;

      refreshCookie(CSRF_COOKIE_NAME);

      return fetcher(request, {
        ...options,
        headers: {
          ...(options.headers as Record<string, string>),
          'X-CSRF-Token': readCsrfTokenCookie()
        }
      });
    }
  };

export const useApiFetch = <T>(url: string, fetchOptions: UseApiFetchOptions<T> = {}) => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie(CSRF_COOKIE_NAME);

  // Forward cookies from incoming request during SSR
  const requestHeaders = useRequestHeaders(['cookie']);

  return useFetch<T>(url, {
    ...fetchOptions,
    $fetch: retryOnStaleCsrfToken($fetch as Fetcher),
    baseURL: `${config.public.apiBaseUrl}/api/v1`,
    credentials: 'include', // To include cookies in requests
    headers: {
      ...fetchOptions.headers,
      ...requestHeaders, // Forward cookies during SSR
      'X-CSRF-Token': csrfToken.value || ''
    },
    onResponse() {
      refreshCookie(CSRF_COOKIE_NAME);
    }
  } as never);
};

export const useApiFetchRaw = () => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie(CSRF_COOKIE_NAME);
  const apiFetch = retryOnStaleCsrfToken($fetch as Fetcher);

  return <T>(url: string, fetchOptions: ApiFetchOptions = {}) =>
    apiFetch(url, {
      ...fetchOptions,
      baseURL: `${config.public.apiBaseUrl}/api/v1`,
      credentials: 'include',
      headers: {
        ...(fetchOptions.headers as Record<string, string>),
        'X-CSRF-Token': currentCsrfToken(csrfToken.value)
      },
      onResponse() {
        refreshCookie(CSRF_COOKIE_NAME);
      }
    } as ApiFetchOptions) as Promise<T>;
};
