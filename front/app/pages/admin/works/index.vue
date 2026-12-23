<script setup lang="ts">
import { h, resolveComponent } from 'vue';
import type { PaginatedWorks, Work } from '~/types/work';
import type { BreadcrumbItem, TableColumn } from '@nuxt/ui';
import type { Column } from '@tanstack/vue-table';
import { workTypeLabels } from '~/types/work';
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: ROUTES.adminWorks });

useSeoMeta({
  title: 'Admin - Gestion des œuvres',
  robots: 'noindex, nofollow'
});

const UIcon = resolveComponent('UIcon');
const UButton = resolveComponent('UButton');
const NuxtLink = resolveComponent('NuxtLink');

const search = ref('');
const currentPage = ref(1);
const itemsPerPage = 20;
const sortBy = ref<string | undefined>(undefined);
const sortOrder = ref<'asc' | 'desc'>('asc');
// Delete work
const workToDelete = ref<Work | null>(null);
const deleteModalOpen = ref(false);
// Keeps the next imports from bringing the work back (e.g. a pornographic work missed by the TMDB filters)
const excludeFromImport = ref(false);
const isDeleting = ref(false);
const deleteError = ref('');

const breadcrumbs = computed<BreadcrumbItem[]>(() => [
  { label: 'Accueil', to: ROUTES.home },
  { label: 'Admin', to: ROUTES.adminDashboard },
  { label: 'Gérer les œuvres', to: ROUTES.adminWorks }
]);

const { data, refresh, status } = await useApiFetch<PaginatedWorks>('/works', {
  query: computed(() => ({
    // Admins manage every work, whatever the content they hide for themselves
    all_content: true,
    search: search.value || undefined,
    page: currentPage.value,
    limit: itemsPerPage,
    sort_by: sortBy.value,
    sort_order: sortBy.value ? sortOrder.value : undefined
  })),
  watch: [search, currentPage, sortBy, sortOrder]
});

function getSortableHeader(column: Column<Work>, label: string) {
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

const works = computed(() => data.value?.works ?? []);
const totalItems = computed(() => data.value?.meta.count ?? 0);

const statusLabels: Record<string, string> = {
  ongoing: 'En cours',
  finished: 'Terminé',
  cancelled: 'Annulé',
  upcoming: 'À venir'
};

const statusColors: Record<string, string> = {
  ongoing: 'bg-info/20 text-info',
  finished: 'bg-success/20 text-success',
  cancelled: 'bg-error/20 text-error',
  upcoming: 'bg-warning/20 text-warning'
};

const columns: TableColumn<Work>[] = [
  {
    accessorKey: 'title',
    header: ({ column }) => getSortableHeader(column, 'Titre'),
    cell: ({ row }) => {
      const work = row.original;
      return h('div', { class: 'flex items-center gap-3' }, [
        work.poster
          ? h('img', {
              src: work.poster,
              alt: work.title,
              class: 'h-12 w-10 shrink-0 rounded object-cover'
            })
          : h(
              'div',
              {
                class:
                  'flex h-12 w-10 shrink-0 items-center justify-center rounded bg-surface-light'
              },
              [h(UIcon, { name: 'material-symbols:image', class: 'text-gray-300' })]
            ),
        h('div', undefined, [
          h('p', { class: 'font-medium' }, work.title),
          h('p', { class: 'text-xs text-gray-300' }, work.slug)
        ])
      ]);
    }
  },
  {
    accessorKey: 'work_type',
    header: ({ column }) => getSortableHeader(column, 'Type'),
    cell: ({ row }) => workTypeLabels[row.original.work_type]
  },
  {
    accessorKey: 'status',
    header: ({ column }) => getSortableHeader(column, 'Status'),
    cell: ({ row }) => {
      const status = row.original.status;
      return h(
        'span',
        { class: ['rounded-full px-2 py-1 text-xs', statusColors[status]] },
        statusLabels[status]
      );
    }
  },
  {
    accessorKey: 'release_date',
    header: ({ column }) => getSortableHeader(column, 'Date de sortie'),
    cell: ({ row }) => {
      const date = row.original.release_date || row.original.release_year;
      return date ? new Date(date).toLocaleDateString('fr-FR') : '-';
    }
  },
  {
    accessorKey: 'global_rating',
    header: ({ column }) => getSortableHeader(column, 'Note'),
    cell: ({ row }) => {
      const rating = row.original.global_rating;
      return rating ? rating.toFixed(1) : '-';
    }
  },
  {
    id: 'actions',
    header: 'Actions',
    meta: {
      class: {
        th: 'text-right',
        td: 'text-right'
      }
    },
    cell: ({ row }) => {
      const work = row.original;
      return h('div', { class: 'flex items-center justify-end gap-2' }, [
        h(NuxtLink, { to: `${ROUTES.adminWorks}/${work.slug}` }, () =>
          h(UButton, { icon: 'material-symbols:edit', variant: 'ghost', size: 'sm' })
        ),
        h(UButton, {
          icon: 'material-symbols:delete',
          variant: 'ghost',
          color: 'error',
          size: 'sm',
          onClick: () => {
            workToDelete.value = work;
            excludeFromImport.value = false;
            deleteModalOpen.value = true;
          }
        })
      ]);
    }
  }
];

async function handleDelete() {
  if (!workToDelete.value) return;

  isDeleting.value = true;
  deleteError.value = '';

  const apiFetch = useApiFetchRaw();

  try {
    await apiFetch(`/works/${workToDelete.value.slug}`, {
      method: 'DELETE',
      query: { exclude_from_import: excludeFromImport.value }
    });
    workToDelete.value = null;
    await refresh();
  } catch {
    deleteError.value = 'Erreur lors de la suppression';
  } finally {
    isDeleting.value = false;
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
      <h1 class="text-3xl font-bold">Admin - Gestion des œuvres</h1>
      <NuxtLink :to="ROUTES.adminWorksNew">
        <UButton icon="material-symbols:add-rounded" color="primary"> Nouvelle œuvre </UButton>
      </NuxtLink>
    </div>

    <UInput
      :model-value="search"
      placeholder="Rechercher une œuvre..."
      trailing-icon="material-symbols:search"
      class="mb-6 w-full max-w-md"
      @update:model-value="searchDebounced"
    />

    <UTable
      :data="works"
      :columns="columns"
      :loading="status === 'pending'"
      :ui="{
        root: 'rounded-lg border border-border',
        thead: 'bg-surface-elevated',
        tr: 'hover:bg-surface-light'
      }"
    >
      <template #empty>
        <div class="px-4 py-12 text-center text-gray-300">Aucune œuvre trouvée</div>
      </template>
    </UTable>

    <AppPagination
      v-if="totalItems > itemsPerPage"
      v-model:page="currentPage"
      :total="totalItems"
      :items-per-page="itemsPerPage"
      class="my-12"
    />

    <ConfirmModal
      v-model:open="deleteModalOpen"
      title="Supprimer cette œuvre ?"
      :description="`Êtes-vous sûr de vouloir supprimer ${workToDelete?.title} ? Cette action est irréversible.`"
      confirm-label="Supprimer"
      @confirm="handleDelete"
    >
      <template v-if="!workToDelete?.parent_work_id" #body>
        <UCheckbox
          v-model="excludeFromImport"
          label="Ne plus importer cette œuvre depuis TMDB ou AniList"
          class="mt-4"
        />
      </template>
    </ConfirmModal>
  </section>
</template>
