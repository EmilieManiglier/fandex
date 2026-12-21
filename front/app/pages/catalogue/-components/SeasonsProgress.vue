<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import { progressUnitByWorkType, progressUnitLabels, type Work } from '~/types/work';

// Progression of a main work with seasons: it is entered season by season, or all seasons at once
const props = defineProps<{ work: Work }>();

const emit = defineEmits<{
  (e: 'progress-changed', work: Work): void;
}>();

const apiFetch = useApiFetchRaw();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const unit = computed(() => progressUnitByWorkType[props.work.work_type]);
const unitLabels = computed(() => (unit.value ? progressUnitLabels[unit.value] : null));
const progress = computed(() => props.work.user_progress ?? null);

// Counted by the API: seasons already aired, with a known number of episodes, not finished yet
const seasonsLeftCount = computed(() => props.work.user_seasons_left_count ?? 0);

const isConfirmOpen = ref(false);
const isCompleting = ref(false);

async function completeSeasons() {
  isCompleting.value = true;

  try {
    const work = await apiFetch<Work>(`/works/${props.work.slug}/progress/complete_seasons`, {
      method: 'POST'
    });
    toast.success('Saisons marquées comme vues', {
      description: `Toutes les saisons diffusées de ${work.title} ont été marquées comme vues.`,
      image: work.poster ?? undefined
    });
    emit('progress-changed', work);
  } catch {
    toast.error('Impossible de marquer les saisons comme vues');
  } finally {
    isCompleting.value = false;
  }
}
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

    <template v-if="currentUser && seasonsLeftCount > 0">
      <UButton
        size="xs"
        color="neutral"
        variant="ghost"
        icon="lucide:check-check"
        :loading="isCompleting"
        :disabled="isCompleting"
        @click="isConfirmOpen = true"
      >
        Marquer toutes les saisons comme vues
      </UButton>

      <ConfirmModal
        v-model:open="isConfirmOpen"
        title="Marquer toutes les saisons comme vues ?"
        :description="`Tous les épisodes des saisons déjà diffusées de ${work.title} seront marqués comme vus, et l’œuvre sera ajoutée à la liste « Vu ». Votre progression actuelle sur ces saisons sera remplacée.`"
        confirm-label="Tout marquer comme vu"
        confirm-color="primary"
        icon="lucide:check-check"
        @confirm="completeSeasons"
      />
    </template>
  </div>
</template>
