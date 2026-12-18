<script setup lang="ts">
import { toast } from '@yusufceng1z/ding-vue';
import AddWorkToListModal from '../-components/AddWorkToListModal.vue';
import ListForm from '../-components/ListForm.vue';
import ActiveFilterChips from '~/components/catalogue/ActiveFilterChips.vue';
import CatalogueToolbar from '~/components/catalogue/CatalogueToolbar.vue';
import NoMatchingWorks from '~/components/catalogue/NoMatchingWorks.vue';
import { ROUTES } from '~/constants/routeNames';
import type { DropdownMenuItem } from '@nuxt/ui';
import { FAVORITES_SLUG, type List } from '~/types/list';
import type { Work } from '~/types/work';

definePageMeta({ path: `${ROUTES.profileLists}/:listName`, layout: 'profile-layout' });

const route = useRoute();
const { removeWorkFromList } = useWorkList();
const apiFetch = useApiFetchRaw();
const { $viewport } = useNuxtApp();
const isMobile = computed(() => $viewport.isLessThan('tablet'));

const routeListName = String(route.params.listName || '');

// The catalogue filters apply to the works of this list
const scope = { listSlug: routeListName };
provideCatalogueScope(scope);
const {
  currentPage,
  worksData,
  facets,
  blockingFilter,
  refresh: refreshFilteredWorks,
  ready
} = useCatalogueWorks(scope);

// Only the slugs of the list works are needed, to tell which works can still be added: the displayed
// works come filtered and paginated from useCatalogueWorks
const [{ data: list, refresh: refreshList }] = await Promise.all([
  useApiFetch<List>(`/lists/${routeListName}`, { query: { view: 'with_work_slugs' } }),
  ready
]);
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

const listWorkSlugs = computed(() => list.value?.work_slugs ?? []);
const hasWorks = computed(() => (list.value?.works_count ?? 0) > 0);
const filteredWorks = computed(() => worksData.value?.works ?? []);

async function refreshWorks() {
  await Promise.all([refreshList(), refreshFilteredWorks()]);
}

async function handleWorkAdded() {
  await refreshWorks();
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

  await refreshWorks();
  workToRemove.value = null;
}

const worksCountLabel = computed(() => {
  const count = list.value?.works_count ?? 0;
  return `${formatExactCount(count)} œuvre${count > 1 ? 's' : ''}`;
});

// Managing the list is secondary: its actions are grouped in a menu next to the main action
const listMenuItems = computed<DropdownMenuItem[]>(() => [
  {
    label: 'Modifier la liste',
    icon: 'lucide:pencil',
    onSelect: () => (listModalOpen.value = true)
  },
  {
    label: 'Supprimer la liste',
    icon: 'lucide:trash-2',
    color: 'error',
    onSelect: () => (deleteModalOpen.value = true)
  }
]);

function openRemoveWorkModal(work: Work) {
  workToRemove.value = work;
}

async function handleDeleteList() {
  if (!list.value) return;

  try {
    await apiFetch(`/lists/${list.value.slug}`, { method: 'DELETE' });
    await navigateTo(ROUTES.profileLists);
  } catch {
    toast.error(`Impossible de supprimer la liste "${list.value.name}". Veuillez réessayer.`);
  }
}
</script>

