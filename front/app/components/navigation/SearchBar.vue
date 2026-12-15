<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';
import { workTypeLabels, type WorkSuggestion, type WorkSuggestions } from '~/types/work';
import type { HighlightPart } from '~/utils/searchNormalizer';

const { autofocus = false, showShortcutHint = false } = defineProps<{
  autofocus?: boolean;
  showShortcutHint?: boolean;
}>();
const emit = defineEmits<{ navigate: [] }>();

const MIN_SEARCH_LENGTH = 2;
const SUGGESTIONS_LIMIT = 10;
const DEBOUNCE_DELAY = 250;
const SKELETON_ROWS = 5;
const CACHE_MAX_ENTRIES = 50;
const CACHE_TTL = 5 * 60 * 1000;

const route = useRoute();
const router = useRouter();
const apiFetch = useApiFetchRaw();
const listboxId = useId();

const searchTerm = ref('');
const results = ref<WorkSuggestion[]>([]);
const totalCount = ref(0);
const isLoading = ref(false);
const hasError = ref(false);
const isOpen = ref(false);
const activeIndex = ref(-1);
const inputComponent = useTemplateRef('inputComponent');
const listbox = useTemplateRef('listbox');

let debounceTimeout: ReturnType<typeof setTimeout> | null = null;
let latestRequestId = 0;
let abortController: AbortController | null = null;
// Avoids requesting the API again when the user deletes characters or retypes a previous term
const suggestionsCache = new Map<string, { data: WorkSuggestions; expiresAt: number }>();

const trimmedTerm = computed(() => searchTerm.value.trim());
const canSearch = computed(() => trimmedTerm.value.length >= MIN_SEARCH_LENGTH);
const showDropdown = computed(() => isOpen.value && canSearch.value);
const hasMoreResults = computed(() => totalCount.value > results.value.length);
// Last option of the listbox: "see all results"
const seeAllIndex = computed(() => results.value.length);
// Options are not selectable while the skeleton is displayed
const optionsCount = computed(() =>
  isLoading.value ? 0 : results.value.length + (hasMoreResults.value ? 1 : 0)
);
const activeDescendant = computed(() =>
  showDropdown.value && activeIndex.value >= 0
    ? `${listboxId}-option-${activeIndex.value}`
    : undefined
);

function cacheKey(term: string): string {
  return term.toLowerCase();
}

function getCachedSuggestions(term: string): WorkSuggestions | null {
  const entry = suggestionsCache.get(cacheKey(term));

  if (!entry) return null;
  if (entry.expiresAt < Date.now()) {
    suggestionsCache.delete(cacheKey(term));
    return null;
  }

  return entry.data;
}

function cacheSuggestions(term: string, data: WorkSuggestions) {
  // Map keeps insertion order: drop the oldest entry when full
  if (suggestionsCache.size >= CACHE_MAX_ENTRIES) {
    const oldestKey = suggestionsCache.keys().next().value;
    if (oldestKey !== undefined) suggestionsCache.delete(oldestKey);
  }

  suggestionsCache.set(cacheKey(term), { data, expiresAt: Date.now() + CACHE_TTL });
}

function showSuggestions(data: WorkSuggestions) {
  results.value = data.works;
  totalCount.value = data.meta.count;
  activeIndex.value = -1;
  hasError.value = false;
  isLoading.value = false;
}

// Invalidates the request in flight (its response will be ignored) and aborts it
function cancelPendingRequest() {
  latestRequestId++;
  abortController?.abort();
  abortController = null;
}

async function fetchSuggestions(term: string) {
  cancelPendingRequest();
  const requestId = latestRequestId;
  isLoading.value = true;
  hasError.value = false;
  abortController = new AbortController();

  try {
    const data = await apiFetch<WorkSuggestions>('/works/suggestions', {
      query: { search: term, limit: SUGGESTIONS_LIMIT },
      signal: abortController.signal
    });

    // Ignore responses from outdated requests
    if (requestId !== latestRequestId) return;

    cacheSuggestions(term, data);
    showSuggestions(data);
  } catch {
    if (requestId !== latestRequestId) return;

    results.value = [];
    totalCount.value = 0;
    hasError.value = true;
  } finally {
    if (requestId === latestRequestId) isLoading.value = false;
  }
}

watch(trimmedTerm, (term) => {
  if (debounceTimeout) clearTimeout(debounceTimeout);
  // The previous term's request must not land during the debounce delay of the new term
  cancelPendingRequest();

  if (term.length < MIN_SEARCH_LENGTH) {
    results.value = [];
    totalCount.value = 0;
    isLoading.value = false;
    activeIndex.value = -1;
    return;
  }

  isOpen.value = true;

  const cached = getCachedSuggestions(term);
  if (cached) {
    showSuggestions(cached);
    return;
  }

  isLoading.value = true;
  activeIndex.value = -1;
  debounceTimeout = setTimeout(() => fetchSuggestions(term), DEBOUNCE_DELAY);
});

