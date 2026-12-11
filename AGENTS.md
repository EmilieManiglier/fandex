# AGENTS.md

This monorepo app is composed of a Ruby on Rails backend and a NuxtJS frontend.
It helps users to track their media (movies, series, animes, mangas or manwhas), lists them in their favorites or custom list and add comments to any media.

## Setup commands

- Install api deps: `cd api && bundle install`
- Install frontend deps: `cd front && yarn install`
- Start dev server: `./scripts/dev`

## API

The Ruby on Rails API is located in the `api` directory.

- Whenever you add / edit / remove code from the `api/app/controllers`
  directory, adapt the related Swagger tests in `api/spec/swagger` as well as
  the requests specs in `api/spec/requests`
- More generally an edit in the `api/app` folder should always trigger one or
  more test changes in `api/spec`
- Always use one expect per test

## Code style

- Single quotes
- Use functional patterns where possible
- Add only meaningful comments, always in english

## GitHub

- Use github template and fill it
- Assign the current user
- Do not add generated with Claude
- Do not add yourself as co-author of commits (no `Co-Authored-By` trailer)
- Always write the commit message in English, no matter what. The commit message must be a single sentence,
  prefixed with the appropriate [Conventional Commits](https://www.conventionalcommits.org) type (e.g. `feat:`,
  `fix:`, `refactor:`, `chore:`, `docs:`), and should be concise and descriptive
