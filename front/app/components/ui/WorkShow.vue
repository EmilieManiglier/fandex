<script lang="ts" setup>
import type { BadgeProps } from '@nuxt/ui';
import { workTypeLabels, type Work } from '~/types/work';

const route = useRoute();

const slug = computed(() => route.params.slug as string);
const workStatus = computed(() => {
  if (!work.value?.status) return '';

  if (work.value.status === 'finished') return 'Terminé';
  if (work.value.status === 'ongoing') return 'En cours';
  if (work.value.status === 'cancelled') return 'Annulé';

  return '';
});
const statusBadgeColor = computed(() => {
  if (!work.value?.status) return 'primary';

  if (work.value.status === 'finished') return 'success';
  if (work.value.status === 'cancelled') return 'danger';

  return 'primary';
});

const { data: work } = await useApiFetch<Work>(`/works/${slug.value}`);
</script>

<template>
  <div v-if="!work" class="p-4 min-h-dvh text-lg space-y-4 flex-center-center flex-col">
    <div class="bg-(--color-description)/10 rounded-full w-20 h-20 flex-center-center">
      <UIcon
        name="streamline-freehand:server-error-404-not-found"
        class="size-10 text-(--color-description)"
      />
    </div>
    <p>Ce contenu n'existe pas</p>

    <NuxtLink to="/films" class="block text-primary hover:underline hover:underline-offset-4">
      Retour à la liste des films
    </NuxtLink>
  </div>

  <div v-if="work" class="min-h-screen">
    <div class="relative h-[50vh] min-h-100 overflow-hidden">
      <NuxtImg v-if="work.banner" :src="work.banner" alt="" class="w-full h-full object-cover" />
      <div class="hero-bg" />
    </div>

    <div class="container mx-auto px-4 -mt-48 relative z-10">
      <div class="flex flex-col md:flex-row gap-8">
        <div class="shrink-0">
          <div
            class="w-48 md:w-56 aspect-2/3 rounded-lg overflow-hidden shadow-2xl shadow-primary/10 border-2 border-(--color-surface-700)"
          >
            <NuxtImg
              v-if="work.poster"
              :src="work.poster"
              :alt="work.title"
              class="w-full h-full object-cover"
            />
          </div>
          <div class="mt-4 flex flex-col gap-4">
            <UButton icon="material-symbols:add-2-rounded" class="btn-primary">
              Ajouter à ma liste
            </UButton>
            <UButton class="rounded-full py-3.5 px-8 justify-center" variant="outline">
              Choisir un statut
            </UButton>
          </div>
        </div>

        <div class="flex-1 pt-4 md:pt-16">
          <div class="flex flex-wrap items-center gap-2 mb-2">
            <UBadge
              v-if="work.work_type && workTypeLabels[work.work_type]"
              class="rounded-full text-xs"
            >
              {{ workTypeLabels[work.work_type] }}
            </UBadge>

            <UBadge
              v-if="workStatus"
              class="rounded-full text-xs"
              :color="statusBadgeColor as BadgeProps['color']"
            >
              {{ workStatus }}
            </UBadge>
          </div>

          <h1 class="text-3xl md:text-4xl font-bold mb-1">
            {{ work.title }}
          </h1>

          <p class="text-(--color-description)/80 text-xs flex items-center flex-wrap gap-1 mb-4">
            <NuxtTime
              v-if="work.release_date"
              :datetime="work.release_date"
              year="numeric"
              class="text-xs block"
            />
            <UIcon v-if="getCountryName(work.original_language ?? '')" name="ci:dot-01-xs" />
            <span>{{ getCountryName(work.original_language ?? '') }}</span>
          </p>

          <div class="flex flex-wrap gap-1.5 mb-6">
            <UBadge
              v-for="genre in work.genres"
              :key="genre.slug"
              color="secondary"
              class="rounded-full text-white"
            >
              {{ genre.name }}
            </UBadge>
          </div>
          <p class="text-foreground/90 leading-relaxed max-w-3xl mb-8">
            {{ work.synopsis || 'Aucun synopsis disponible pour ce contenu.' }}
          </p>
        </div>
      </div>

      <section class="my-8 py-8 border-t border-b border-(--color-border)">
        <h2 class="font-display text-xl font-bold mb-4">Note</h2>
        <div class="flex flex-col sm:flex-row gap-8">
          <div class="flex items-center gap-4">
            <div class="text-4xl font-display font-bold text-primary">
              {{ work.global_rating ? work.global_rating.toFixed(1) : 'N/A' }}
            </div>

            <div>
              <div class="flex items-center gap-0.5">
                <UIcon name="line-md:star-filled" class="size-4 text-yellow-400" />
              </div>
              <p class="text-xs text-muted-foreground mt-1">Note moyenne Fandex</p>
            </div>
          </div>

          <div class="border-l border-border pl-8">
            <p class="text-sm text-muted-foreground mb-2">Ma note</p>
            <div class="flex items-center gap-0.5">
              <UIcon name="line-md:star-filled" class="size-4 text-yellow-400" />
            </div>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.hero-bg {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, hsla(0, 0%, 100%, 0.1) 0%, var(--color-background) 100%);
}
</style>
