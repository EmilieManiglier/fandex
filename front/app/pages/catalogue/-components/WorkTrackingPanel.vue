<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames.ts';
import { WATCHED_SLUG } from '~/types/list';
import { progressUnitByWorkType, type Work } from '~/types/work';

import Progress from './Progress.vue';
import ReleaseAlertButton from './ReleaseAlertButton.vue';
import SeasonsProgress from './SeasonsProgress.vue';
import WatchCount from './WatchCount.vue';
import WatchDate from './WatchDate.vue';
import WorkStatusActions from './WorkStatusActions.vue';

const props = defineProps<{ work: Work; inline?: boolean }>();

const emit = defineEmits<{
  (e: 'progress-changed', work: Work): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const isAdmin = computed(() => currentUser.value?.admin ?? false);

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

function openListModal() {
  if (!currentUser.value) return;

  // On a season page, the modal lets the user pick the season or its whole main work
  openAddToList(props.work);
}
</script>

<template>
  <component
    :is="inline ? 'div' : 'aside'"
    :class="
      inline
        ? 'grid grid-cols-[repeat(auto-fit,minmax(min(300px,100%),1fr))] items-start gap-x-8 gap-y-5'
        : 'bg-surface-elevated border-border flex w-full flex-col gap-5 rounded-2xl border p-3'
    "
    :aria-labelledby="inline ? undefined : 'work-tracking-title'"
  >
    <h2 v-if="!inline" id="work-tracking-title" class="text-lg font-bold">Mon suivi</h2>

    <div class="flex flex-col gap-2">
      <WorkStatusActions :work="work" />

      <p v-if="work.parent_work" class="text-xs text-gray-300">
        S’applique à l’œuvre entière :
        <NuxtLink :to="`${ROUTES.catalogue}/${work.parent_work.slug}`" class="underline">
          {{ work.parent_work.title }}
        </NuxtLink>
      </p>
    </div>

    <slot name="rating" />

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

    <div
      class="flex flex-wrap items-center gap-x-2 gap-y-1"
      :class="inline ? 'self-end' : 'border-border border-t pt-4'"
    >
      <ReleaseAlertButton v-if="work.upcoming_release" :work="work" />

      <UTooltip
        text="Connectez-vous pour ajouter ce contenu dans une de vos listes"
        :delay-duration="0"
        :content="{ align: 'center', side: 'top', sideOffset: 8 }"
        :disabled="!!currentUser"
      >
        <UButton
          color="neutral"
          variant="ghost"
          size="sm"
          icon="lucide:list-plus"
          class="p-2"
          @click="openListModal"
        >
          Mes autres listes
        </UButton>
      </UTooltip>

      <UButton
        v-if="isAdmin"
        :to="`${ROUTES.adminWorks}/${work.slug}`"
        color="neutral"
        variant="link"
        size="xs"
        icon="lucide:clipboard-pen-line"
        class="text-warning xl:mx-auto"
      >
        Administrer
      </UButton>
    </div>
  </component>
</template>
