// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  components: [{ path: '~/components/ui', pathPrefix: false }, '~/components'],
  devtools: { enabled: true },
  modules: ['@nuxt/ui', '@nuxt/image'],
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
  },
  image: {
    domains: ['image.tmdb.org']
  },
  app: {
    head: {
      link: [
        { rel: 'preconnect', href: 'https://image.tmdb.org' }
      ]
    }
  }
});
