import type { UseFetchOptions } from 'nuxt/app';

type UseApiFetchOptions<T> = Omit<UseFetchOptions<T>, 'baseURL'>;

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
