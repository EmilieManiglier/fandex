<script setup lang="ts">
import type { Work } from '~/types/work';
import Rating from './Rating.vue';
import WorkTrackingPanel from './WorkTrackingPanel.vue';

// Tracking of a season or a franchise work, from the page of another work. It offers the tracking of the
// page of that work, whose full data is loaded on opening.
const props = defineProps<{ slug: string; title: string }>();

const emit = defineEmits<{ close: [options?: { restoreFocus: boolean }]; changed: [] }>();

const { currentUser } = storeToRefs(useAuthStore());
const apiFetch = useApiFetchRaw();
const { lastChange } = useWorkChanged();

const work = ref<Work | null>(null);
const hasFailed = ref(false);

async function load() {
  hasFailed.value = false;
  try {
    work.value = await apiFetch<Work>(`/works/${props.slug}`);
  } catch {
    hasFailed.value = true;
  }
}

// Another item of the rail was opened: its data replaces the previous one
watch(
  () => props.slug,
  () => {
    work.value = null;
    load();
  },
  { immediate: true }
);

// Its favorite and lists are saved by the tracking components themselves, which tell the page
watch(lastChange, (change) => {
  if (change?.work?.slug === props.slug) load();
});

function handleChanged() {
  load();
  emit('changed');
}

const root = useTemplateRef<HTMLElement>('root');

const IGNORED_OUTSIDE =
  '[data-dismissable-layer], [role="dialog"], [role="alertdialog"], [aria-live], [data-tracking-trigger]';

function handlePointerDown(event: PointerEvent) {
  const target = event.target as Element | null;
  if (!target?.isConnected || root.value?.contains(target) || target.closest(IGNORED_OUTSIDE))
    return;

  emit('close', { restoreFocus: false });
}

function handleKeydown(event: KeyboardEvent) {
  if (event.key !== 'Escape' || event.defaultPrevented) return;
  if (document.querySelector('[data-dismissable-layer]')) return;

  emit('close');
}

onMounted(() => {
  document.addEventListener('pointerdown', handlePointerDown, true);
  window.addEventListener('keydown', handleKeydown, true);
});

onBeforeUnmount(() => {
  document.removeEventListener('pointerdown', handlePointerDown, true);
  window.removeEventListener('keydown', handleKeydown, true);
});
</script>

<template>
  <div
    ref="root"
    role="region"
    :aria-label="`Mon suivi, ${title}`"
    class="bg-surface-elevated border-border-strong mt-5 flex flex-col gap-4 rounded-2xl border p-5"
  >
    <div class="-my-1.5 -me-2 flex items-center justify-between gap-3">
      <h3 class="leading-snug font-bold">
        Mon suivi <span class="font-medium text-gray-400">{{ title }}</span>
      </h3>
      <UButton
        color="neutral"
        variant="ghost"
        icon="lucide:x"
        class="size-11 shrink-0 p-0"
        aria-label="Fermer"
        @click="emit('close')"
      />
    </div>

    <p v-if="hasFailed" class="text-sm text-gray-300">
      Impossible de charger votre suivi.
      <button type="button" class="text-primary cursor-pointer font-semibold" @click="load">
        Réessayer
      </button>
    </p>

    <p v-else-if="!work" class="text-sm text-gray-400">Chargement de votre suivi...</p>

    <WorkTrackingPanel v-else :work="work" inline @progress-changed="handleChanged">
      <template v-if="currentUser" #rating>
        <Rating :work="work" personal @rating-changed="handleChanged" />
      </template>
    </WorkTrackingPanel>
  </div>
</template>
