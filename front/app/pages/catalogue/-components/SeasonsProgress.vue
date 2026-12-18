<script lang="ts" setup>
import { progressUnitByWorkType, progressUnitLabels, type Work } from '~/types/work';

// Read-only progression of a main work with seasons: it is entered season by season
const props = defineProps<{ work: Work }>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const unit = computed(() => progressUnitByWorkType[props.work.work_type]);
const unitLabels = computed(() => (unit.value ? progressUnitLabels[unit.value] : null));
const progress = computed(() => props.work.user_progress ?? null);
</script>

<template>
  <div v-if="unit && unitLabels" class="flex w-full flex-col items-start gap-2">
    <span class="text-xs font-bold tracking-wider text-gray-300 uppercase">Ma progression</span>

    <p v-if="!currentUser" class="text-sm">Connectez-vous pour suivre votre progression</p>

    <p v-else-if="!progress" class="text-sm text-gray-300">
      Suivez votre progression saison par saison, depuis la page de chaque saison.
    </p>

    <template v-else>
      <p class="text-sm">
        {{ progress.current_unit }}{{ progress.total ? ` / ${progress.total}` : '' }}
        {{ unitLabels.plural }} vus
      </p>

      <div v-if="progress.percentage !== null" class="flex w-full items-center gap-3">
        <UProgress :model-value="progress.percentage" :max="100" size="sm" class="flex-1" />
        <span class="text-sm font-bold">{{ progress.percentage }} %</span>
      </div>

      <span
        v-if="progress.seasons_count"
        class="flex items-center gap-1 text-sm text-gray-300"
        :class="{ 'text-success': progress.completed_seasons === progress.seasons_count }"
      >
        <UIcon
          v-if="progress.completed_seasons === progress.seasons_count"
          name="lucide:circle-check"
          class="size-4"
          aria-hidden="true"
        />
        {{ progress.completed_seasons }} saison{{
          (progress.completed_seasons ?? 0) > 1 ? 's' : ''
        }}
        terminée{{ (progress.completed_seasons ?? 0) > 1 ? 's' : '' }} sur
        {{ progress.seasons_count }}
      </span>
    </template>
  </div>
</template>
