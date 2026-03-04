import type { UseFetchOptions } from 'nuxt/app';

type UseApiFetchOptions<T> = Omit<UseFetchOptions<T>, 'baseURL'>;

export const useApiFetch = <T>(url: string, options: UseApiFetchOptions<T> = {}) => {
  const config = useRuntimeConfig();

  return useFetch<T>(url, {
    ...options,
    baseURL: config.public.apiBaseUrl as string,
    query: options.query
  } as never);
};
