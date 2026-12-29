<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { TO_WATCH_SLUG, WATCHED_SLUG, statusListLabel } from '~/types/list';
import type { Work } from '~/types/work';

type StatusSlug = typeof TO_WATCH_SLUG | typeof WATCHED_SLUG;

const props = defineProps<{ work: Work }>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();
const { isInFavorites, toggleFavorite } = useFavorites();
const { notifyWorkChanged } = useWorkChanged();

const mainWork = computed(() => props.work.parent_work ?? props.work);
const isFavorite = computed(() => isInFavorites(mainWork.value.slug));

const listStatus = ref<StatusSlug | null>(props.work.user_main_list_status ?? null);

watch(
  () => props.work.user_main_list_status,
  (status) => (listStatus.value = status ?? null)
);

// The action being saved: the buttons stay disabled meanwhile
const pending = ref<'favorite' | StatusSlug | null>(null);

const statusActions = computed(() =>
  [
    { slug: TO_WATCH_SLUG, icon: 'lucide:bookmark' },
    { slug: WATCHED_SLUG, icon: 'lucide:circle-check' }
  ].map((action) => ({
    ...action,
    label: statusListLabel(action.slug as StatusSlug, props.work.work_type),
    active: listStatus.value === action.slug
  }))
);

async function handleFavoriteClick() {
  if (!currentUser.value || pending.value) return;

  pending.value = 'favorite';
  const success = await toggleFavorite(mainWork.value.slug);
  if (success) {
    toast.success('Favoris mis à jour', {
      description: `${mainWork.value.title} a été ${isFavorite.value ? 'ajouté à' : 'retiré de'} vos favoris.`,
      image: mainWork.value.poster ?? undefined
    });
  }
  pending.value = null;
}

// Already in the list (422 on add) or already removed from it (404 on remove)
function isOutOfDate(error: unknown, removing: boolean) {
  const statusCode = (error as { statusCode?: number } | undefined)?.statusCode;
  return statusCode === (removing ? 404 : 422);
}

async function handleStatusClick(slug: StatusSlug, label: string) {
  if (!currentUser.value || pending.value) return;

  const removing = listStatus.value === slug;
  pending.value = slug;

  try {
    if (removing) {
      await apiFetch(`/lists/${slug}/works/${mainWork.value.slug}`, { method: 'DELETE' });
    } else {
      await apiFetch(`/lists/${slug}/works`, {
        method: 'POST',
        body: { work_slug: mainWork.value.slug }
      });
    }

    listStatus.value = removing ? null : slug;
    if (!removing) {
      trackEvent('work-added-to-list', { list: slug, workType: mainWork.value.work_type });
    }
    toast.success(`${mainWork.value.title} ${removing ? 'retiré de' : 'ajouté à'} « ${label} »`, {
      image: mainWork.value.poster ?? undefined
    });
    notifyWorkChanged(props.work);
  } catch (error) {
    // The buttons were out of date (e.g. the work went to "Vu" with the progression, or in another tab):
    // the work is already where the user wanted it
    if (!isOutOfDate(error, removing)) {
      toast.error(`Impossible de mettre à jour « ${label} ». Veuillez réessayer.`);
      return;
    }

    listStatus.value = removing ? null : slug;
    notifyWorkChanged(props.work);
  } finally {
    pending.value = null;
  }
}
</script>

<template>
  <UTooltip
    text="Connectez-vous pour suivre ce contenu"
    :delay-duration="0"
    :content="{ align: 'center', side: 'top', sideOffset: 8 }"
    :disabled="!!currentUser"
  >
    <div class="flex w-fit items-center gap-2" role="group" aria-label="Suivi de l’œuvre">
      <UButton
        :icon="isFavorite ? 'ic:round-favorite' : 'lucide:heart'"
        :color="isFavorite ? 'primary' : 'neutral'"
        :variant="isFavorite ? 'solid' : 'outline'"
        :loading="pending === 'favorite'"
        :disabled="!!pending && pending !== 'favorite'"
        :aria-pressed="isFavorite"
        class="justify-center p-2"
        @click="handleFavoriteClick"
      >
        Favori
      </UButton>

      <UButton
        v-for="action in statusActions"
        :key="action.slug"
        :icon="action.icon"
        :color="action.active ? 'primary' : 'neutral'"
        :variant="action.active ? 'solid' : 'outline'"
        :loading="pending === action.slug"
        :disabled="!!pending && pending !== action.slug"
        :aria-pressed="action.active"
        class="justify-center px-4 py-2"
        @click="handleStatusClick(action.slug as StatusSlug, action.label)"
      >
        {{ action.label }}
      </UButton>
    </div>
  </UTooltip>
</template>
