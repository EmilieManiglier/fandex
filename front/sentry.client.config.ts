import * as Sentry from '@sentry/nuxt';

const { apiBaseUrl, sentry } = useRuntimeConfig().public;

Sentry.init({
  dsn: sentry.dsn,
  enabled: Boolean(sentry.dsn),
  environment: sentry.env,
  tracesSampleRate: Number(sentry.tracesSampleRate) || 0,
  // Forward trace headers to the Rails API to link front and back transactions
  tracePropagationTargets: [apiBaseUrl].filter(Boolean),
  // Never send request bodies: login and register forms contain passwords
  dataCollection: { httpBodies: [] }
});
