import type { Ref } from 'vue';

const FADE_SIZE = '1.5rem';

// Fades the edges of a horizontal scroller (see the `scroll-fade` utility) where content is hidden,
// so that the user understands there is more to scroll to
export const useScrollFade = (target: Ref<HTMLElement | null>, fadeSize = FADE_SIZE) => {
  const hiddenStart = ref(false);
  const hiddenEnd = ref(false);

  function update() {
    const element = target.value;
    if (!element) return;

    // One pixel of tolerance: scroll positions can be fractional
    hiddenStart.value = element.scrollLeft > 1;
    hiddenEnd.value = element.scrollLeft + element.clientWidth < element.scrollWidth - 1;
  }

  const resizeObserver = import.meta.client ? new ResizeObserver(update) : null;

  watch(
    target,
    (element, previousElement) => {
      previousElement?.removeEventListener('scroll', update);
      if (previousElement) resizeObserver?.unobserve(previousElement);
      if (!element) return;

      element.addEventListener('scroll', update, { passive: true });
      resizeObserver?.observe(element);
      update();
    },
    { flush: 'post' }
  );

  // The content may change without resizing the scroller (e.g. a new filter chip or another count)
  onUpdated(update);

  onBeforeUnmount(() => {
    target.value?.removeEventListener('scroll', update);
    resizeObserver?.disconnect();
  });

  const fadeStyle = computed(() => ({
    '--scroll-fade-start': hiddenStart.value ? fadeSize : '0px',
    '--scroll-fade-end': hiddenEnd.value ? fadeSize : '0px'
  }));

  return { fadeStyle };
};
