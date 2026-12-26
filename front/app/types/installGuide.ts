export const installDevices = {
  IOS: 'ios',
  ANDROID: 'android',
  DESKTOP: 'desktop'
} as const;

export type InstallDevice = (typeof installDevices)[keyof typeof installDevices];

export const installBrowsers = {
  SAFARI: 'safari',
  CHROME: 'chrome',
  SAMSUNG: 'samsung',
  FIREFOX: 'firefox',
  EDGE: 'edge'
} as const;

export type InstallBrowser = (typeof installBrowsers)[keyof typeof installBrowsers];

// A button of a simplified browser screen, `highlighted` marks the one to click
export type ScreenControl = {
  icon: string;
  label: string;
  highlighted?: boolean;
};

export type ScreenMenu = {
  // `sheet` slides from the bottom of a phone, the others drop from a corner of the screen
  placement: 'sheet' | 'top-right' | 'top-left';
  title?: string;
  items: ScreenControl[];
};

export type ScreenDialog = {
  // `ios` is the full sheet of Safari, `popover` hangs under the address bar of a computer
  variant: 'card' | 'ios' | 'popover';
  title: string;
  description?: string;
  // Switch shown on, e.g. "Ouvrir en tant qu'app web" on iOS
  toggle?: string;
  confirm: string;
  cancel: string;
};

// Simplified view of a browser, drawn by the InstallScreen component
export type InstallScreen = {
  addressBar?: 'top' | 'bottom';
  // Controls shown at the end of the address field
  addressControls?: ScreenControl[];
  // Controls shown next to the address field
  barControls?: ScreenControl[];
  // Toolbar at the bottom of a phone, under the page
  bottomBar?: ScreenControl[];
  // Application menus of macOS, at the top of the screen
  menuBar?: ScreenControl[];
  menu?: ScreenMenu;
  dialog?: ScreenDialog;
  // Home screen of the phone, or dock of the computer, with the installed app
  home?: boolean;
};

export type InstallStep = {
  title: string;
  description: string;
  screen: InstallScreen;
};

export type InstallGuide = {
  device: InstallDevice;
  browser: InstallBrowser;
  label: string;
  icon: string;
  steps: InstallStep[];
  // Extra information shown under the steps
  note?: string;
  // Shown instead of the steps when the browser cannot install web apps
  unsupported?: string;
};
