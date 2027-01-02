<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';
import {
  externalSourceByWorkType,
  externalSourceLabels,
  workTypeLabels,
  type ExternalWork,
  type WorkType
} from '~/types/work';

const props = defineProps<{ workType: WorkType; initialQuery?: string }>();

const emit = defineEmits<{ select: [work: ExternalWork] }>();

const MIN_QUERY_LENGTH = 2;
const DEBOUNCE_DELAY = 400;

const apiFetch = useApiFetchRaw();

const query = ref('');
const results = ref<ExternalWork[]>([]);
const isLoading = ref(false);
const errorMessage = ref('');

let debounceTimeout: ReturnType<typeof setTimeout> | null = null;
let abortController: AbortController | null = null;

const sourceLabel = computed(() => externalSourceLabels[externalSourceByWorkType[props.workType]]);
const trimmedQuery = computed(() => query.value.trim());
const hasSearched = computed(() => trimmedQuery.value.length >= MIN_QUERY_LENGTH);

function resultYear(result: ExternalWork): string {
  return String(result.release_date?.slice(0, 4) ?? result.release_year ?? '');
}

async function search(term: string, workType: WorkType) {
  abortController?.abort();
  abortController = new AbortController();
  const { signal } = abortController;
  isLoading.value = true;
  errorMessage.value = '';

  try {
    const data = await apiFetch<{ results: ExternalWork[] }>('/external_works', {
      query: { query: term, work_type: workType },
      signal
    });
    results.value = data.results;
  } catch {
    // An aborted request has been replaced by a newer one
    if (signal.aborted) return;

    results.value = [];
    errorMessage.value = `La recherche sur ${sourceLabel.value} est indisponible.`;
  } finally {
    if (!signal.aborted) isLoading.value = false;
  }
}

watch([trimmedQuery, () => props.workType], ([term, workType]) => {
  if (debounceTimeout) clearTimeout(debounceTimeout);
  abortController?.abort();
  results.value = [];

  if (term.length < MIN_QUERY_LENGTH) {
    results.value = [];
    isLoading.value = false;
    errorMessage.value = '';
    return;
  }

  isLoading.value = true;
  debounceTimeout = setTimeout(() => search(term, workType), DEBOUNCE_DELAY);
});

// Set on the client only so that the search is not requested during the server-side rendering, and updated
// when the page is reused from a link to itself (e.g. from the search bar)
onMounted(() => {
  watch(
    () => props.initialQuery,
    (value) => {
      if (value) query.value = value;
    },
    { immediate: true }
  );
});

onBeforeUnmount(() => {
  if (debounceTimeout) clearTimeout(debounceTimeout);
  abortController?.abort();
});

function selectResult(result: ExternalWork) {
  emit('select', result);
  query.value = '';
}
</script>

<template>
  <div class="flex flex-col gap-3">
    <UInput
      v-model="query"
      icon="lucide:search"
      :loading="isLoading"
      :ui="{ base: 'pl-10!' }"
      :placeholder="`Rechercher un titre sur ${sourceLabel}...`"
      class="w-full"
    >
      <template v-if="query.length" #trailing>
        <UIcon
          v-if="isLoading"
          name="lucide:loader-circle"
          class="size-4 animate-spin text-gray-400"
        />
        <UButton
          color="neutral"
          variant="link"
          size="sm"
          icon="i-lucide-circle-x"
          aria-label="Effacer la recherche"
          @click="query = ''"
        />
      </template>
    </UInput>

    <p v-if="errorMessage" class="text-error text-sm">{{ errorMessage }}</p>

    <p v-else-if="hasSearched && !isLoading && results.length === 0" class="text-sm text-gray-300">
      Aucun résultat sur {{ sourceLabel }}.
    </p>

    <ul v-if="results.length" class="border-border divide-border divide-y rounded-lg border">
      <li
        v-for="result in results"
        :key="`${result.source}-${result.tmdb_id ?? result.anilist_id}`"
      >
        <div class="flex items-center gap-3 p-2">
          <img
            v-if="result.poster"
            :src="result.poster"
            :alt="result.title"
            loading="lazy"
            class="h-16 w-11 shrink-0 rounded object-cover"
          />
          <div v-else class="bg-surface-dark h-16 w-11 shrink-0 rounded" />

          <div class="min-w-0 grow">
            <p class="flex items-center gap-2">
              <span class="truncate font-medium text-gray-100">{{ result.title }}</span>
              <UBadge
                v-if="result.source === 'anilist'"
                :label="workTypeLabels[result.work_type]"
                variant="subtle"
                size="sm"
                class="shrink-0"
              />
              <UBadge
                v-if="result.excluded"
                label="Exclue des imports"
                color="error"
                variant="subtle"
                size="sm"
                class="shrink-0"
              />
            </p>
            <p class="truncate text-sm text-gray-300">
              {{ [resultYear(result), result.alternative_titles[0]].filter(Boolean).join(' · ') }}
            </p>
          </div>

          <UButton
            v-if="result.existing_work_slug"
            :to="`${ROUTES.adminWorks}/${result.existing_work_slug}`"
            variant="ghost"
            size="sm"
            icon="lucide:external-link"
          >
            Déjà présente
          </UButton>
          <UButton v-else size="sm" variant="soft" @click="selectResult(result)">
            Pré-remplir
          </UButton>
        </div>
      </li>
    </ul>
  </div>
</template>
