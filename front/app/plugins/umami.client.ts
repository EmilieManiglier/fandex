// Cookieless audience measurement, loaded only where a website id is configured (production)
export default defineNuxtPlugin(() => {
  const { scriptUrl, websiteId, domains } = useRuntimeConfig().public.umami;

  if (!scriptUrl || !websiteId) return;

  window.umamiBeforeSend = sanitizeAnalyticsPayload;

  // The automatic tracking would count a page view on every query change (catalogue filters, pagination…):
  // page views are only sent when the path changes
  const script = Object.assign(document.createElement('script'), { src: scriptUrl, defer: true });
  Object.entries({
    'data-website-id': websiteId,
    'data-domains': domains,
    'data-do-not-track': 'true',
    'data-auto-track': 'false',
    'data-before-send': 'umamiBeforeSend'
  }).forEach(([name, value]) => script.setAttribute(name, value));
  // The page shown when the script is ready, the ones visited before are not counted
  script.addEventListener('load', () => trackPageView());
  document.head.appendChild(script);

  useRouter().afterEach((to, from, failure) => {
    if (failure || !from.matched.length || to.path === from.path) return;

    trackPageView(to.fullPath, from.fullPath);
  });
});