onBeforeUnmount(() => {
  if (debounceTimeout) clearTimeout(debounceTimeout);
  cancelPendingRequest();
});

function close() {
  isOpen.value = false;
  activeIndex.value = -1;
}

function reset() {
  searchTerm.value = '';
  close();
  emit('navigate');
}

function goToAllResults() {
  const search = trimmedTerm.value;

  if (!search) return;

  if (route.path === ROUTES.catalogue) {
    router.push({ query: { ...route.query, search, page: undefined }, replace: true });
  } else {
    router.push({ path: ROUTES.catalogue, query: { search } });
  }

  reset();
}

function goToWork(work: WorkSuggestion) {
  router.push(`${ROUTES.catalogue}/${work.slug}`);
  reset();
}

function selectActiveOption() {
  const work = results.value[activeIndex.value];

  if (work) goToWork(work);
  else goToAllResults();
}

function moveActive(step: 1 | -1) {
  if (!showDropdown.value) {
    isOpen.value = true;
    return;
  }
  if (!optionsCount.value) return;

  const next = activeIndex.value + step;
  // Wrap around, -1 means "back to the input"
  if (next >= optionsCount.value) activeIndex.value = -1;
  else if (next < -1) activeIndex.value = optionsCount.value - 1;
  else activeIndex.value = next;

  scrollActiveOptionIntoView();
}

// Focus stays on the input (aria-activedescendant): the listbox must be scrolled manually so that the
// option selected with the keyboard is visible. Not called on hover: the hovered option is already visible.
async function scrollActiveOptionIntoView() {
  await nextTick();

  if (activeIndex.value < 0) {
    listbox.value?.scrollTo({ top: 0 });
    return;
  }

  document
    .getElementById(`${listboxId}-option-${activeIndex.value}`)
    ?.scrollIntoView({ block: 'nearest' });
}

function focus() {
  const input = inputComponent.value?.inputRef;

  input?.focus();
  input?.select();
  isOpen.value = true;
}

defineExpose({ focus });

function clearSearch() {
  searchTerm.value = '';
  close();
  inputComponent.value?.inputRef?.focus();
}

function handleEscape() {
  if (showDropdown.value) close();
  else searchTerm.value = '';
}

function handleFocusOut(event: FocusEvent) {
  const container = event.currentTarget as HTMLElement;

  if (!container.contains(event.relatedTarget as Node | null)) close();
}

watch(
  () => route.fullPath,
  () => close()
);

// Explains why a work matches when the term is not in its title.
// Uses the same normalization as the API (utils/searchNormalizer.ts) so hints agree with the results.
function matchHint(work: WorkSuggestion): string | null {
  const term = normalizeForSearch(trimmedTerm.value);

  if (normalizeForSearch(work.title).includes(term)) return null;

  const alternativeTitle = work.alternative_titles?.find((title) =>
    normalizeForSearch(title).includes(term)
  );
  if (alternativeTitle) return `Aussi connu sous : ${alternativeTitle}`;

  return 'Correspondance dans le synopsis';
}

function releaseYear(work: WorkSuggestion): number | string | null {
  return work.release_year ?? work.release_date?.slice(0, 4) ?? null;
}

// Splits the title to highlight the searched term without using v-html
function highlightParts(text: string): HighlightPart[] {
  return highlightSearchMatch(text, trimmedTerm.value);
}
</script>

