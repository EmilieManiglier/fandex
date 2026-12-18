<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames.ts';
import { progressUnitByWorkType, type Work } from '~/types/work';

import Progress from './Progress.vue';
import SeasonsProgress from './SeasonsProgress.vue';
import AddToListModal from './AddToListModal.vue';

// Everything the user does on a work: progression, favorites, lists and administration
const props = defineProps<{ work: Work }>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const isAdmin = computed(() => currentUser.value?.admin ?? false);

const { isInFavorites, toggleFavorite } = useFavorites();

const isFavoriteLoading = ref(false);
const isFavorite = computed(() => isInFavorites(props.work.slug));
const showListModal = ref(false);

// A season page also lists its sibling seasons: only a main work is tracked season by season
const isTrackedBySeasons = computed(
  () => !props.work.parent_work && props.work.seasons?.length > 0
);

// Movies have no progression: the actions are then the only content of the panel
const hasProgress = computed(() => !!progressUnitByWorkType[props.work.work_type]);

const tooltipContent = { align: 'center', side: 'top', sideOffset: 8 } as const;

function openListModal() {
  if (!currentUser.value) return;

  showListModal.value = true;
}

async function handleFavoriteClick() {
  if (!currentUser.value || isFavoriteLoading.value) return;

  isFavoriteLoading.value = true;

  const success = await toggleFavorite(props.work.slug);
  if (success) {
    toast.success('Favoris mis à jour', {
      description: `${props.work.title} a été ${isFavorite.value ? 'ajouté à' : 'retiré de'} vos favoris.`,
      image: props.work.poster ?? undefined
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
    <template v-if="hasProgress">
      <h2 id="work-tracking-title" class="text-lg font-bold">Mon suivi</h2>
      <SeasonsProgress v-if="isTrackedBySeasons" :work="work" />
      <Progress v-else :work="work" />
    </template>

    <div class="flex flex-wrap gap-4" :class="{ 'border-border border-t pt-5': hasProgress }">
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
          class="w-full! lg:w-fit! xl:w-full!"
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
          class="w-full! lg:w-fit! xl:w-full!"
          color="neutral"
          icon="lucide:bookmark-plus"
          @click="openListModal"
        >
          Ajouter à une liste
        </UButton>
      </UTooltip>

      <UButton
        v-if="isAdmin"
        :to="`${ROUTES.adminWorks}/${work.slug}`"
        color="neutral"
        variant="ghost"
        icon="lucide:clipboard-pen-line"
        class="w-full! lg:w-fit! xl:w-full!"
      >
        Administrer
      </UButton>
    </div>

    <AddToListModal v-if="currentUser" v-model:open="showListModal" :work="work" />
  </aside>
</template>
