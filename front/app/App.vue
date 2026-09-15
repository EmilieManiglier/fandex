<script setup lang="ts">
import { ROUTES } from './constants/routeNames';

// Global toaster configuration
const toaster = { expand: false, progress: false };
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
