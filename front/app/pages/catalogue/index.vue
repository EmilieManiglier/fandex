<script setup lang="ts">
import { workTypeLabelPlurals, workTypes, type PaginatedWorks, type WorkType } from '~/types/work';

const props = defineProps<{ workType?: WorkType; onSearchPage?: boolean }>();

useSeoMeta({
  title: 'Fandex - Explorez notre collection complète de films, séries, animés et mangas.',
  ogTitle: 'Fandex - Explorez notre collection complète de films, séries, animés et mangas.',
  description:
    'Découvrez une vaste collection de tous genres sur Fandex. Suivez, notez et partagez vos avis sur vos œuvres préférées.',
  ogDescription:
    'Découvrez une vaste collection de tous genres sur Fandex. Suivez, notez et partagez vos avis sur vos œuvres préférées.'
});

const route = useRoute();
const router = useRouter();
const { $viewport } = useNuxtApp();
const isMobile = computed(() => $viewport.isLessThan('tablet'));

const workTypeOptions = computed(() => ({
  all: 'Toutes les œuvres',
  ...workTypeLabelPlurals
}));
const filterGenres = computed(() => route.query.genres ?? []);
const filterCountries = computed(() => route.query.countries ?? []);
const filterStatus = computed(() => (route.query.status as string) || undefined);
const filterRating = computed(() => (route.query.rating as string) || undefined);
const filterUserRating = computed(() => (route.query.user_rating as string) || undefined);

const validWorkTypes = Object.values(workTypes);
const initialWorkType = route.query.work_type as string | undefined;
const selectedType = ref<WorkType | 'all'>(
  initialWorkType && validWorkTypes.includes(initialWorkType as WorkType)
    ? (initialWorkType as WorkType)
    : 'all'
);
const filterWorkType = computed(() =>
  selectedType.value === 'all' ? undefined : selectedType.value
);
const searchTerm = ref((route.query.search as string) || '');
const debouncedSearch = ref(searchTerm.value);
let searchTimeout: ReturnType<typeof setTimeout> | null = null;

watch(selectedType, (value) => {
  currentPage.value = 1;
  router.push({
    query: {
      ...route.query,
      work_type: value === 'all' ? undefined : value,
      page: undefined
    }
  });
});

// Sync selectedType when route.query.work_type changes externally (e.g., from breadcrumb navigation)
watch(
  () => route.query.work_type,
  (newWorkType) => {
    const value = newWorkType as string | undefined;
    const nextType =
      value && validWorkTypes.includes(value as WorkType) ? (value as WorkType) : 'all';
    if (nextType !== selectedType.value) {
      selectedType.value = nextType;
    }
  }
);

// Sync searchTerm when route.query.search changes externally (e.g., from Header search)
watch(
  () => route.query.search,
  (newSearch) => {
    const value = (newSearch as string) || '';
    if (value !== searchTerm.value) {
      searchTerm.value = value;
      debouncedSearch.value = value;
    }
  }
);

watch(searchTerm, (value) => {
  if (searchTimeout) clearTimeout(searchTimeout);
  searchTimeout = setTimeout(() => {
    debouncedSearch.value = value;
    currentPage.value = 1;
  }, 300);
});

const currentPage = computed({
  get: () => Number(route.query.page) || 1,
  set: (value) => {
    router.push({
      query: {
        ...route.query,
        page: value > 1 ? value : undefined,
        search: debouncedSearch.value || undefined
      }
    });
  }
});

watch(debouncedSearch, (value) => {
  router.push({
    query: {
      ...route.query,
      search: value || undefined,
      page: undefined
    }
  });
});

const { data: worksData } = await useApiFetch<PaginatedWorks>('/works', {
  query: {
    work_type: filterWorkType,
    latest: true,
    page: currentPage,
    search: debouncedSearch,
    genres: filterGenres,
    countries: filterCountries,
    status: filterStatus,
    rating: filterRating,
    user_rating: filterUserRating
  },
  watch: [
    selectedType,
    currentPage,
    debouncedSearch,
    filterGenres,
    filterCountries,
    filterStatus,
    filterRating,
    filterUserRating
  ]
});
</script>

<template>
  <section class="xs:px-12 mx-auto max-w-7xl p-6 pt-32">
    <p class="text-secondary mb-3 text-sm font-bold text-pretty uppercase">
      Explorez votre univers
    </p>
    <div class="flex flex-col items-baseline justify-between gap-4 sm:flex-row">
      <h1 class="heading-1 font-bold">Toutes les œuvres</h1>

      <p class="text-sm text-gray-300">
        {{ worksData?.meta?.count ? worksData?.meta.count : 'Aucun' }}
        résultat{{ worksData?.meta?.count && worksData?.meta?.count > 1 ? 's' : '' }}
      </p>
    </div>

    <UForm
      class="bg-surface-elevated border-border mt-8 grid grid-cols-12 gap-6 rounded-lg border p-4"
    >
      <div class="col-span-12 flex flex-wrap gap-2">
        <UButton
          v-for="(label, workType) in workTypeOptions"
          :key="workType"
          :color="selectedType === workType ? 'primary' : 'neutral'"
          size="sm"
          :ui="{ base: 'text-sm!' }"
          @click="selectedType = workType"
        >
          {{ label }}
        </UButton>
      </div>

      <UFormField label="Rechercher" class="col-span-12 w-full">
        <UInput
          v-model="searchTerm"
          :placeholder="'Rechercher un titre ou un contenu...'"
          icon="lucide:search"
          class="w-full"
          :ui="{ base: 'pl-10!' }"
        >
          <template v-if="searchTerm?.length" #trailing>
            <UButton
              color="neutral"
              variant="link"
              size="sm"
              icon="i-lucide-circle-x"
              aria-label="Effacer la recherche"
              @click="searchTerm = ''"
            />
          </template>
        </UInput>
      </UFormField>

      <WorkFilters class="col-span-12" />
    </UForm>

    <p
      v-if="worksData && worksData.works.length === 0"
      class="text-pretty-center mt-12 text-gray-300"
    >
      Aucun résultat trouvé, essayez d'ajuster vos filtres ou votre recherche.
    </p>

    <div
      v-else-if="worksData"
      class="my-12 grid grid-cols-2 gap-4 sm:grid-cols-3 sm:gap-6 md:grid-cols-4 lg:grid-cols-5"
    >
      <TransitionGroup name="work-list" tag="div" class="contents">
        <WorkCard v-for="work in worksData.works" :key="work.slug" :work="work" />
      </TransitionGroup>
    </div>

    <UPagination
      v-if="worksData && worksData.meta && worksData.meta.count > worksData.meta.limit"
      v-model:page="currentPage"
      :items-per-page="20"
      :total="worksData.meta.count"
      :sibling-count="isMobile ? 1 : 2"
      :show-edges="!isMobile"
      class="flex-center-center mb-6"
    />
  </section>
</template>

<style scoped>
.work-list-enter-active {
  transition: all 0.3s ease;
}

.work-list-enter-from {
  opacity: 0;
  transform: translateY(20px) scale(0.95);
}

.work-list-enter-to {
  opacity: 1;
  transform: translateY(0) scale(1);
}

.work-list-move {
  transition: none;
}
</style>
