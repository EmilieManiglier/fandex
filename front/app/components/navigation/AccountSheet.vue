<script lang="ts" setup>
const open = defineModel<boolean>('open', { default: false });

const route = useRoute();

// Close the sheet once the user navigated from one of its links
watch(
  () => route.fullPath,
  () => (open.value = false)
);
</script>

<template>
  <UDrawer
    v-model:open="open"
    title="Mon compte"
    description="Accéder à votre profil, vos favoris et vos préférences"
    :ui="{
      content: 'bg-surface-elevated max-h-[90dvh]',
      header: 'sr-only',
      body: 'overflow-y-auto px-4 pb-[calc(1rem+env(safe-area-inset-bottom))]'
    }"
  >
    <template #body>
      <NavigationAccountMenu />
    </template>
  </UDrawer>
</template>
