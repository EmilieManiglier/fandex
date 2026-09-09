<script lang="ts" setup>
import type { Work } from '~/types/work';

const props = defineProps<{ work: Work }>();

const emit = defineEmits<{
  (e: 'rating-changed', updatedWork: Work): void;
}>();

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const apiFetch = useApiFetchRaw();
const toast = useToast();

const isRatingLoading = ref(false);

async function handleRatingChange(score: number) {
  if (!currentUser.value || !props.work || isRatingLoading.value) return;

  isRatingLoading.value = true;

  try {
    const updatedWork = await apiFetch<Work>(`/works/${props.work.slug}/rating`, {
      method: 'POST',
      body: { score }
    });

    emit('rating-changed', updatedWork);
  } catch {
    toast.add({ title: 'Impossible d’enregistrer la note', color: 'error' });
  } finally {
    isRatingLoading.value = false;
  }
}
</script>

<template>
  <section class="my-8 border-t border-b border-(--color-border) py-8">
    <h2 class="mb-4 text-xl font-bold">Note</h2>
    <div class="flex flex-col gap-8 sm:flex-row">
      <div class="flex min-w-24 items-center gap-4">
        <div class="text-primary flex items-baseline gap-1 font-bold">
          <span class="text-4xl">
            {{ work.global_rating ? Number(work.global_rating).toFixed(1) : '?' }}
          </span>
          <span class="text-xl">/ 10</span>
        </div>

        <div>
          <ClientOnly>
            <UInputRating
              readonly
              color="warning"
              empty-icon="i-ph-star"
              icon="i-ph-star-fill"
              :model-value="Number(work.global_rating ?? 0)"
              :length="10"
              :step="0.5"
            />
          </ClientOnly>
          <p class="mt-1 text-xs">Note moyenne Fandex</p>
        </div>
      </div>

      <div class="flex items-center gap-4 md:border-l md:border-(--color-border) md:pl-8">
        <div class="text-primary flex min-w-24 items-baseline gap-1 font-bold">
          <span class="text-4xl">
            {{ work.user_rating ? Number(work.user_rating).toFixed(1) : '?' }}
          </span>
          <span class="text-xl">/ 10</span>
        </div>

        <div>
          <ClientOnly>
            <UInputRating
              v-if="currentUser"
              color="warning"
              empty-icon="i-ph-star"
              icon="i-ph-star-fill"
              hoverable
              :length="10"
              :step="0.5"
              :disabled="isRatingLoading"
              :model-value="Number(work.user_rating ?? 0)"
              @update:model-value="handleRatingChange"
            />
          </ClientOnly>
          <p v-if="currentUser" class="mt-1 text-xs">Ma note</p>
          <p v-else class="text-sm">Connectez-vous pour ajouter ou voir votre note</p>
        </div>
      </div>
    </div>
  </section>
</template>
