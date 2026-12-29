<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import type { Work } from '~/types/work';

const props = defineProps<{ work: Work }>();

const emit = defineEmits<{
  (e: 'rating-changed'): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();

const isRatingLoading = ref(false);

// A main work with several seasons is rated season by season: its user rating averages the season ratings
const isRatedBySeasons = computed(() => !props.work.parent_work && props.work.seasons?.length > 1);

// A main work with a single season is rated through that season, without leaving the main page
const ratedSlug = computed(() => {
  const [season] = props.work.seasons ?? [];
  const hasSingleSeason = !props.work.parent_work && season && props.work.seasons.length === 1;

  return hasSingleSeason ? season.slug : props.work.slug;
});

async function handleRatingChange(score: number) {
  if (!currentUser.value || isRatedBySeasons.value || isRatingLoading.value) return;

  isRatingLoading.value = true;

  try {
    await apiFetch<Work>(`/works/${ratedSlug.value}/rating`, {
      method: 'POST',
      body: { score }
    });

    trackEvent('work-rated', { workType: props.work.work_type });
    emit('rating-changed');
  } catch {
    toast.error('Impossible d’enregistrer la note');
  } finally {
    isRatingLoading.value = false;
  }
}
</script>

<template>
  <div class="flex flex-wrap items-start gap-x-10 gap-y-4">
    <div class="flex flex-col gap-1">
      <span class="text-xs font-bold tracking-wider whitespace-nowrap text-gray-300 uppercase">
        Note globale
      </span>

      <div class="text-warning flex items-center gap-1.5">
        <UIcon name="i-ph-star-fill" class="size-5 shrink-0" aria-hidden="true" />
        <span class="text-xl font-bold">
          {{ work.global_rating ? Number(work.global_rating).toFixed(1) : '? / 10' }}
        </span>
      </div>
    </div>

    <div class="flex w-full flex-col gap-1 md:w-fit">
      <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Ma note</span>

      <div class="flex min-h-7 flex-wrap items-center gap-2">
        <span v-if="currentUser && work.user_rating" class="text-warning text-xl font-bold">
          {{ Number(work.user_rating).toFixed(1) }}
        </span>
        <p v-else-if="!currentUser" class="text-sm">
          Connectez-vous pour ajouter ou voir votre note
        </p>
        <p v-if="currentUser && isRatedBySeasons" class="text-sm text-gray-300">
          {{
            work.user_rating
              ? 'Moyenne de vos notes de saisons'
              : 'Notez chaque saison depuis sa page'
          }}
        </p>
        <ClientOnly v-else>
          <StarRating
            v-if="currentUser"
            label="Ma note"
            :length="10"
            :step="0.5"
            :disabled="isRatingLoading"
            :model-value="Number(work.user_rating ?? 0)"
            @update:model-value="handleRatingChange"
          />
        </ClientOnly>
      </div>
    </div>
  </div>
</template>
