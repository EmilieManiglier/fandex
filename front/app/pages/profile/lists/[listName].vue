<script setup lang="ts">
import AddWorkToListModal from '../-components/AddWorkToListModal.vue';
import ListForm from '../-components/ListForm.vue';
import { ROUTES } from '~/constants/routeNames';
import { FAVORITES_SLUG, type List } from '~/types/list';
import type { Work } from '~/types/work';

definePageMeta({ path: `${ROUTES.profileLists}/:listName`, layout: 'profile-layout' });

const route = useRoute();
const { removeWorkFromList } = useWorkList();
const apiFetch = useApiFetchRaw();
const toast = useToast();

const routeListName = String(route.params.listName || '');

const { data: list, refresh: refreshList } = await useApiFetch<List>(`/lists/${routeListName}`);
const listModalOpen = ref(false);
const deleteModalOpen = ref(false);
const workToRemove = ref<Work | null>(null);

const listName = computed(() => list.value?.name || routeListName);
const isFavoritesList = computed(
  () => !!list.value?.is_auto_list && list.value.slug === FAVORITES_SLUG
);

const breadcrumbLabel = useBreadcrumbLabel();
onMounted(() => {
  watchEffect(() => {
    breadcrumbLabel.value = listName.value;
  });
});
onBeforeUnmount(() => {
  breadcrumbLabel.value = null;
});

const listWorks = computed(() => list.value?.works ?? []);
const listWorkSlugs = computed(() => new Set(listWorks.value.map((work) => work.slug)));

async function handleWorkAdded() {
  await refreshList();
}

async function handleListUpdated(updatedList: List) {
  listModalOpen.value = false;

  // Default lists keep their slug when renamed: navigating to the same URL would not reload the data
  if (updatedList.slug === routeListName) {
    await refreshList();
    return;
  }

  await navigateTo(`${ROUTES.profileLists}/${updatedList.slug}`);
}

async function handleRemoveWork(work: Work) {
  if (!list.value || !work?.slug) return;

  const removed = await removeWorkFromList(list.value, work.slug);
  if (!removed) return;

  await refreshList();
  workToRemove.value = null;
}

function openRemoveWorkModal(work: Work) {
  workToRemove.value = work;
}

async function handleDeleteList() {
  if (!list.value) return;

  try {
    await apiFetch(`/lists/${list.value.slug}`, { method: 'DELETE' });
    await navigateTo(ROUTES.profileLists);
  } catch {
    toast.add({
      title: `Impossible de supprimer la liste "${list.value.name}". Veuillez réessayer.`,
      color: 'error'
    });
  }
}
</script>

<template>
  <div class="max-lg:p-4">
    <div v-if="list" class="mb-6 flex flex-col justify-between gap-4 md:flex-row md:items-start">
      <div>
        <div class="mb-3 flex items-center gap-4">
          <h2 class="heading-3 font-bold">
            {{ listName }}
          </h2>

          <UBadge
            :icon="list.is_public ? 'mdi:earth' : 'mdi:lock'"
            size="md"
            :color="list.is_public ? 'secondary' : 'warning'"
            variant="solid"
            class="rounded-full text-white"
          >
            {{ list?.is_public ? 'Publique' : 'Privée' }}
          </UBadge>
        </div>

        <p v-if="list.description" class="text-sm text-gray-400">
          {{ list.description }}
        </p>
      </div>

      <div v-if="!isFavoritesList" class="flex flex-wrap items-center gap-4">
        <UModal v-model:open="listModalOpen">
          <UButton size="sm" variant="ghost" @click="listModalOpen = true">
            Modifier la liste
          </UButton>

          <template #content>
            <ListForm
              :list-to-edit="list"
              @updated="handleListUpdated"
              @close="listModalOpen = false"
            />
          </template>
        </UModal>

        <ConfirmModal
          v-model:open="deleteModalOpen"
          title="Supprimer cette liste ?"
          description="Cette action est irréversible. Les œuvres qu'elle contient ne seront pas supprimées."
          confirm-label="Supprimer"
          @confirm="handleDeleteList"
        >
          <UButton color="error" variant="ghost" size="sm">Supprimer la liste</UButton>
        </ConfirmModal>
      </div>
    </div>

    <div
      v-if="list && listWorks.length === 0"
      class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
    >
      <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

      <p class="mb-2 text-lg font-bold text-gray-300">Cette liste est vide.</p>
      <p class="mb-8 text-sm text-gray-300">
        Ajoutez votre première œuvre pour commencer à la remplir.
      </p>

      <AddWorkToListModal
        :list="list"
        :existing-work-slugs="Array.from(listWorkSlugs)"
        @added="handleWorkAdded"
      />
    </div>

    <template v-else-if="list && listWorks.length > 0">
      <AddWorkToListModal
        :list="list"
        :existing-work-slugs="Array.from(listWorkSlugs)"
        @added="handleWorkAdded"
      />

      <div class="mt-6 flex flex-wrap gap-4">
        <WorkCard v-for="work in listWorks" :key="work.slug" :work="work" fixed-size>
          <template #action-bottom>
            <ConfirmModal
              :open="workToRemove?.slug === work.slug"
              title="Retirer cette œuvre de la liste ?"
              confirm-label="Retirer"
              @update:open="(value) => !value && (workToRemove = null)"
              @confirm="handleRemoveWork(work)"
            >
              <UButton
                color="error"
                variant="outline"
                :ui="{ base: 'p-2 mt-2 text-xs' }"
                @click="openRemoveWorkModal(work)"
              >
                Retirer
              </UButton>
            </ConfirmModal>
          </template>
        </WorkCard>
      </div>
    </template>
  </div>
</template>
