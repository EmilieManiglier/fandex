<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import type { Work } from '~/types/work';

const props = defineProps<{ work: Work; personal?: boolean }>();

const emit = defineEmits<{
  (e: 'rating-changed'): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();

const isRatingLoading = ref(false);
const isPickerOpen = ref(false);

// A main work with several seasons is rated season by season: its user rating averages the season ratings
const isRatedBySeasons = computed(() => !props.work.parent_work && props.work.seasons?.length > 1);

// A main work with a single season is rated through that season, without leaving the main page
const ratedSlug = computed(() => {
  const [season] = props.work.seasons ?? [];
  const hasSingleSeason = !props.work.parent_work && season && props.work.seasons.length === 1;

  return hasSingleSeason ? season.slug : props.work.slug;
});

const formatScore = (score: number | null | undefined) =>
  score
    ? Number(score).toLocaleString('fr-FR', { minimumFractionDigits: 1, maximumFractionDigits: 1 })
    : null;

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
    isPickerOpen.value = false;
  } catch {
    toast.error('Impossible d’enregistrer la note');
  } finally {
    isRatingLoading.value = false;
  }
}
</script>

<template>
  <div v-if="personal">
    <p class="flex justify-between gap-3 text-sm font-semibold">
      <span>Ma note</span>
      <span class="text-warning">
        {{ work.user_rating ? `${formatScore(work.user_rating)} / 10` : 'Pas encore noté' }}
      </span>
    </p>
    <p v-if="isRatedBySeasons" class="mt-1.5 text-sm text-gray-300">
      {{
        work.user_rating ? 'Moyenne de vos notes de saisons' : 'Notez chaque saison depuis sa page'
      }}
    </p>
    <ClientOnly v-else>
      <StarRating
        class="mt-1.5"
        label="Ma note"
        :length="10"
        :step="0.5"
        :disabled="isRatingLoading"
        :model-value="Number(work.user_rating ?? 0)"
        @update:model-value="handleRatingChange"
      />
    </ClientOnly>
  </div>

  <div v-else class="flex items-stretch gap-6">
    <div class="shrink-0">
      <span class="text-sm whitespace-nowrap text-gray-300">Note globale</span>
      <p class="flex h-9 items-baseline gap-1">
        <span class="text-warning text-3xl leading-9 font-bold">
          {{ formatScore(work.global_rating) ?? '?' }}
        </span>
        <span class="text-sm text-gray-300">/10</span>
      </p>
    </div>

    <div class="min-w-0">
      <span class="text-sm text-gray-300">Ma note</span>

      <p v-if="!currentUser" class="min-h-9 py-2 text-sm">
        <LoginLink /> pour ajouter ou voir votre note
      </p>

      <div v-else-if="isRatedBySeasons" class="flex min-h-9 flex-wrap items-center gap-x-3">
        <span v-if="work.user_rating" class="text-warning text-3xl leading-9 font-bold">
          {{ formatScore(work.user_rating) }}
        </span>
        <span class="text-sm text-gray-300">
          {{
            work.user_rating
              ? 'Moyenne de vos notes de saisons'
              : 'Notez chaque saison depuis sa page'
          }}
        </span>
      </div>

      <UPopover v-else v-model:open="isPickerOpen" :content="{ align: 'start', sideOffset: 8 }">
        <button
          type="button"
          class="text-warning flex h-9 cursor-pointer items-center gap-2 rounded-md"
          :aria-label="
            work.user_rating
              ? `Modifier ma note (${formatScore(work.user_rating)} sur 10)`
              : 'Noter cette œuvre'
          "
        >
          <span
            class="leading-9 font-bold"
            :class="work.user_rating ? 'text-3xl' : 'text-base'"
            aria-hidden="true"
          >
            {{ formatScore(work.user_rating) ?? 'Noter' }}
          </span>
          <UIcon name="lucide:pencil" class="size-4 shrink-0" aria-hidden="true" />
        </button>

        <template #content>
          <div class="p-3">
            <ClientOnly>
              <StarRating
                label="Ma note"
                :length="10"
                :step="0.5"
                :disabled="isRatingLoading"
                :model-value="Number(work.user_rating ?? 0)"
                @update:model-value="handleRatingChange"
              />
            </ClientOnly>
          </div>
        </template>
      </UPopover>
    </div>
  </div>
</template>
