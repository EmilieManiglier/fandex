// Height of the fixed header: it only hides once the page scrolled past it
const HEADER_HEIGHT = 65;
// Ignores small moves (e.g. the bounce at the end of a scroll on iOS)
const DIRECTION_TOLERANCE = 8;
const MOBILE_MEDIA_QUERY = '(max-width: 1023.98px)';

// On mobile, the header hides while scrolling down to leave room for sticky content (e.g. the catalogue
// filters), and comes back when scrolling up
export const useHeaderVisibility = () => {
  const isHeaderHidden = useState('headerHidden', () => false);

  // Listens to the scroll: to call once, from the header element
  function trackScroll(header: Readonly<Ref<HTMLElement | null>>) {
    const route = useRoute();
    let lastScrollY = 0;
    let frame: number | null = null;
    let mobileQuery: MediaQueryList | null = null;

    function update() {
      frame = null;
      const scrollY = window.scrollY;

      if (!mobileQuery?.matches || scrollY <= HEADER_HEIGHT) {
        isHeaderHidden.value = false;
        lastScrollY = scrollY;
        return;
      }

      const delta = scrollY - lastScrollY;
      if (Math.abs(delta) < DIRECTION_TOLERANCE) return;

      // A header holding the keyboard focus stays visible, so that the focused control is not off-screen
      isHeaderHidden.value = delta > 0 && !header.value?.contains(document.activeElement);
      lastScrollY = scrollY;
    }

    function onScroll() {
      frame ??= requestAnimationFrame(update);
    }

    onMounted(() => {
      mobileQuery = window.matchMedia(MOBILE_MEDIA_QUERY);
      lastScrollY = window.scrollY;
      window.addEventListener('scroll', onScroll, { passive: true });
    });

    onBeforeUnmount(() => {
      window.removeEventListener('scroll', onScroll);
      if (frame) cancelAnimationFrame(frame);
    });

    // A new page starts at the top: the header is shown again
    watch(
      () => route.path,
      () => (isHeaderHidden.value = false)
    );
  }

  // A control of the header received the keyboard focus: it must be visible
  function revealHeader() {
    isHeaderHidden.value = false;
  }

  return { isHeaderHidden, trackScroll, revealHeader };
};
