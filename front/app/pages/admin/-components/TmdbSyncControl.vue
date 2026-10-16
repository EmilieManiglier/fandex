<script setup lang="ts">
const authStore = useAuthStore();
const apiFetch = useApiFetchRaw();
const toast = useToast();

const syncModalOpen = ref(false);
const isSyncing = ref(false);
const fullSync = ref(false);
const pageCount = ref(5);
const minimumReleaseDate = ref('1990-01-01');
const selectedMediaTypes = ref(['movie', 'serie', 'anime']);

const isAdmin = computed(() => authStore.currentUser?.admin === true);

async function startSync() {
  if (
    !isAdmin.value ||
    isSyncing.value ||
    !selectedMediaTypes.value.length ||
    pageCount.value < 1 ||
    pageCount.value > 100
  ) {
    return;
  }

  isSyncing.value = true;
  try {
    await apiFetch('/tmdb_sync', {
      method: 'POST',
      body: {
        media_types: selectedMediaTypes.value,
        full_sync: fullSync.value,
        pages: pageCount.value,
        minimum_release_date: minimumReleaseDate.value
      }
    });
    syncModalOpen.value = false;
    toast.add({ title: 'Demande de synchronisation acceptée.', color: 'success' });
  } catch {
    toast.add({ title: 'Impossible de lancer la synchronisation.', color: 'error' });
  } finally {
    isSyncing.value = false;
  }
}
</script>

<template>
  <UButton v-if="isAdmin" class="sm h-fit" icon="lucide:refresh-cw" @click="syncModalOpen = true">
    Synchroniser les données
  </UButton>

  <UModal v-model:open="syncModalOpen" :ui="{ content: 'sm:max-w-lg' }">
    <template #content>
      <form
        class="bg-surface-dark border-border space-y-6 rounded-lg border p-6"
        @submit.prevent="startSync"
      >
        <div>
          <h2 class="heading-3 font-semibold text-white">Synchroniser les données</h2>
          <p class="mt-2 text-sm text-gray-300">Choisissez les contenus à importer depuis TMDB.</p>
        </div>

        <fieldset class="space-y-3">
          <legend class="mb-2 text-sm font-medium text-gray-200">Types de médias</legend>
          <label class="flex items-center gap-3 text-sm text-gray-300">
            <input
              v-model="selectedMediaTypes"
              type="checkbox"
              value="movie"
              class="accent-primary size-4"
            />
            Films
          </label>
          <label class="flex items-center gap-3 text-sm text-gray-300">
            <input
              v-model="selectedMediaTypes"
              type="checkbox"
              value="serie"
              class="accent-primary size-4"
            />
            Séries
          </label>
          <label class="flex items-center gap-3 text-sm text-gray-300">
            <input
              v-model="selectedMediaTypes"
              type="checkbox"
              value="anime"
              class="accent-primary size-4"
            />
            Animés
          </label>
        </fieldset>

        <UFormField label="Nombre de pages par type et par pays">
          <UInput v-model.number="pageCount" type="number" min="1" max="100" class="w-full" />
        </UFormField>

        <UFormField label="Date minimale de sortie ou de diffusion">
          <UInput v-model="minimumReleaseDate" type="date" required class="w-full" />
        </UFormField>

        <div class="space-y-2">
          <label class="flex items-center gap-3 text-sm text-gray-200">
            <USwitch v-model="fullSync" />
            Full sync
          </label>
          <p class="text-xs text-gray-400">
            {{
              fullSync
                ? `Parcourt jusqu'à ${pageCount} pages par type et par pays, par lots.`
                : `Importe les ${pageCount} premières pages par popularité, par type et par pays.`
            }}
          </p>
        </div>

        <div class="flex justify-end gap-3">
          <UButton
            type="button"
            color="neutral"
            variant="outline"
            :disabled="isSyncing"
            @click="syncModalOpen = false"
          >
            Annuler
          </UButton>
          <UButton
            type="submit"
            icon="lucide:refresh-cw"
            :loading="isSyncing"
            :disabled="!selectedMediaTypes.length || pageCount < 1 || pageCount > 100"
          >
            Lancer
          </UButton>
        </div>
      </form>
    </template>
  </UModal>
</template>
