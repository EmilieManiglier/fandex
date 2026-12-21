<script lang="ts" setup>
import type { DropdownMenuItem } from '@nuxt/ui';
import { toast } from '@yusufceng1z/ding-vue';
import { ROUTES } from '~/constants/routeNames';
import type { FranchiseWork } from '~/types/franchise';
import { TO_WATCH_SLUG, WATCHED_SLUG } from '~/types/list';
import { progressUnitByWorkType, workTypeLabels, type Work } from '~/types/work';

const {
  work,
  fixedSize = false,
  fluid = false,
  actions = null,
  listSlug = null
} = defineProps<{
  work: Work | FranchiseWork;
  fixedSize?: boolean;
  // Fills its grid cell, with the poster keeping its ratio
  fluid?: boolean;
  // Groups of actions following the favorite in the menu of the poster, "Ajouter à une liste" by default
  // (e.g. a list page offers to move, copy or remove the work instead)
  actions?: DropdownMenuItem[][] | null;
  // Slug of the list displaying the card: its own status badge ("Vu" in the "Vu" list) would repeat on every card
  listSlug?: string | null;
}>();

const articleClass = computed(() => {
  if (fluid) return 'w-full';
  return fixedSize ? 'w-35 md:w-48 lg:w-52' : 'h-auto w-auto';
});

const posterClass = computed(() => {
  if (fluid) return 'aspect-2/3 w-full';
  return fixedSize ? 'h-50 w-35 md:h-64 md:w-48 lg:h-80 lg:w-52' : 'h-64 lg:h-72 xl:h-86';
});

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { isInFavorites, toggleFavorite } = useFavorites();

const { openAddToList } = useAddToListModal();

// Favorites hold main works only: a season card only offers its list actions
const isSeason = computed(() => 'parent_work_id' in work && !!work.parent_work_id);

const isRead = computed(() => progressUnitByWorkType[work.work_type] === 'chapter');

// Next season of a main work the user started, e.g. "Saison 2 à voir"
const nextSeasonLabel = computed(() => {
  const nextSeason = 'next_season' in work ? work.next_season : null;
  if (!nextSeason) return null;
  if (nextSeason.status === 'watching') return `Saison ${nextSeason.season_number} en cours`;

  return `Saison ${nextSeason.season_number} ${isRead.value ? 'à lire' : 'à voir'}`;
});

const isWatched = computed(() => listSlug !== WATCHED_SLUG && 'watched' in work && !!work.watched);
const isToWatch = computed(
  () => listSlug !== TO_WATCH_SLUG && 'to_watch' in work && !!work.to_watch
);

const isFavoriteLoading = ref(false);
const isFavorite = computed(() => isInFavorites(work.slug));

const defaultActions: DropdownMenuItem[][] = [
  [
    {
      label: 'Ajouter à une liste…',
      icon: 'lucide:bookmark-plus',
      onSelect: () => openAddToList(work)
    }
  ]
];

// The favorite stays the first action, the other ones follow by group (destructive ones last)
const menuItems = computed<DropdownMenuItem[][]>(() => [
  ...(isSeason.value
    ? []
    : [
        [
          {
            label: isFavorite.value ? 'Retirer des favoris' : 'Ajouter aux favoris',
            icon: isFavorite.value ? 'ic:round-favorite' : 'lucide:heart',
            onSelect: handleFavoriteClick
          }
        ]
      ]),
  ...(actions ?? defaultActions)
]);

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
          <!-- Signed out: the heart invites to sign in, the actions menu is for signed in users -->
          <UTooltip
            v-if="!currentUser && !isSeason"
            text="Connectez-vous pour ajouter ce contenu dans vos favoris"
            :delay-duration="0"
            :content="{
              align: 'center',
              side: 'top',
              sideOffset: 8
            }"
          >
            <UButton
              class="absolute top-2 right-2 z-30 h-8 w-8 shrink-0 rounded-full"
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

          <WorkPoster
            :src="work.poster"
            :alt="work.title"
            loading="lazy"
            width="300"
            height="450"
            class="h-full w-full object-cover transition-transform duration-500 group-hover:scale-110"
          />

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

        <div
          v-if="work.global_rating || isWatched || isToWatch || nextSeasonLabel"
          class="mb-1 flex flex-wrap items-center justify-between gap-x-2 gap-y-1"
        >
          <div v-if="work.global_rating" class="flex items-center gap-1">
            <UIcon name="i-ph-star-fill" class="text-warning h-3 w-3 shrink-0" />
            <span class="text-warning text-xs">{{ work.global_rating }}</span>
          </div>
          <UBadge v-if="isWatched" color="success" variant="subtle" size="sm" icon="lucide:eye">
            {{ isRead ? 'Lu' : 'Vu' }}
          </UBadge>
          <UBadge v-if="isToWatch" color="info" variant="subtle" size="sm" icon="lucide:bookmark">
            {{ isRead ? 'À lire' : 'À voir' }}
          </UBadge>
          <UBadge
            v-if="nextSeasonLabel"
            color="primary"
            variant="subtle"
            size="sm"
            icon="lucide:clapperboard"
          >
            {{ nextSeasonLabel }}
          </UBadge>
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

      <div v-if="currentUser" class="absolute top-2 right-2 z-30 flex items-center gap-1.5">
        <span
          v-if="isFavorite && !isSeason"
          role="img"
          aria-label="En favori"
          title="En favori"
          class="bg-primary-strong flex size-8 items-center justify-center rounded-full border border-white/20"
        >
          <UIcon name="ic:round-favorite" class="size-4 text-white" />
        </span>

        <UDropdownMenu :items="menuItems" :content="{ align: 'end' }">
          <UButton
            color="neutral"
            variant="ghost"
            icon="lucide:ellipsis-vertical"
            :loading="isFavoriteLoading"
            class="size-10 justify-center rounded-full border border-white/20 bg-black/60 p-0 text-white backdrop-blur-sm hover:bg-black/80 lg:size-9"
            :aria-label="`Actions pour ${work.title}`"
          />
        </UDropdownMenu>
      </div>
    </article>
  </div>
</template>
