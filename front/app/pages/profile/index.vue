<script setup lang="ts">
const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);

definePageMeta({ path: '/profil', layout: 'profile-layout' });
</script>

<template>
  <h2 class="title-lg mt-10 mb-6">Informations personnelles</h2>

  <!-- TODO: Add edit profile form -->
  <div class="rounded-xl border border-border p-6">
    <div class="flex items-center gap-4 mb-10">
      <UAvatar :alt="userFullname" class="w-20 h-20 shrink-0 text-2xl" />
      <div>
        <p class="font-bold title-md">Avatar</p>
        <p class="text-description text-sm">Image de profil publique</p>
      </div>
    </div>

    <div class="flex flex-col gap-6">
      <div class="flex items-center justify-between gap-4 pb-4 border-b border-(--color-border)/80">
        <p class="font-bold">Prénom</p>
        <p class="text-description">{{ currentUser?.firstname ?? '-' }}</p>
      </div>
      <div class="flex items-center justify-between gap-4 pb-4 border-b border-(--color-border)/80">
        <p class="font-bold">Nom</p>
        <p class="text-description">{{ currentUser?.lastname ?? '-' }}</p>
      </div>
      <div class="flex items-center justify-between gap-4 pb-4 border-b border-(--color-border)/80">
        <p class="font-bold">Nom d'utilisateur</p>
        <p class="text-description">{{ currentUser?.username ?? '-' }}</p>
      </div>
      <div class="flex items-center justify-between gap-4">
        <p class="font-bold">Email</p>
        <p class="text-description">{{ currentUser?.email ?? '-' }}</p>
      </div>
    </div>
  </div>
</template>
