import * as Sentry from '@sentry/nuxt';
import { SENTRY_RELEASE } from './sentry.release';

const { apiBaseUrl, sentry } = useRuntimeConfig().public;

Sentry.init({
  dsn: sentry.dsn,
  enabled: Boolean(sentry.dsn),
  environment: sentry.env,
  release: SENTRY_RELEASE,
  tracesSampleRate: Number(sentry.tracesSampleRate) || 0,
  // Forward trace headers to the Rails API to link front and back transactions
  tracePropagationTargets: [apiBaseUrl].filter(Boolean),
  // Never send request bodies: login and register forms contain passwords
  dataCollection: { httpBodies: [] }
});
