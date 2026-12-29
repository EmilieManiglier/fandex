import { SENTRY_RELEASE } from './sentry.release';

// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  app: {
    head: {
      title: 'Fandex',
      // Tells the development tabs apart from the production ones
      titleTemplate: process.env.NUXT_PUBLIC_SENTRY_ENV === 'Développement' ? '[DEV] %s' : '%s',
      htmlAttrs: { lang: 'fr' },
      viewport: 'width=device-width, initial-scale=1, viewport-fit=cover',
      meta: [
        { name: 'theme-color', content: '#0d0f14' },
        { name: 'application-name', content: 'Fandex' },
        { name: 'mobile-web-app-capable', content: 'yes' },
        { name: 'apple-mobile-web-app-capable', content: 'yes' },
        { name: 'apple-mobile-web-app-title', content: 'Fandex' },
        { name: 'apple-mobile-web-app-status-bar-style', content: 'black-translucent' }
      ],
      link: [
        { rel: 'preconnect', href: 'https://image.tmdb.org' },
        { rel: 'icon', type: 'image/x-icon', href: '/favicon.ico' },
        { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/favicon-32x32.png' },
        { rel: 'icon', type: 'image/png', sizes: '16x16', href: '/favicon-16x16.png' },
        { rel: 'apple-touch-icon', sizes: '180x180', href: '/apple-touch-icon.png' },
        { rel: 'manifest', href: '/manifest.webmanifest' }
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
    '/profil/mes-informations': { redirect: { to: '/profil', statusCode: 301 } },
    // The browser must always get the latest service worker to pick up its updates
    '/sw.js': { headers: { 'cache-control': 'no-cache' } },
    '/manifest.webmanifest': { headers: { 'content-type': 'application/manifest+json' } },
    // App shell served by the service worker when the PWA is launched: it shows the loader at once instead
    // of a blank screen while the SSR waits for the API, and holds no user data so it is cached until the next deployment
    '/pwa-shell': { ssr: false, isr: true }
  },
  runtimeConfig: {
    public: {
      apiBaseUrl: '', // NUXT_PUBLIC_API_BASE_URL
      sentry: {
        dsn: '', // NUXT_PUBLIC_SENTRY_DSN
        env: '', // NUXT_PUBLIC_SENTRY_ENV
        tracesSampleRate: 0 // NUXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE
      },
      // The tracking is disabled while the website id is empty
      umami: {
        scriptUrl: 'https://cloud.umami.is/script.js', // NUXT_PUBLIC_UMAMI_SCRIPT_URL
        websiteId: '', // NUXT_PUBLIC_UMAMI_WEBSITE_ID
        domains: 'fandex.fr' // NUXT_PUBLIC_UMAMI_DOMAINS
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
