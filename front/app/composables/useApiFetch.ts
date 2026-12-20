import type { AnyServerRouteMethod, KeysOf, UseFetchOptions } from 'nuxt/app';
import type { NitroFetchOptions, NitroFetchRequest } from 'nitropack';
import type { FetchContext } from 'ofetch';
import type { NuxtApp } from '#app';
import { ROUTES } from '~/constants/routeNames';
import { useAuthStore } from '~/stores/auth';

// Widen the HTTP method: by default `UseFetchOptions` only accepts 'get' for unknown (external) routes
type UseApiFetchOptions<T> = Omit<
  UseFetchOptions<T, T, KeysOf<T>, undefined, string, AnyServerRouteMethod>,
  'baseURL'
>;
type ApiFetchOptions = Omit<NitroFetchOptions<NitroFetchRequest>, 'baseURL'>;
type Fetcher = (request: string, options?: ApiFetchOptions) => Promise<unknown>;
type ResponseErrorHook = (context: FetchContext) => unknown;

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

// Tells the login page to explain that the account is suspended
export const SUSPENDED_ACCOUNT_QUERY = { compte: 'suspendu' } as const;

// Set on the client only (never shared between SSR requests), once a suspended user is being sent to
// the login page: the page reloads, so the errors of the requests still running are not reported
let signingOutSuspendedUser = false;

// A request expecting a file (e.g. the data export) receives its JSON error as a Blob too
async function errorReason(data: unknown) {
  if (!(data instanceof Blob)) return (data as { reason?: string } | undefined)?.reason;

  try {
    return (JSON.parse(await data.text()) as { reason?: string }).reason;
  } catch {
    return undefined;
  }
}

async function isSuspendedAccountResponse({ request, response }: FetchContext) {
  // The login page reports a suspended account on its own
  if (response?.status !== 401 || String(request).endsWith('/users/sign_in')) return false;

  return (await errorReason(response._data)) === 'suspended';
}

// The API signs out a user suspended while browsing, and gives the reason on that request only:
// the user is signed out of the front app too, and sent to the login page which explains why
function signOutSuspendedUser(nuxtApp: NuxtApp | null) {
  if (!nuxtApp) return;

  nuxtApp.runWithContext(() => {
    useAuthStore().setCurrentUser(null);

    const route = useRoute();
    if (route.path === ROUTES.login && route.query.compte === SUSPENDED_ACCOUNT_QUERY.compte)
      return;

    const loginUrl = { path: ROUTES.login, query: SUSPENDED_ACCOUNT_QUERY };
    // A full reload on the client, so that no data of the signed out user is left in the app
    if (import.meta.client) {
      signingOutSuspendedUser = true;
      window.location.assign(useRouter().resolve(loginUrl).href);
      return;
    }

    return navigateTo(loginUrl);
  });
}

const onResponseErrorHooks = (nuxtApp: NuxtApp | null, hooks: unknown): ResponseErrorHook => {
  const callerHooks = [hooks ?? []].flat() as ResponseErrorHook[];

  return async (context) => {
    if (await isSuspendedAccountResponse(context)) signOutSuspendedUser(nuxtApp);
    if (signingOutSuspendedUser) return;

    for (const hook of callerHooks) await hook(context);
  };
};

const holdWhileSigningOut =
  (fetcher: Fetcher): Fetcher =>
  async (request, options) => {
    try {
      return await fetcher(request, options);
    } catch (error) {
      if (signingOutSuspendedUser) return new Promise(() => {});
      throw error;
    }
  };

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
    $fetch: holdWhileSigningOut(retryOnStaleCsrfToken($fetch as Fetcher)),
    baseURL: `${config.public.apiBaseUrl}/api/v1`,
    credentials: 'include',
    headers: {
      ...fetchOptions.headers,
      ...requestHeaders, // Forward cookies during SSR
      'X-CSRF-Token': csrfToken.value || ''
    },
    onResponse() {
      refreshCookie(CSRF_COOKIE_NAME);
    },
    onResponseError: onResponseErrorHooks(tryUseNuxtApp(), fetchOptions.onResponseError)
  } as never);
};

export const useApiFetchRaw = () => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie(CSRF_COOKIE_NAME);
  const apiFetch = holdWhileSigningOut(retryOnStaleCsrfToken($fetch as Fetcher));
  const nuxtApp = tryUseNuxtApp();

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
      },
      onResponseError: onResponseErrorHooks(nuxtApp, fetchOptions.onResponseError)
    } as ApiFetchOptions) as Promise<T>;
};
