<script setup lang="ts">
import { ROUTES } from './constants/routeNames';

type ToasterPosition = 'top-right' | 'top-left' | 'bottom-right' | 'bottom-left';

// Global toaster configuration
const toaster = {
  position: 'top-right' as ToasterPosition,
  expand: false,
  progress: false,
  duration: 3000
};
const route = useRoute();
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
  <UApp :toaster="toaster" :scroll-body="false">
    <NavigationHeader v-if="!isAuthRoute" />

    <main class="min-h-screen">
      <NuxtLayout>
        <NuxtPage />
      </NuxtLayout>
    </main>

    <NavigationFooter v-if="!isAuthRoute" />
  </UApp>
</template>