<template>
  <div class="max-lg:p-4">
    <header v-if="list" class="mb-6">
      <div class="flex items-start justify-between gap-3">
        <div class="flex min-w-0 flex-wrap items-center gap-x-3 gap-y-2">
          <h2 class="heading-3 font-bold break-words">{{ listName }}</h2>
          <UBadge
            :icon="list.is_public ? 'mdi:earth' : 'mdi:lock'"
            size="md"
            :color="list.is_public ? 'secondary' : 'warning'"
            variant="solid"
            class="rounded-full text-gray-100"
          >
            {{ list.is_public ? 'Publique' : 'Privée' }}
          </UBadge>
        </div>

        <div class="flex shrink-0 items-center gap-2">
          <!-- An empty list shows its own call to action below -->
          <AddWorkToListModal
            v-if="hasWorks"
            :list="list"
            :existing-work-slugs="listWorkSlugs"
            @added="handleWorkAdded"
          >
            <UButton icon="material-symbols:add-rounded" class="min-h-11 lg:min-h-9">
              Ajouter<span class="max-sm:hidden">&nbsp;une œuvre</span>
            </UButton>
          </AddWorkToListModal>

          <UDropdownMenu v-if="!isFavoritesList" :items="listMenuItems" :content="{ align: 'end' }">
            <UButton
              color="neutral"
              variant="outline"
              icon="lucide:ellipsis-vertical"
              class="size-11 justify-center lg:size-9"
              aria-label="Gérer la liste"
            />
          </UDropdownMenu>
        </div>
      </div>

      <p v-if="list.description" class="mt-2 text-sm text-gray-400">{{ list.description }}</p>
      <p class="mt-1 text-sm text-gray-300">{{ worksCountLabel }}</p>

      <UModal v-if="!isFavoritesList" v-model:open="listModalOpen">
        <template #content>
          <ListForm
            :list-to-edit="list"
            @updated="handleListUpdated"
            @close="listModalOpen = false"
          />
        </template>
      </UModal>

      <ConfirmModal
        v-if="!isFavoritesList"
        v-model:open="deleteModalOpen"
        title="Supprimer cette liste ?"
        description="Cette action est irréversible. Les œuvres qu'elle contient ne seront pas supprimées."
        confirm-label="Supprimer"
        @confirm="handleDeleteList"
      />
    </header>

    <div
      v-if="list && !hasWorks"
      class="flex-center-center border-border flex-col rounded-lg border border-dashed p-4"
    >
      <UIcon name="lucide:library-big" class="mb-8 h-9 w-9" />

      <p class="mb-2 text-lg font-bold text-gray-300">Cette liste est vide.</p>
      <p class="mb-8 text-sm text-gray-300">
        Ajoutez votre première œuvre pour commencer à la remplir.
      </p>

      <AddWorkToListModal
        :list="list"
        :existing-work-slugs="listWorkSlugs"
        @added="handleWorkAdded"
      />
    </div>

    <template v-else-if="list && hasWorks">
      <CatalogueToolbar :facets="facets" />
      <div class="mt-3 lg:hidden">
        <ActiveFilterChips />
      </div>

      <NoMatchingWorks
        v-if="worksData && filteredWorks.length === 0"
        message="Aucune œuvre de cette liste ne correspond à ces filtres."
        :blocking-filter="blockingFilter"
      />

      <div
        v-else
        class="my-6 grid grid-cols-2 gap-x-4 gap-y-6 sm:grid-cols-[repeat(auto-fill,13rem)]"
      >
        <WorkCard v-for="work in filteredWorks" :key="work.slug" :work="work" fluid>
          <template #action-bottom>
            <ConfirmModal
              :open="workToRemove?.slug === work.slug"
              title="Retirer cette œuvre de la liste ?"
              confirm-label="Retirer"
              @update:open="(value) => !value && (workToRemove = null)"
              @confirm="handleRemoveWork(work)"
            >
              <UButton
                color="neutral"
                variant="ghost"
                icon="lucide:x"
                :ui="{ base: 'p-2 mt-2 text-xs text-gray-300' }"
                @click="openRemoveWorkModal(work)"
              >
                Retirer
              </UButton>
            </ConfirmModal>
          </template>
        </WorkCard>
      </div>

      <UPagination
        v-if="worksData?.meta && worksData.meta.count > worksData.meta.limit"
        v-model:page="currentPage"
        :items-per-page="worksData.meta.limit"
        :total="worksData.meta.count"
        :sibling-count="isMobile ? 1 : 2"
        :show-edges="!isMobile"
        class="flex-center-center mb-6"
      />
    </template>
  </div>
</template>
