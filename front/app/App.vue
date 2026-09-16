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

const isAuthRoute = computed(() => [ROUTES.login, ROUTES.register].includes(route.path));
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
