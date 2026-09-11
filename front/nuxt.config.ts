// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  app: {
    head: {
      title: 'Fandex',
      htmlAttrs: { lang: 'fr' },
      link: [
        { rel: 'preconnect', href: 'https://image.tmdb.org' },
        { rel: 'icon', type: 'image/x-icon', href: '/favicon.ico' }
      ]
    }
  },
  compatibilityDate: '2025-07-15',
  components: [{ path: '~/components/ui', pathPrefix: false }, '~/components'],
  devtools: { enabled: true },
  modules: [
    '@nuxt/ui',
    '@nuxt/image',
    '@pinia/nuxt',
    'nuxt-tiptap-editor',
    'nuxt-lucide-icons',
    'nuxt-viewport'
  ],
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
  }
});
