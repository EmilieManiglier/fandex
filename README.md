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
