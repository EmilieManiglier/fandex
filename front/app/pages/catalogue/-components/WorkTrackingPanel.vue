<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames.ts';
import { WATCHED_SLUG } from '~/types/list';
import { progressUnitByWorkType, type Work } from '~/types/work';

import Progress from './Progress.vue';
import SeasonsProgress from './SeasonsProgress.vue';
import WatchCount from './WatchCount.vue';
import WatchDate from './WatchDate.vue';

// Everything the user does on a work: progression, watch date, favorites, lists and administration
const props = defineProps<{ work: Work }>();

const emit = defineEmits<{
  (e: 'progress-changed', work: Work): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const isAdmin = computed(() => currentUser.value?.admin ?? false);

const { isInFavorites, toggleFavorite } = useFavorites();

// Favorites hold main works only: on a season page, they apply to its main work
const favoriteWork = computed(() => props.work.parent_work ?? props.work);

const isFavoriteLoading = ref(false);
const isFavorite = computed(() => isInFavorites(favoriteWork.value.slug));
const { openAddToList } = useAddToListModal();

// A main work with a single season is followed through that season, without leaving the main page.
// Its progression summary is the one of the season.
const singleSeason = computed<Work | null>(() => {
  const [season] = props.work.seasons ?? [];
  if (props.work.parent_work || !season || props.work.seasons.length > 1) return null;

  return { ...season, user_progress: props.work.user_progress };
});

// A season page also lists its sibling seasons: only a main work is tracked season by season
const isTrackedBySeasons = computed(
  () => !props.work.parent_work && props.work.seasons?.length > 1
);

// Movies have no progression, only a watch date
const hasProgress = computed(() => !!progressUnitByWorkType[props.work.work_type]);

const showWatchCount = computed(() => {
  const count = props.work.user_watch_count;
  if (!currentUser.value || !count) return false;

  return props.work.user_list_status === WATCHED_SLUG || count > 1;
});

const tooltipContent = { align: 'center', side: 'top', sideOffset: 8 } as const;

function openListModal() {
  if (!currentUser.value) return;

  // On a season page, the modal lets the user pick the season or its whole main work
  openAddToList(props.work);
}

async function handleFavoriteClick() {
  if (!currentUser.value || isFavoriteLoading.value) return;

  isFavoriteLoading.value = true;

  const success = await toggleFavorite(favoriteWork.value.slug);
  if (success) {
    toast.success('Favoris mis à jour', {
      description: `${favoriteWork.value.title} a été ${isFavorite.value ? 'ajouté à' : 'retiré de'} vos favoris.`,
      image: favoriteWork.value.poster ?? undefined
    });
  }
  isFavoriteLoading.value = false;
}
</script>

<template>
  <aside
    class="bg-surface-elevated border-border flex w-full flex-col gap-5 rounded-2xl border p-5"
    aria-labelledby="work-tracking-title"
  >
    <h2 id="work-tracking-title" class="text-lg font-bold">Mon suivi</h2>
    <template v-if="hasProgress">
      <SeasonsProgress
        v-if="isTrackedBySeasons"
        :work="work"
        @progress-changed="(updated) => emit('progress-changed', updated)"
      />
      <Progress v-else :work="singleSeason ?? work" />
    </template>
    <WatchDate :work="work" />
    <ClientOnly>
      <WatchCount v-if="showWatchCount" :work="work" />
    </ClientOnly>

    <div class="border-border flex flex-wrap gap-4 border-t pt-5">
      <UTooltip
        text="Connectez-vous pour ajouter ce contenu dans vos favoris"
        :delay-duration="0"
        :content="tooltipContent"
        :disabled="!!currentUser"
      >
        <UButton
          :loading="isFavoriteLoading"
          :icon="isFavorite ? 'ic:round-favorite' : 'lucide:heart'"
          @click="handleFavoriteClick"
          class="w-full! md:w-fit! xl:w-full!"
        >
          {{ isFavorite ? 'Dans vos favoris' : 'Ajouter aux favoris' }}
        </UButton>
      </UTooltip>

      <UTooltip
        text="Connectez-vous pour ajouter ce contenu dans une de vos listes"
        :delay-duration="0"
        :content="tooltipContent"
        :disabled="!!currentUser"
      >
        <UButton
          class="w-full! md:w-fit! xl:w-full!"
          color="neutral"
          icon="lucide:bookmark-plus"
          @click="openListModal"
        >
          Ajouter à une liste
        </UButton>
      </UTooltip>

      <p v-if="work.parent_work" class="w-full text-xs text-gray-300">
        Les favoris s’appliquent à l’œuvre entière :
        <NuxtLink :to="`${ROUTES.catalogue}/${work.parent_work.slug}`" class="underline">
          {{ work.parent_work.title }}
        </NuxtLink>
      </p>

      <UButton
        v-if="isAdmin"
        :to="`${ROUTES.adminWorks}/${work.slug}`"
        color="neutral"
        variant="ghost"
        icon="lucide:clipboard-pen-line"
        class="w-full! md:w-fit! xl:w-full!"
      >
        Administrer
      </UButton>
    </div>
  </aside>
</template>
