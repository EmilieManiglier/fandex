<script setup lang="ts">
import { Toaster } from '@yusufceng1z/ding-vue';
import { ROUTES } from './constants/routeNames';

const toasterLabels = { region: 'Notifications', dismiss: 'Fermer la notification' };

const route = useRoute();
const colorMode = useColorMode();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const { fetchFavorites } = useFavorites();

const isAuthRoute = computed(() => [ROUTES.login, ROUTES.register].includes(route.path));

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
    <div v-else class="fixed top-4 right-4 z-50">
      <ThemeToggle />
    </div>

    <main class="min-h-screen">
      <NuxtLayout>
        <NuxtPage />
      </NuxtLayout>
    </main>

    <NavigationFooter v-if="!isAuthRoute" />
  </UApp>
</template>
