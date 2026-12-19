import { version } from './package.json';

// Must match the release created in Sentry by the "Deploy to production" workflow (package@version enables semver ordering)
export const SENTRY_RELEASE = `fandex@${version}`;
