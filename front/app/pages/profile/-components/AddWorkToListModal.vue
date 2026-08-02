<script setup lang="ts">
import { workTypeLabels, type PaginatedWorks, type Work } from '~/types/work';

const props = defineProps<{
  listName: string;
  listSlug: string;
  existingWorkSlugs: string[];
}>();

const emit = defineEmits<{
  added: [];
}>();

const toast = useToast();
const apiFetch = useApiFetchRaw();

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
  if (isAddingWork.value || existingWorkSlugSet.value.has(work.slug)) return;

  isAddingWork.value = true;

  try {
    await apiFetch(`/lists/${props.listSlug}/works`, {
      method: 'POST',
      body: {
        work_slug: work.slug
      }
    });

    emit('added');
    addWorkModalOpen.value = false;
  } catch {
    toast.add({
      title: "Erreur lors de l'ajout de l'oeuvre",
      color: 'error'
    });
  } finally {
    isAddingWork.value = false;
  }
}
</script>

<template>
  <UModal
    v-model:open="addWorkModalOpen"
    title="Ajouter une œuvre"
    :description="`Recherchez une oeuvre à ajouter dans ${listName}`"
  >
    <UButton icon="material-symbols:add-rounded"> Ajouter une œuvre </UButton>

    <template #body>
      <div class="p-1">
        <UInput
          v-model="searchTerm"
          type="search"
          placeholder="Titre de l'œuvre"
          trailing
          trailing-icon="lets-icons:search-alt-duotone-line"
          class="mb-4 w-full"
        />

        <div class="max-h-72.5 overflow-y-auto rounded-lg border border-(--color-border)">
          <p v-if="isSearching" class="p-3 text-sm text-(--color-description)">
            Recherche en cours...
          </p>

          <p v-else-if="searchError" class="p-3 text-sm text-error">{{ searchError }}</p>

          <p v-else-if="searchResults.length === 0" class="p-3 text-sm text-(--color-description)">
            Aucun résultat trouvé.
          </p>

          <div
            v-for="work in searchResults"
            :key="work.slug"
            class="relative flex w-full items-center gap-3 p-3 text-left transition-colors hover:bg-(--color-description)/10 disabled:cursor-not-allowed disabled:opacity-60"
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
              class="h-14 w-10 rounded object-cover"
            />
            <div
              v-else
              class="flex h-14 w-10 items-center justify-center rounded bg-(--color-description)/20"
            >
              <UIcon name="mdi:image-off-outline" class="h-5 w-5 text-(--color-description)" />
            </div>

            <div class="min-w-0 flex-1">
              <p class="truncate font-semibold">{{ work.title }}</p>
              <p class="text-sm text-(--color-description)">
                {{ workTypeLabels[work.work_type] }} • {{ extractYear(work.release_date) }}
              </p>
            </div>

            <UBadge
              v-if="existingWorkSlugSet.has(work.slug)"
              color="neutral"
              variant="subtle"
              size="sm"
            >
              Déjà ajoutée
            </UBadge>
          </div>
        </div>
      </div>
    </template>
  </UModal>
</template>
