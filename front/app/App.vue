<script setup lang="ts">
// Global toaster configuration
const toaster = { expand: false };
</script>

<template>
  <UApp :toaster="toaster" :scroll-body="false">
    <main class="min-h-screen">
      <NuxtLayout>
        <NuxtPage />
      </NuxtLayout>
    </main>

    <NavigationFooter />
  </UApp>
</template>
