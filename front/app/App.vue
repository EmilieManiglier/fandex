<script setup lang="ts">
// Global toaster configuration
const toaster = { expand: false };
</script>

<template>
  <UApp :toaster="toaster" :scroll-body="false">
    <Header />

    <main class="min-h-screen pt-18">
      <NuxtLayout>
        <NuxtPage />
      </NuxtLayout>
    </main>
  </UApp>
</template>
