// Height of the fixed header: it only hides once the page scrolled past it
const HEADER_HEIGHT = 65;
// Ignores small moves (e.g. the bounce at the end of a scroll on iOS)
const DIRECTION_TOLERANCE = 8;
const MOBILE_MEDIA_QUERY = '(max-width: 1023.98px)';

// Sticky bars registered by the pages (e.g. the catalogue filters). Only filled on the client
const stickyBars = new Set<HTMLElement>();

// A sticky bar is stuck once it reached its `top` offset
function isStuck(bar: HTMLElement): boolean {
  return bar.getBoundingClientRect().top <= parseFloat(getComputedStyle(bar).top) + 1;
}

// The header hides while scrolling down to leave room for sticky content, and comes back when scrolling up.
// On mobile it always does, on desktop only once a sticky bar (e.g. the catalogue filters) is stuck below it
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

      const canHide = mobileQuery?.matches || [...stickyBars].some(isStuck);
      if (!canHide || scrollY <= HEADER_HEIGHT) {
        isHeaderHidden.value = false;
        lastScrollY = scrollY;
        return;
      }

      const delta = scrollY - lastScrollY;
      if (Math.abs(delta) < DIRECTION_TOLERANCE) return;

      // A header holding the keyboard focus stays visible, so that the focused control is not off-screen. A link
      // clicked with the mouse keeps the focus without `:focus-visible`: it must not keep the header visible
      isHeaderHidden.value = delta > 0 && !header.value?.querySelector(':focus-visible');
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

  // Registers a sticky bar: on desktop, the header hides once it is stuck
  function trackStickyBar(bar: Readonly<Ref<HTMLElement | null>>) {
    onMounted(() => {
      if (bar.value) stickyBars.add(bar.value);
    });

    onBeforeUnmount(() => {
      if (bar.value) stickyBars.delete(bar.value);
    });
  }

  // A control of the header received the keyboard focus: it must be visible
  function revealHeader() {
    isHeaderHidden.value = false;
  }

  return { isHeaderHidden, trackScroll, trackStickyBar, revealHeader };
};