<template>
  <div class="relative w-full" @focusout="handleFocusOut">
    <UForm @submit.prevent="activeIndex >= 0 ? selectActiveOption() : goToAllResults()">
      <UInput
        ref="inputComponent"
        v-model="searchTerm"
        placeholder="Rechercher un titre ou un contenu..."
        icon="lucide:search"
        class="w-full"
        :ui="{ base: 'pl-8! pr-10! lg:pr-14!' }"
        :autofocus="autofocus"
        autocomplete="off"
        role="combobox"
        aria-label="Rechercher une œuvre"
        aria-autocomplete="list"
        :aria-expanded="showDropdown"
        :aria-controls="listboxId"
        :aria-activedescendant="activeDescendant"
        :aria-keyshortcuts="showShortcutHint ? 'Meta+K Control+K' : undefined"
        @focus="isOpen = true"
        @keydown.down.prevent="moveActive(1)"
        @keydown.up.prevent="moveActive(-1)"
        @keydown.esc.prevent="handleEscape"
      >
        <template v-if="!searchTerm.length && showShortcutHint" #trailing>
          <div class="pointer-events-none flex items-center gap-0.5" aria-hidden="true">
            <UKbd value="meta" />
            <UKbd value="k" />
          </div>
        </template>
        <template v-else-if="searchTerm.length" #trailing>
          <UIcon
            v-if="isLoading && canSearch"
            name="lucide:loader-circle"
            class="size-4 animate-spin text-gray-400"
          />
          <UButton
            color="neutral"
            variant="link"
            size="sm"
            icon="i-lucide-circle-x"
            aria-label="Effacer la recherche"
            @click="clearSearch"
          />
        </template>
      </UInput>
    </UForm>

    <div
      v-show="showDropdown"
      class="bg-surface-elevated border-border shadow-search absolute top-full right-0 left-0 z-50 mt-2 overflow-hidden rounded-lg border"
    >
      <div v-if="isLoading" class="py-1">
        <p class="sr-only" role="status">Recherche en cours…</p>
        <div
          v-for="index in SKELETON_ROWS"
          :key="index"
          class="flex items-center gap-3 px-4 py-2"
          aria-hidden="true"
        >
          <USkeleton class="h-15 w-10 shrink-0 rounded" />
          <div class="flex grow flex-col gap-2">
            <USkeleton class="h-4" :class="index % 2 ? 'w-3/4' : 'w-1/2'" />
            <USkeleton class="h-3 w-24" />
          </div>
        </div>
      </div>

      <p
        v-else-if="hasError"
        class="px-4 py-3 text-sm text-gray-300"
        role="status"
      >
        Une erreur est survenue pendant la recherche.
      </p>

      <p
        v-else-if="!results.length"
        class="px-4 py-3 text-sm text-gray-300"
        role="status"
      >
        Aucun résultat pour « {{ trimmedTerm }} »
      </p>

      <ul
        :id="listboxId"
        ref="listbox"
        role="listbox"
        aria-label="Suggestions de recherche"
        class="max-h-[min(70vh,36rem)] overflow-y-auto"
        :class="{ 'py-1': !isLoading && results.length }"
      >
        <template v-if="!isLoading">
          <li
            v-for="(work, index) in results"
            :id="`${listboxId}-option-${index}`"
            :key="work.slug"
            role="option"
            :aria-selected="activeIndex === index"
          >
            <NuxtLink
              :to="`${ROUTES.catalogue}/${work.slug}`"
              tabindex="-1"
              class="flex items-center gap-3 px-4 py-2 transition-colors hover:bg-gray-100/5"
              :class="{ 'bg-gray-100/5': activeIndex === index }"
              @click.prevent="goToWork(work)"
              @mouseenter="activeIndex = index"
            >
              <div class="bg-surface-light h-15 w-10 shrink-0 overflow-hidden rounded">
                <NuxtImg
                  v-if="work.poster"
                  :src="work.poster"
                  :alt="''"
                  width="40"
                  height="60"
                  loading="lazy"
                  class="h-full w-full object-cover"
                />
                <UIcon
                  v-else
                  name="streamline-freehand:movies-reel-rating"
                  class="m-auto block h-full w-5 text-gray-400"
                />
              </div>

              <div class="min-w-0 grow">
                <p class="truncate text-sm font-semibold">
                  <template v-for="(part, partIndex) in highlightParts(work.title)" :key="partIndex">
                    <mark v-if="part.match" class="text-primary bg-transparent">{{ part.text }}</mark>
                    <template v-else>{{ part.text }}</template>
                  </template>
                </p>
                <p v-if="matchHint(work)" class="truncate text-xs text-gray-400 italic">
                  {{ matchHint(work) }}
                </p>
                <p class="flex items-center gap-1 text-xs text-gray-400">
                  <span>{{ workTypeLabels[work.work_type] }}</span>
                  <template v-if="releaseYear(work)">
                    <UIcon name="ci:dot-01-xs" />
                    <span>{{ releaseYear(work) }}</span>
                  </template>
                </p>
              </div>
            </NuxtLink>
          </li>

          <li
            v-if="hasMoreResults"
            :id="`${listboxId}-option-${seeAllIndex}`"
            role="option"
            :aria-selected="activeIndex === seeAllIndex"
            class="border-border border-t"
          >
            <button
              type="button"
              tabindex="-1"
              class="text-primary flex w-full items-center justify-center gap-2 px-4 py-3 text-sm font-semibold transition-colors hover:bg-gray-100/5"
              :class="{ 'bg-gray-100/5': activeIndex === seeAllIndex }"
              @click="goToAllResults"
              @mouseenter="activeIndex = seeAllIndex"
            >
              Voir tous les résultats ({{ totalCount }})
              <UIcon name="lucide:arrow-right" class="size-4" />
            </button>
          </li>
        </template>
      </ul>
    </div>
  </div>
</template>
