<script lang="ts" setup>
// revealSpoilers: the passages are shown as plain text, without the toggle (for their own author)
const props = defineProps<{ content: string; revealSpoilers?: boolean }>();

const HIDDEN_LABEL = 'Spoiler masqué : activer pour l’afficher';
const REVEALED_TITLE = 'Cliquer pour masquer à nouveau';

const root = ref<HTMLElement | null>(null);
const html = computed(() => sanitizeCommentHtml(props.content ?? ''));

function spoilers(): HTMLElement[] {
  return Array.from(root.value?.querySelectorAll<HTMLElement>('[data-spoiler]') ?? []);
}

// A hidden passage is announced by its label, not its text, which is not read aloud before being revealed
function hide(spoiler: HTMLElement) {
  spoiler.removeAttribute('data-revealed');
  spoiler.removeAttribute('title');
  spoiler.setAttribute('role', 'button');
  spoiler.setAttribute('tabindex', '0');
  spoiler.setAttribute('aria-expanded', 'false');
  spoiler.setAttribute('aria-label', HIDDEN_LABEL);
}

// A revealed passage stays a button, named by its own text, to be hidden again
function reveal(spoiler: HTMLElement) {
  spoiler.setAttribute('data-revealed', '');
  spoiler.setAttribute('aria-expanded', 'true');
  spoiler.setAttribute('title', REVEALED_TITLE);
  spoiler.removeAttribute('aria-label');
}

function showAsText(spoiler: HTMLElement) {
  spoiler.setAttribute('data-revealed', '');
  ['role', 'tabindex', 'aria-expanded', 'aria-label', 'title'].forEach((attribute) =>
    spoiler.removeAttribute(attribute)
  );
}

function setUpSpoilers() {
  spoilers().forEach((spoiler) => (props.revealSpoilers ? showAsText(spoiler) : hide(spoiler)));
}

function toggle(spoiler: HTMLElement) {
  if (spoiler.hasAttribute('data-revealed')) hide(spoiler);
  else reveal(spoiler);
}

function toggleableSpoilerOf(event: Event): HTMLElement | null {
  if (props.revealSpoilers) return null;
  return (event.target as HTMLElement | null)?.closest<HTMLElement>('[data-spoiler]') ?? null;
}

function handleClick(event: MouseEvent) {
  const spoiler = toggleableSpoilerOf(event);
  if (!spoiler) return;

  const isRevealed = spoiler.hasAttribute('data-revealed');
  // A link inside a revealed passage is followed; inside a hidden one, it must not be before being read
  if (isRevealed && (event.target as HTMLElement).closest('a')) return;

  event.preventDefault();
  toggle(spoiler);
}

function handleKeydown(event: KeyboardEvent) {
  if (event.key !== 'Enter' && event.key !== ' ') return;

  const spoiler = toggleableSpoilerOf(event);
  // Enter on a link inside the passage follows the link
  if (!spoiler || event.target !== spoiler) return;

  event.preventDefault();
  toggle(spoiler);
}

onMounted(setUpSpoilers);
watch([html, () => props.revealSpoilers], () => nextTick(setUpSpoilers));
</script>

<template>
  <div
    v-if="html"
    ref="root"
    class="html-content"
    v-html="html"
    @click="handleClick"
    @keydown="handleKeydown"
  />
</template>
