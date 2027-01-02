<script setup lang="ts">
import { Toaster } from '@yusufceng1z/ding-vue';
import AddToListModal from '~/components/list/AddToListModal.vue';

const toasterLabels = { region: 'Notifications', dismiss: 'Fermer la notification' };

const route = useRoute();
const colorMode = useColorMode();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { fetchFavorites } = useFavorites();
const { work: addToListWork, open: addToListOpen } = useAddToListModal();

// Auth pages have their own layout, without the header and the footer
const isAuthRoute = computed(() => route.meta.layout === 'auth');

onMounted(() => {
  if (currentUser.value) fetchFavorites();
});

watch(currentUser, (user) => {
  if (user) fetchFavorites();
});
</script>

<template>
  <UApp :scroll-body="false">
    <Toaster
      position="top-center"
      :theme="colorMode.value === 'light' ? 'light' : 'dark'"
      :labels="toasterLabels"
    />
    <NavigationHeader v-if="!isAuthRoute" />

    <main class="min-h-screen" :class="{ 'pt-[env(safe-area-inset-top)]': !isAuthRoute }">
      <NuxtLayout>
        <NuxtPage />
      </NuxtLayout>
    </main>

    <NavigationFooter v-if="!isAuthRoute" />

    <!-- Mounted on its first opening only: it then loads the lists each time it opens -->
    <AddToListModal
      v-if="currentUser && addToListWork"
      v-model:open="addToListOpen"
      :work="addToListWork"
    />

    <LegalTermsAcceptanceModal v-if="currentUser && !isAuthRoute" />
  </UApp>
</template>
