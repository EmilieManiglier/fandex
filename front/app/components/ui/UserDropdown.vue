<script setup lang="ts">
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const route = useRoute();

const open = ref(false);

// Close the menu once the user navigated from one of its links
watch(
  () => route.fullPath,
  () => (open.value = false)
);
</script>

<template>
  <UPopover
    v-if="currentUser"
    v-model:open="open"
    :content="{ align: 'end', sideOffset: 12 }"
    :ui="{ content: 'bg-surface-elevated border-border w-88 rounded-xl border p-4 shadow-search' }"
  >
    <button
      type="button"
      class="focus-visible:outline-primary rounded-full focus-visible:outline-2 focus-visible:outline-offset-2"
      aria-label="Ouvrir le menu compte"
    >
      <UserAvatar :user="currentUser" small />
    </button>

    <template #content>
      <NavigationAccountMenu />
    </template>
  </UPopover>
</template>
