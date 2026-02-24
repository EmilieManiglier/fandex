import { defineConfig } from 'cypress';

import axios from 'axios';
import dotenv from 'dotenv';
import os from 'os';
import path from 'path';

let currentEnv;
let artifactsPath;

try {
  if (process.env.SENTRY_ENV === 'Jenkins') {
    console.info('Using Jenkins environment variables');
    currentEnv = 'jenkins';
    artifactsPath = '../jenkins-tmp/cypress';
  } else {
    console.info('Using test environment variables');
    currentEnv = 'test';
    artifactsPath = './cypress';
  }
} catch {
  console.info('Defaulting to test environment variables');
  currentEnv = 'test';
  artifactsPath = './cypress';
}

dotenv.config({ path: `.env.${currentEnv}`, override: true });

// Axios configuration
const baseUrl = process.env.VITE_API_BASE_URL ?? process.env.API_BASE_URL;
const api = axios.create({ baseURL: `${baseUrl}/api/v1` });

// Get the os name in order to disable video recording on macOS
// because we use firefox as browser which is not compatible with video recording yet
// see https://docs.cypress.io/app/guides/screenshots-and-videos#Videos
const isMacOS = os.platform() === 'darwin';

export default defineConfig({
  e2e: {
    baseUrl: baseUrl,
    browser: 'firefox',
    setupNodeEvents(on, config) {
      on('task', {
        async 'db:truncate'() {
          config = {
            headers: {
              'x-browser': 'cypress-driven'
            }
          };
          // Send request to backend API to re-seed database with test data
          const { data } = await api.delete('test/database', config);

          return data;
        }
      });

      on('before:browser:launch', (browser = {}, launchOptions) => {
        if (browser.family === 'chromium' && browser.name !== 'electron') {
          // auto open devtools
          launchOptions.args.push('--auto-open-devtools-for-tabs');
          launchOptions.args.push('--window-size=1920,1080');
        }

        if (browser.family === 'firefox') {
          // auto open devtools
          launchOptions.args.push('--devtools');
          launchOptions.args.push('--window-size=1920,1080');
        }

        if (browser.name === 'electron') {
          // auto open devtools
          launchOptions.preferences.devTools = true;

          // set window size
          launchOptions.preferences.width = 1920;
          launchOptions.preferences.height = 1080;
        }

        // whatever you return here becomes the launchOptions
        return launchOptions;
      });
    },
    retries: {
      runMode: 3,
      openMode: 0
    },
    screenshotsFolder: path.join(__dirname, `${artifactsPath}/screenshots`),
    testIsolation: true,
    video: !isMacOS,
    videosFolder: path.join(__dirname, `${artifactsPath}/videos`),
    viewportWidth: 1280,
    viewportHeight: 720
  }
});
