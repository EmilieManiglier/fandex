<script setup lang="ts">
import { h, resolveComponent } from 'vue';
import type { BreadcrumbItem, TableColumn } from '@nuxt/ui';
import type { Column } from '@tanstack/vue-table';
import type { Franchise, PaginatedFranchises } from '~/types/franchise';
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: ROUTES.adminFranchises });

useSeoMeta({
  title: 'Admin - Gestion des franchises',
  robots: 'noindex, nofollow'
});

const UButton = resolveComponent('UButton');
const NuxtLink = resolveComponent('NuxtLink');
const SanitizedHtml = resolveComponent('SanitizedHtml');

const search = ref('');
const currentPage = ref(1);
const itemsPerPage = 20;
const sortBy = ref<string | undefined>(undefined);
const sortOrder = ref<'asc' | 'desc'>('asc');

const { data, refresh, status } = await useApiFetch<PaginatedFranchises>('/franchises', {
  query: computed(() => ({
    search: search.value || undefined,
    page: currentPage.value,
    limit: itemsPerPage,
    sort_by: sortBy.value,
    sort_order: sortBy.value ? sortOrder.value : undefined
  })),
  watch: [search, currentPage, sortBy, sortOrder]
});

const franchiseToDelete = ref<Franchise | null>(null);
const deleteModalOpen = ref(false);
const franchises = computed(() => data.value?.franchises ?? []);
const totalItems = computed(() => data.value?.meta?.count ?? 0);

const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les franchises', to: ROUTES.adminFranchises }
]);

function getSortableHeader(column: Column<Franchise>, label: string) {
  const currentSort = sortBy.value === column.id;
  const icon = currentSort
    ? sortOrder.value === 'asc'
      ? 'material-symbols:arrow-upward'
      : 'material-symbols:arrow-downward'
    : 'material-symbols:swap-vert';

  return h(UButton, {
    color: 'neutral',
    variant: 'ghost',
    label,
    icon,
    class: '-mx-2.5',
    onClick: () => {
      if (sortBy.value === column.id) {
        if (sortOrder.value === 'asc') {
          sortOrder.value = 'desc';
        } else {
          sortBy.value = undefined;
        }
      } else {
        sortBy.value = column.id;
        sortOrder.value = 'asc';
      }
      currentPage.value = 1;
    }
  });
}

const columns: TableColumn<Franchise>[] = [
  {
    accessorKey: 'name',
    header: ({ column }) => getSortableHeader(column, 'Nom'),
    cell: ({ row }) => {
      const franchise = row.original;
      return h('div', { class: 'flex items-center gap-3' }, [
        franchise.poster
          ? h('img', {
              src: franchise.poster,
              alt: franchise.name,
              class: 'h-12 w-10 shrink-0 rounded object-cover'
            })
          : null,
        h('div', undefined, [
          h('p', { class: 'font-medium' }, franchise.name),
          h('p', { class: 'text-xs text-gray-300' }, franchise.slug)
        ])
      ]);
    }
  },
  {
    accessorKey: 'works_count',
    header: 'Œuvres',
    cell: ({ row }) => row.original.works_count ?? 0
  },
  {
    accessorKey: 'description',
    header: 'Description',
    cell: ({ row }) =>
      row.original.description
        ? h(SanitizedHtml, { content: row.original.description, class: 'line-clamp-1 max-w-100' })
        : '-'
  },
  {
    id: 'actions',
    header: 'Actions',
    meta: { class: { th: 'text-right', td: 'text-right' } },
    cell: ({ row }) => {
      const franchise = row.original;
      return h('div', { class: 'flex items-center justify-end gap-2' }, [
        h(NuxtLink, { to: `${ROUTES.adminFranchises}/${franchise.slug}` }, () =>
          h(UButton, { icon: 'material-symbols:edit', variant: 'ghost', size: 'sm' })
        ),
        h(UButton, {
          icon: 'material-symbols:delete',
          variant: 'ghost',
          color: 'error',
          size: 'sm',
          onClick: () => {
            franchiseToDelete.value = franchise;
            deleteModalOpen.value = true;
          }
        })
      ]);
    }
  }
];

async function handleDelete() {
  if (!franchiseToDelete.value) return;

  try {
    await useApiFetchRaw()(`/franchises/${franchiseToDelete.value.slug}`, { method: 'DELETE' });
    franchiseToDelete.value = null;
    await refresh();
  } catch {
    // The confirmation modal stays open so the user can retry.
  }
}

function debouncedSearch(value: string) {
  search.value = value;
  currentPage.value = 1;
}

const searchDebounced = useDebounceFn(debouncedSearch, 300);
</script>

<template>
  <section class="app-container pt-32">
    <UBreadcrumb :items="breadcrumbs" separator-icon="stash:chevron-right-duotone" />

    <div class="mt-12 mb-8 flex flex-wrap items-center justify-between gap-4">
      <h1 class="text-3xl font-bold">Admin - Gestion des franchises</h1>
      <UButton :to="ROUTES.adminFranchisesNew" icon="material-symbols:add-rounded" color="primary">
        Nouvelle franchise
      </UButton>
    </div>

    <UInput
      :model-value="search"
      placeholder="Rechercher une franchise..."
      trailing-icon="material-symbols:search"
      class="mb-6 w-full max-w-md"
      @update:model-value="searchDebounced"
    />

    <UTable
      :data="franchises"
      :columns="columns"
      :loading="status === 'pending'"
      :ui="{
        root: 'rounded-lg border border-border',
        thead: 'bg-surface-elevated',
        tr: 'hover:bg-surface-light'
      }"
    >
      <template #empty>
        <div class="px-4 py-12 text-center text-gray-300">Aucune franchise trouvée</div>
      </template>
    </UTable>

    <UPagination
      v-if="totalItems > itemsPerPage"
      v-model:page="currentPage"
      :total="totalItems"
      :items-per-page="itemsPerPage"
      :sibling-count="1"
      show-edges
      class="my-12"
      :ui="{ root: 'justify-center flex items-center' }"
    />

    <ConfirmModal
      v-model:open="deleteModalOpen"
      title="Supprimer cette franchise ?"
      :description="`Êtes-vous sûr de vouloir supprimer ${franchiseToDelete?.name} ? Cette action est irréversible.`"
      confirm-label="Supprimer"
      @confirm="handleDelete"
    />
  </section>
</template>
