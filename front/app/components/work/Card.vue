<script lang="ts" setup>
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';
import type { FranchiseWork } from '~/types/franchise';
import { workTypeLabels, type Work } from '~/types/work';

const {
  work,
  fixedSize = false,
  fluid = false
} = defineProps<{
  work: Work | FranchiseWork;
  fixedSize?: boolean;
  // Fills its grid cell, up to the width of a fixed size card, with the poster keeping its ratio
  fluid?: boolean;
}>();

const articleClass = computed(() => {
  if (fluid) return 'w-full max-w-52';
  return fixedSize ? 'w-35 md:w-48 lg:w-52' : 'h-auto w-auto';
});

const posterClass = computed(() => {
  if (fluid) return 'aspect-2/3 w-full';
  return fixedSize ? 'h-50 w-35 md:h-64 md:w-48 lg:h-80 lg:w-52' : 'h-64 lg:h-72 xl:h-86';
});

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { isInFavorites, toggleFavorite } = useFavorites();

const isFavoriteLoading = ref(false);
const isFavorite = computed(() => isInFavorites(work.slug));

async function handleFavoriteClick() {
  if (!currentUser.value) return;

  isFavoriteLoading.value = true;

  try {
    const success = await toggleFavorite(work.slug);
    if (success) {
      toast.success('Favoris mis à jour', {
        description: `${work.title} a été ${isFavorite.value ? 'ajouté à' : 'retiré de'} vos favoris.`,
        image: work.poster ?? undefined
      });
    }
  } finally {
    isFavoriteLoading.value = false;
  }
}
</script>

<template>
  <div>
    <article class="group relative" :class="articleClass">
      <NuxtLink :to="`${ROUTES.catalogue}/${work.slug}`" class="outline-none">
        <div
          class="focus-within:border-primary border-border relative overflow-hidden rounded-lg border"
          :class="posterClass"
        >
          <UTooltip
            text="Connectez-vous pour ajouter ce contenu dans vos favoris"
            :delay-duration="0"
            :content="{
              align: 'center',
              side: 'top',
              sideOffset: 8
            }"
            :disabled="!!currentUser"
          >
            <UButton
              class="absolute top-2 right-2 z-30 h-8 w-8 shrink-0 rounded-full opacity-0 group-hover:opacity-100 focus-visible:opacity-100"
              :icon="isFavorite ? 'ic:round-favorite' : 'lucide:heart'"
              :loading="isFavoriteLoading"
              :variant="isFavorite ? 'solid' : 'outline'"
              @click.stop.prevent="handleFavoriteClick"
            >
              <span class="sr-only">
                {{ isFavorite ? 'Retirer des favoris' : 'Ajouter aux favoris' }}
              </span>
            </UButton>
          </UTooltip>

          <UBadge
            v-if="work.work_type"
            class="absolute top-2 left-2 z-30"
            :color="workTypeColor(work.work_type)"
          >
            {{ workTypeLabels[work.work_type] }}
          </UBadge>

          <NuxtImg
            v-if="work.poster"
            :src="work.poster"
            :alt="work.title"
            loading="lazy"
            width="300"
            height="450"
            class="h-full w-full object-cover transition-transform duration-500 group-hover:scale-110"
          />

          <WorkPosterFallback v-else />

          <div
            v-if="work.genres?.length || work.synopsis"
            class="absolute bottom-0 left-0 z-10 flex h-26 w-full flex-col justify-end bg-linear-to-t from-black via-black/75 to-transparent p-2 opacity-0 transition-opacity duration-500 group-hover:opacity-100"
          >
            <UBadge v-if="work.genres?.length" class="mb-2 w-fit rounded-full text-[0.6rem]">
              {{ work.genres?.[0]?.name }}
            </UBadge>

            <SanitizedHtml
              v-if="work.synopsis"
              :content="work.synopsis"
              class="line-clamp-3 text-xs text-white"
            />
          </div>
        </div>

        <p class="mt-2 mb-1 line-clamp-3 text-sm font-semibold">{{ work.title }}</p>

        <div v-if="work.global_rating" class="flex items-center gap-1">
          <UIcon name="i-ph-star-fill" class="text-warning h-3 w-3 shrink-0" />
          <span class="text-warning text-xs">{{ work.global_rating }}</span>
        </div>

        <p class="flex flex-wrap items-center gap-1 text-xs text-gray-400">
          <NuxtTime
            v-if="work.release_date"
            :datetime="work.release_date"
            year="numeric"
            class="block text-xs"
          />
          <span v-else-if="work.release_year" class="text-xs">{{ work.release_year }}</span>
          <UIcon
            v-if="
              (work.release_date || work.release_year) &&
              getLanguageName(work.original_language ?? '')
            "
            name="ci:dot-01-xs"
          />
          <span class="capitalize">{{ getLanguageName(work.original_language ?? '') }}</span>
        </p>
      </NuxtLink>
    </article>
    <slot name="action-bottom" />
  </div>
</template>
