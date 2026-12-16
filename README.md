# Fandex

Platform for multimedia tracking

## Getting Started

These instructions will get you a copy of the project up and
running on your local machine for development and testing purposes.

See deployment for notes on how to deploy the project on a live system.

### Requirements

```bash
### ruby 4.0.1
use rbenv on MacOS or Linux

### libvips or vips on MacOS
brew install vips

### bundle 2.1.4
gem install bundler
rbenv rehash

### postgresql > 9.6
use brew on MacOS

### nodes.js > 14
use brew on MacOS

### yarn
see official website
```

### Installing and running the app

Run these scripts:

```bash
./scripts/setup
./scripts/reset-db
./scripts/dev
```

➡️ Frontend is available at [http://localhost:5200](http://localhost:5200)

➡️ Backend is avaiable at [http://localhost:3000](http://localhost:3000),

➡️ Error reporting and tracing is available at [http://localhost:8969](http://localhost:8969),

⚠️ You should not need to use the backend URL as all requests to the backend should be proxied by vite.js

## Running the tests

Run the command:

```bash
./scripts/test-api
./scripts/test-e2e
# or to test all in one
./scripts/test
```

## Error Monitoring (Sentry)

Errors and performance traces of both apps are sent to Sentry. Use one Sentry
project per app (Rails and Nuxt), each with its own DSN. Leave the DSNs empty
locally: errors are then only shown in Spotlight
([http://localhost:8969](http://localhost:8969)).

### API (Rails)

Configure these variables on the server running the API:

| Variable | Value |
| --- | --- |
| `SENTRY_DSN` | DSN of the Rails Sentry project |
| `SENTRY_ENV` | `Recette` or `Production` |
| `SENTRY_TRACES_SAMPLE_RATE` | Share of traced requests, e.g. `0.2` |
| `SENTRY_RELEASE` | Optional, deployed commit SHA or version |

### Front (Nuxt on Cloudflare Pages)

Configure these variables in the Cloudflare Pages project, for both the build
and the runtime (Settings > Variables and Secrets):

| Variable | Value |
| --- | --- |
| `NUXT_PUBLIC_SENTRY_DSN` | DSN of the Nuxt Sentry project |
| `NUXT_PUBLIC_SENTRY_ENV` | `Recette` or `Production` |
| `NUXT_PUBLIC_SENTRY_TRACES_SAMPLE_RATE` | Share of traced navigations, e.g. `0.2` |
| `SENTRY_AUTH_TOKEN` | Secret, organization auth token used to upload source maps |
| `SENTRY_ORG` | Sentry organization slug |
| `SENTRY_PROJECT` | Nuxt Sentry project slug |

The `nodejs_compat` compatibility flag must be enabled on the Pages project
(Settings > Runtime) for server-side (SSR) error reporting.

## TMDB Imports

The `TMDB Sync` GitHub Actions workflow imports on the first day of every month
at 03:17 UTC. It can
also be started from the Actions tab or the web administration panel. GitHub
connects to the production server over SSH and runs the deployed Rails code;
the workflow does not deploy code or need direct database access.

### SSH Configuration

Create a GitHub environment named `production`. Configure these environment
secrets:

| Secret | Value |
| --- | --- |
| `TMDB_SYNC_SSH_HOST` | Production server hostname or IP address |
| `TMDB_SYNC_SSH_USER` | Dedicated, unprivileged application user |
| `TMDB_SYNC_SSH_PRIVATE_KEY` | Private key whose public key is authorized on the server |
| `TMDB_SYNC_SSH_KNOWN_HOSTS` | Server host-key entry, verified through a trusted channel |

Configure these environment variables:

| Variable | Value |
| --- | --- |
| `TMDB_SYNC_API_PATH` | Absolute path to the deployed `api` directory |
| `TMDB_SYNC_SSH_PORT` | Optional SSH port; defaults to `22` |

The server must accept SSH from the runner. For a custom port, the known-hosts
entry must use `[hostname]:port`. Do not bypass host-key verification.

The SSH user's non-interactive login Bash environment must provide Ruby,
Bundler, installed application dependencies, and all production environment
variables needed to boot Rails, including PostgreSQL credentials and the TMDB
API credentials. Variables configured only in a web-server service are not
automatically available over SSH. The user needs write access to `api/tmp`.
This workflow assumes Rails is installed on the host, not inside a container.

Merge the workflow into the default branch to enable scheduled executions.
Schedules can be delayed; free public repositories can have schedules disabled
after 60 days of inactivity. GitHub serializes this workflow, but only retains
one pending run: a new request can replace an older pending request. A server
file lock also rejects simultaneous imports, including local CLI runs.

### Web Administration

Configure these variables on the Rails backend, never in the frontend:

| Variable | Value |
| --- | --- |
| `TMDB_SYNC_GITHUB_REPOSITORY` | GitHub `owner/repository` containing the workflow |
| `TMDB_SYNC_GITHUB_TOKEN` | Fine-grained token scoped to that repository with Actions write permission |
| `TMDB_SYNC_GITHUB_REF` | Deployed branch containing the workflow; defaults to `main` |

The admin button dispatches one workflow with the selected media types, page
limit, mode, and minimum release date. Acceptance means GitHub accepted the
request, not that the import has finished. Follow execution and errors in the
Actions tab. No GitHub token is needed for scheduled runs or local imports.

### Local Execution and Recovery

From the deployed `api` directory, with the production environment configured:

```bash
RAILS_ENV=production bundle exec rails import:tmdb:sync_now
```

Defaults: films, series, and anime; five pages per type and country; releases
from `1990-01-01`. Full mode processes successive batches without a job queue:

```bash
RAILS_ENV=production TMDB_SYNC_MEDIA_TYPES=movie,anime TMDB_SYNC_FULL=true \
	TMDB_SYNC_PAGES=100 TMDB_SYNC_PAGE_START=11 \
	TMDB_SYNC_MINIMUM_RELEASE_DATE=2000-01-01 \
	bundle exec rails import:tmdb:sync_now
```

`TMDB_SYNC_PAGES` is an absolute final page, not a batch size (maximum 100).
`TMDB_SYNC_PAGE_START` is available for full-mode recovery, including through
the Actions tab. There is no automatic checkpoint: inspect the logs before
resuming. Existing works are updated, not intentionally duplicated; those
updates can overwrite manually edited imported fields.

Validation failures, overlapping imports, and reported import errors exit
unsuccessfully so GitHub marks the run as failed. GitHub-hosted jobs time out
after six hours; use smaller imports if necessary. After a timeout, verify
whether the remote process is still running before retrying.

## Linters

### Rubocop

```bash
bundle exec rubocop
```

### Javascript

Javascript code is linted with eslint

### Css

SASS code is linted with stylelint

## Built With

- [Ruby on Rails](https://rubyonrails.org/) - The framework used to build the back
- [NuxtJs](https://i18n.nuxtjs.org/) - The framework to build the front

## License

This project is licensed under a proprietary License - see the [LICENSE.md](LICENSE.md) file for details
