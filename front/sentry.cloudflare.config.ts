import { defineCloudflareOptions } from '@sentry/cloudflare';
import { SENTRY_RELEASE } from './sentry.release';

type SentryEnv = {
  NUXT_PUBLIC_SENTRY_DSN?: string;
  NUXT_PUBLIC_SENTRY_ENV?: string;
  NUXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE?: string;
};

// Server side (SSR) runs as a Cloudflare Pages Worker: options are read from the Pages bindings
export default defineCloudflareOptions((env: SentryEnv) => ({
  dsn: env.NUXT_PUBLIC_SENTRY_DSN,
  enabled: Boolean(env.NUXT_PUBLIC_SENTRY_DSN),
  environment: env.NUXT_PUBLIC_SENTRY_ENV,
  release: SENTRY_RELEASE,
  tracesSampleRate: Number(env.NUXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE) || 0,
  // Never send request bodies: login and register forms contain passwords
  dataCollection: { httpBodies: [] }
}));
