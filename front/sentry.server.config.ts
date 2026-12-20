import * as Sentry from '@sentry/nuxt';
import { SENTRY_RELEASE } from './sentry.release';

// Server side (SSR) on Vercel: bundled into the Nitro server and run at startup, before the Nuxt runtime config
// exists, so the options are read from the environment variables
Sentry.init({
  dsn: process.env.NUXT_PUBLIC_SENTRY_DSN,
  enabled: Boolean(process.env.NUXT_PUBLIC_SENTRY_DSN),
  environment: process.env.NUXT_PUBLIC_SENTRY_ENV,
  release: SENTRY_RELEASE,
  tracesSampleRate: Number(process.env.NUXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE) || 0,
  // Never send request bodies: login and register forms contain passwords
  dataCollection: { httpBodies: [] }
});
