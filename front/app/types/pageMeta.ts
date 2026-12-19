declare module '#app' {
  interface PageMeta {
    // Displays the posters on mobile in the auth layout
    showMobilePosters?: boolean;
    // Auth layout without the posters column, so that the content takes the whole width
    hidePosters?: boolean;
  }
}

export {};
