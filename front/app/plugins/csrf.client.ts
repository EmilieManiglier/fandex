export default defineNuxtPlugin(async () => {
  const config = useRuntimeConfig();
  const csrfToken = useCookie('_fandex_csrf_token');

  // Initialize CSRF token if not already set
  if (!csrfToken.value) {
    try {
      await $fetch('/csrf_tokens', {
        baseURL: `${config.public.apiBaseUrl}/api/v1`,
        credentials: 'include'
      });
      // The cookie set by the response isn't picked up automatically, it must be resynced.
      refreshCookie('_fandex_csrf_token');
    } catch (error) {
      console.error('Failed to initialize CSRF token:', error);
    }
  }
});
