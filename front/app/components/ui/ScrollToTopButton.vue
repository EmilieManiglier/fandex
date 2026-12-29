<script setup lang="ts">
// It follows the header: hidden while scrolling down so that it does not cover the content,
// shown again when scrolling up, the moment the user looks for the top of the page
const { isHeaderHidden } = useHeaderVisibility();

const isScrolledDown = ref(false);
let frame: number | null = null;

function update() {
  frame = null;
  // Shown once the page scrolled down by more than one screen
  isScrolledDown.value = window.scrollY > window.innerHeight;
}

function onScroll() {
  frame ??= requestAnimationFrame(update);
}

onMounted(() => {
  update();
  window.addEventListener('scroll', onScroll, { passive: true });
});

onBeforeUnmount(() => {
  window.removeEventListener('scroll', onScroll);
  if (frame) cancelAnimationFrame(frame);
});

const isVisible = computed(() => isScrolledDown.value && !isHeaderHidden.value);

function scrollToTop() {
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  window.scrollTo({ top: 0, behavior: reducedMotion ? 'auto' : 'smooth' });
}
</script>

<template>
  <Transition
    enter-active-class="transition duration-200 ease-out motion-reduce:transition-none"
    enter-from-class="translate-y-4 opacity-0"
    leave-active-class="transition duration-150 ease-in motion-reduce:transition-none"
    leave-to-class="translate-y-4 opacity-0"
  >
    <button
      v-if="isVisible"
      type="button"
      class="bg-surface-light border-border shadow-menu hover:bg-surface fixed right-4 bottom-[calc(5rem+env(safe-area-inset-bottom))] z-40 flex size-11 items-center justify-center rounded-full border text-gray-100 transition-colors active:scale-95 lg:right-6 lg:bottom-6"
      aria-label="Revenir en haut de la page"
      @click="scrollToTop"
    >
      <UIcon name="lucide:arrow-up" class="size-5" />
    </button>
  </Transition>
</template>
