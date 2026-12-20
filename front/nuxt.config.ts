import { SENTRY_RELEASE } from './sentry.release';

// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  app: {
    head: {
      title: 'Fandex',
      // Tells the development tabs apart from the production ones
      titleTemplate: process.env.NUXT_PUBLIC_SENTRY_ENV === 'Développement' ? '[DEV] %s' : '%s',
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
  hooks: {
    'pages:extend'(pages) {
      if (
        process.env.NUXT_PUBLIC_SENTRY_ENV === 'Développement' ||
        process.env.NUXT_PUBLIC_SENTRY_ENV === 'Recette'
      ) {
        return;
      }

      // Restrict access to all Design System pages in production by removing them from the route list
      function removeDesignSystemPages(routes: typeof pages) {
        for (let index = routes.length - 1; index >= 0; index -= 1) {
          const route = routes[index];

          if (!route) continue;

          if (route.path === '/design-system') {
            routes.splice(index, 1);
            continue;
          }

          if (route.children) {
            removeDesignSystemPages(route.children);
          }
        }
      }

      removeDesignSystemPages(pages);
    }
  },
  modules: ['@nuxt/ui', '@nuxt/image', '@pinia/nuxt', 'nuxt-viewport', '@sentry/nuxt/module'],
  css: ['@/assets/css/main.css'],
  colorMode: {
    preference: 'dark', // default mode
    fallback: 'dark',
    classSuffix: '',
    storage: 'localStorage',
    storageKey: 'fandex-color-mode'
  },
  // Former address of the personal information, linked from the email change mails already sent
  routeRules: {
    '/profil/mes-informations': { redirect: { to: '/profil', statusCode: 301 } }
  },
  runtimeConfig: {
    public: {
      apiBaseUrl: '', // NUXT_PUBLIC_API_BASE_URL
      sentry: {
        dsn: '', // NUXT_PUBLIC_SENTRY_DSN
        env: '', // NUXT_PUBLIC_SENTRY_ENV
        tracesSampleRate: 0 // NUXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE
      }
    }
  },
  // Source maps are uploaded at build time only when SENTRY_AUTH_TOKEN, SENTRY_ORG and SENTRY_PROJECT are set
  sentry: {
    release: { name: SENTRY_RELEASE },
    telemetry: false
  },
  // Images are resized by TMDB rather than by Vercel, whose image optimization is billed per transformation
  image: {
    provider: 'tmdb',
    providers: {
      tmdb: { provider: '~/providers/tmdb' }
    }
  }
});
