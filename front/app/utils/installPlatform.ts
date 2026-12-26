import {
  installBrowsers,
  installDevices,
  type InstallBrowser,
  type InstallDevice
} from '~/types/installGuide';

export type InstallPlatform = { device: InstallDevice; browser: InstallBrowser };

// iPadOS reports itself as a Mac: only its touch screen tells them apart
function isIos(userAgent: string, maxTouchPoints: number) {
  return /iPhone|iPad|iPod/.test(userAgent) || (/Macintosh/.test(userAgent) && maxTouchPoints > 1);
}

function androidBrowser(userAgent: string): InstallBrowser {
  if (/SamsungBrowser/.test(userAgent)) return installBrowsers.SAMSUNG;
  if (/Firefox/.test(userAgent)) return installBrowsers.FIREFOX;
  return installBrowsers.CHROME;
}

function desktopBrowser(userAgent: string): InstallBrowser {
  if (/Edg\//.test(userAgent)) return installBrowsers.EDGE;
  if (/Firefox/.test(userAgent)) return installBrowsers.FIREFOX;
  if (/Safari/.test(userAgent) && !/Chrome|Chromium/.test(userAgent)) return installBrowsers.SAFARI;
  return installBrowsers.CHROME;
}

// Guesses the install guide matching the visitor, every other browser falls back to Chrome
export function detectInstallPlatform(userAgent: string, maxTouchPoints = 0): InstallPlatform {
  // Every browser on iOS installs through the share menu, as Safari does
  if (isIos(userAgent, maxTouchPoints)) {
    return { device: installDevices.IOS, browser: installBrowsers.SAFARI };
  }

  if (/Android/.test(userAgent)) {
    return { device: installDevices.ANDROID, browser: androidBrowser(userAgent) };
  }

  return { device: installDevices.DESKTOP, browser: desktopBrowser(userAgent) };
}
