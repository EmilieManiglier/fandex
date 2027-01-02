<!-- Modal to add a work to a list, from the list show page on the profile -->
<script setup lang="ts">
import type { List } from '~/types/list';
import { workTypeLabels, type PaginatedWorks, type Work } from '~/types/work';

const props = defineProps<{
  list: List;
  existingWorkSlugs: string[];
}>();

const emit = defineEmits<{
  added: [];
}>();

const apiFetch = useApiFetchRaw();
const { addWorkToList } = useWorkList();
const { isAdmin, missingWorkLink } = useMissingWorkLink();

const addWorkModalOpen = ref(false);
const searchTerm = ref('');
const searchResults = ref<Work[]>([]);
const isSearching = ref(false);
const isAddingWork = ref(false);
const searchError = ref('');
let searchTimeout: ReturnType<typeof setTimeout> | null = null;

const existingWorkSlugSet = computed(() => new Set(props.existingWorkSlugs));

function extractYear(releaseDate: string | null) {
  if (!releaseDate) return '-';
  return new Date(releaseDate).getFullYear() || '-';
}

watch(searchTerm, (value) => {
  if (searchTimeout) clearTimeout(searchTimeout);

  searchTimeout = setTimeout(async () => {
    const term = value.trim();

    if (!term) {
      searchResults.value = [];
      searchError.value = '';
      return;
    }

    isSearching.value = true;
    searchError.value = '';

    try {
      const response = await apiFetch<PaginatedWorks>('/works', {
        query: {
          search: term,
          page: 1,
          limit: 20
        }
      });

      searchResults.value = response.works ?? [];
    } catch {
      searchResults.value = [];
      searchError.value = 'Impossible de charger les résultats. Veuillez réessayer.';
    } finally {
      isSearching.value = false;
    }
  }, 300);
});

watch(addWorkModalOpen, (open) => {
  if (open) return;

  searchTerm.value = '';
  searchResults.value = [];
  searchError.value = '';
});

onBeforeUnmount(() => {
  if (searchTimeout) clearTimeout(searchTimeout);
});

async function handleAddWork(work: Work) {
  if (isAddingWork.value) return;

  isAddingWork.value = true;

  try {
    await addWorkToList(props.list, work.slug);
    emit('added');
    addWorkModalOpen.value = false;
  } finally {
    isAddingWork.value = false;
  }
}
</script>

<template>
  <UModal
    v-model:open="addWorkModalOpen"
    title="Ajouter une œuvre"
    :description="`Recherchez une oeuvre à ajouter dans ${list.name}`"
  >
    <slot>
      <UButton icon="material-symbols:add-rounded"> Ajouter une œuvre </UButton>
    </slot>

    <template #body>
      <div class="p-1">
        <UInput
          v-model="searchTerm"
          type="search"
          placeholder="Titre de l'œuvre"
          icon="material-symbols:search"
          class="mb-4 w-full"
          :ui="{ base: 'pl-10!' }"
        />

        <div class="max-h-72.5 overflow-y-auto rounded-lg">
          <p v-if="isSearching" class="p-3 text-sm text-gray-300">Recherche en cours...</p>

          <p v-else-if="searchError" class="text-error p-3 text-sm">{{ searchError }}</p>

          <p
            v-else-if="searchTerm && !isSearching && searchResults.length === 0"
            class="p-3 text-sm text-gray-300"
          >
            Aucun résultat trouvé.
            <NuxtLink
              :to="missingWorkLink(searchTerm)"
              @click="addWorkModalOpen = false"
              class="text-secondary underline underline-offset-2 hover:opacity-80"
            >
              {{ isAdmin ? 'Ajouter cette œuvre' : "Demander l'ajout de cette œuvre" }}
            </NuxtLink>
          </p>

          <div
            v-for="work in searchResults"
            :key="work.slug"
            class="hover:bg-primary-600/20 relative flex w-full items-center gap-3 p-3 text-left transition-colors"
            :class="
              (isAddingWork || existingWorkSlugSet.has(work.slug)) &&
              'cursor-not-allowed opacity-60'
            "
          >
            <button
              type="button"
              :disabled="isAddingWork || existingWorkSlugSet.has(work.slug)"
              @click="handleAddWork(work)"
              class="absolute inset-0 z-10 opacity-0"
            >
              <span class="sr-only">Ajouter {{ work.title }} à la liste</span>
            </button>

            <img
              v-if="work.poster"
              :src="work.poster"
              :alt="`Poster de ${work.title}`"
              class="h-14 w-14 shrink-0 rounded object-cover"
            />
            <div
              v-else
              class="bg-surface-light flex h-14 w-14 shrink-0 items-center justify-center rounded"
            >
              <UIcon name="streamline-freehand:movies-reel-rating" class="h-5 w-5 text-gray-300" />
            </div>

            <div class="min-w-0 flex-1">
              <p class="truncate font-semibold">{{ work.title }}</p>
              <p class="text-sm text-gray-300">
                {{ workTypeLabels[work.work_type] }} • {{ extractYear(work.release_date) }}
              </p>
            </div>

            <UBadge
              v-if="existingWorkSlugSet.has(work.slug)"
              color="neutral"
              variant="subtle"
              size="sm"
            >
              Déjà ajouté
            </UBadge>
          </div>
        </div>
      </div>
    </template>
  </UModal>
</template>
