// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  components: [{ path: '~/components/ui', pathPrefix: false }, '~/components'],
  devtools: { enabled: true },
  modules: ['@nuxt/ui'],
  css: ['@/assets/css/main.css'],
  colorMode: {
    preference: 'dark', // default mode
    fallback: 'dark',
    classSuffix: ''
  },
  runtimeConfig: {
    public: {
      apiBaseUrl: '' // NUXT_PUBLIC_API_BASE_URL
    }
  }
});
