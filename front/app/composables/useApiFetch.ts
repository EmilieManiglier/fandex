import type { UseFetchOptions } from 'nuxt/app';
import type { NitroFetchOptions, NitroFetchRequest } from 'nitropack';

type UseApiFetchOptions<T> = Omit<UseFetchOptions<T>, 'baseURL'>;
type ApiFetchOptions = Omit<NitroFetchOptions<NitroFetchRequest>, 'baseURL'>;

export const useApiFetch = <T>(url: string, options: UseApiFetchOptions<T> = {}) => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie('_fandex_csrf_token');

  // Forward cookies from incoming request during SSR
  const requestHeaders = useRequestHeaders(['cookie']);

  return useFetch<T>(url, {
    ...options,
    baseURL: config.public.apiBaseUrl as string,
    credentials: 'include', // To include cookies in requests
    headers: {
      ...options.headers,
      ...requestHeaders, // Forward cookies during SSR
      'X-CSRF-Token': csrfToken.value || ''
    }
  } as never);
};

export const useApiFetchRaw = () => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie('_fandex_csrf_token');

  return <T>(url: string, options: ApiFetchOptions = {}) =>
    $fetch<T>(url, {
      ...options,
      baseURL: config.public.apiBaseUrl as string,
      credentials: 'include',
      headers: {
        ...(options.headers as Record<string, string>),
        'X-CSRF-Token': csrfToken.value || ''
      }
    } as NitroFetchOptions<NitroFetchRequest>);
};
