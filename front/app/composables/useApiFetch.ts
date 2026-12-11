import type { AnyServerRouteMethod, KeysOf, UseFetchOptions } from 'nuxt/app';
import type { NitroFetchOptions, NitroFetchRequest } from 'nitropack';

// Widen the HTTP method: by default `UseFetchOptions` only accepts 'get' for unknown (external) routes
type UseApiFetchOptions<T> = Omit<
  UseFetchOptions<T, T, KeysOf<T>, undefined, string, AnyServerRouteMethod>,
  'baseURL'
>;
type ApiFetchOptions = Omit<NitroFetchOptions<NitroFetchRequest>, 'baseURL'>;

export const useApiFetch = <T>(url: string, fetchOptions: UseApiFetchOptions<T> = {}) => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie('_fandex_csrf_token');

  // Forward cookies from incoming request during SSR
  const requestHeaders = useRequestHeaders(['cookie']);

  return useFetch<T>(url, {
    ...fetchOptions,
    baseURL: `${config.public.apiBaseUrl}/api/v1`,
    credentials: 'include', // To include cookies in requests
    headers: {
      ...fetchOptions.headers,
      ...requestHeaders, // Forward cookies during SSR
      'X-CSRF-Token': csrfToken.value || ''
    },
    onResponse() {
      refreshCookie('_fandex_csrf_token');
    }
  } as never);
};

export const useApiFetchRaw = () => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie('_fandex_csrf_token');

  return <T>(url: string, fetchOptions: ApiFetchOptions = {}) =>
    $fetch<T>(url, {
      ...fetchOptions,
      baseURL: `${config.public.apiBaseUrl}/api/v1`,
      credentials: 'include',
      headers: {
        ...(fetchOptions.headers as Record<string, string>),
        'X-CSRF-Token': csrfToken.value || ''
      },
      onResponse() {
        refreshCookie('_fandex_csrf_token');
      }
    } as NitroFetchOptions<NitroFetchRequest>);
};
