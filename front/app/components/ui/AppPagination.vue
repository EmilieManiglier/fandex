<script setup lang="ts">
const { total, itemsPerPage } = defineProps<{
  total: number;
  itemsPerPage: number;
}>();
const page = defineModel<number>('page', { required: true });

const { $viewport } = useNuxtApp();
const isMobile = computed(() => $viewport.isLessThan('tablet'));

const pageCount = computed(() => Math.max(1, Math.ceil(total / itemsPerPage)));
const jumpInput = ref('');
const jumpInputId = useId();

// The typed page is clamped to the existing pages, an empty or invalid input is ignored
function goToPage() {
  const input = String(jumpInput.value).trim();
  const target = Number(input);
  jumpInput.value = '';
  if (!input || !Number.isInteger(target)) return;

  const clampedPage = Math.min(Math.max(target, 1), pageCount.value);
  if (clampedPage !== page.value) page.value = clampedPage;
}
</script>

<template>
  <nav
    aria-label="Pagination"
    class="flex flex-col items-center gap-3 sm:flex-row sm:flex-wrap sm:justify-center sm:gap-6"
  >
    <UPagination
      v-model:page="page"
      :total="total"
      :items-per-page="itemsPerPage"
      :sibling-count="isMobile ? 0 : 2"
      show-edges
      :ui="{ list: 'gap-1', first: 'max-sm:hidden', last: 'max-sm:hidden' }"
    />

    <form class="flex items-center gap-2 text-sm text-gray-300" @submit.prevent="goToPage">
      <label :for="jumpInputId" class="whitespace-nowrap">Aller à la page</label>
      <UInput
        :id="jumpInputId"
        v-model="jumpInput"
        type="number"
        inputmode="numeric"
        :min="1"
        :max="pageCount"
        :placeholder="String(page)"
        size="sm"
        :ui="{ base: 'text-center p-2!' }"
      />
      <span class="whitespace-nowrap">sur {{ pageCount }}</span>
      <UButton
        type="submit"
        color="neutral"
        variant="outline"
        size="sm"
        icon="lucide:arrow-right"
        aria-label="Aller à cette page"
        :disabled="!jumpInput"
      />
    </form>
  </nav>
</template>
