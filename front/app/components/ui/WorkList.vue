<script setup lang="ts">
import { workTypeLabels, workTypes, type PaginatedWorks, type WorkType } from '~/types/work';

const props = defineProps<{ workType: WorkType }>();

useSeoMeta({
  title: `Fandex - Explorez notre collection de ${workTypeLabels[props.workType]}`,
  ogTitle: `Fandex - Explorez notre collection de ${workTypeLabels[props.workType]}`,
  description: `Découvrez une vaste collection de ${workTypeLabels[props.workType]} sur Fandex. Suivez, notez et partagez vos avis sur vos ${workTypeLabels[props.workType]} préférés.`,
  ogDescription: `Découvrez une vaste collection de ${workTypeLabels[props.workType]} sur Fandex. Suivez, notez et partagez vos avis sur vos ${workTypeLabels[props.workType]} préférés.`
});

const route = useRoute();
const router = useRouter();

const searchTerm = ref((route.query.search as string) || '');
const debouncedSearch = ref(searchTerm.value);
let searchTimeout: ReturnType<typeof setTimeout> | null = null;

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
    work_type: props.workType,
    latest: true,
    page: currentPage,
    search: debouncedSearch
  },
  watch: [currentPage, debouncedSearch]
});
</script>

<template>
  <section class="p-6 max-w-5xl mx-auto lg:py-12 xl:px-0">
    <h1 class="title-xl">{{ workTypeLabels[workType] }}s</h1>
    <h2 class="title-md font-normal text-(--color-description)/80">
      Explorez notre collection {{ workType === workTypes.ANIME ? "d'" : 'de' }}
      <span class="lowercase">{{ workTypeLabels[workType] }}s</span>
    </h2>

    <UForm class="mt-8">
      <UInput
        v-model="searchTerm"
        :placeholder="`Rechercher ${workType === workTypes.SERIE ? 'une' : 'un'} ${workTypeLabels[workType]} par titre...`"
        trailing-icon="ic:baseline-search"
        class="w-full max-w-xl"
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
    </UForm>

    <div class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-4 md:gap-6 my-8">
      <WorkCard v-for="work in worksData?.works" :key="work.slug" :work="work" />
    </div>

    <UPagination
      v-if="worksData?.meta && worksData.meta.count > worksData.meta.limit"
      v-model:page="currentPage"
      :items-per-page="20"
      :total="worksData.meta.count"
      show-edges
      class="flex-center-center mb-6"
    />
  </section>
</template>
