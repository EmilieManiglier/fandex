<script lang="ts" setup>
const open = defineModel<boolean>('open', { default: false });

const searchBar = useTemplateRef('searchBar');

watch(open, async (isOpen) => {
  if (!isOpen) return;

  await nextTick();
  searchBar.value?.focus();
});

function close() {
  open.value = false;
}
</script>

<template>
  <UModal
    v-model:open="open"
    fullscreen
    title="Rechercher"
    description="Rechercher une œuvre dans le catalogue Fandex"
    :ui="{ content: 'bg-surface' }"
  >
    <template #content>
      <div class="flex h-full flex-col pt-[env(safe-area-inset-top)]">
        <NavigationSearchBar ref="searchBar" inline @navigate="close" @cancel="close">
          <template #actions>
            <UButton color="neutral" variant="ghost" class="shrink-0" @click="close">
              Annuler
            </UButton>
          </template>
        </NavigationSearchBar>
      </div>
    </template>
  </UModal>
</template>
