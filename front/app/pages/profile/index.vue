<script setup lang="ts">
import ProfileEditForm from '~/pages/profile/-components/ProfileEditForm.vue';

const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);

definePageMeta({ path: '/profil', layout: 'profile-layout' });

const showEditForm = ref(false);

function handleEditProfile() {
  showEditForm.value = true;
}
</script>

<template>
  <h2 class="title-lg mt-10 mb-6">Informations personnelles</h2>

  <div class="border-border rounded-xl border p-6 xl:max-w-6xl">
    <div class="mb-10 flex items-start justify-between gap-4">
      <div class="flex items-center gap-4">
        <UAvatar
          :alt="userFullname"
          :src="currentUser?.avatar ?? undefined"
          class="h-20 w-20 shrink-0 text-2xl"
        />
        <div>
          <p class="title-md font-bold">Avatar</p>
          <p class="text-description text-sm">Image de profil publique</p>
        </div>
      </div>

      <UButton
        icon="lucide:pen"
        variant="ghost"
        :ui="{ leadingIcon: 'w-4 h-4' }"
        @click="handleEditProfile"
      >
        Éditer
      </UButton>
    </div>

    <div class="flex flex-col gap-6">
      <div class="flex items-center justify-between gap-4 border-b border-(--color-border)/80 pb-4">
        <p class="font-bold">Prénom</p>
        <p class="text-description">{{ currentUser?.firstname ?? '-' }}</p>
      </div>
      <div class="flex items-center justify-between gap-4 border-b border-(--color-border)/80 pb-4">
        <p class="font-bold">Nom</p>
        <p class="text-description">{{ currentUser?.lastname ?? '-' }}</p>
      </div>
      <div class="flex items-center justify-between gap-4 border-b border-(--color-border)/80 pb-4">
        <p class="font-bold">Nom d'utilisateur</p>
        <p class="text-description">{{ currentUser?.username ?? '-' }}</p>
      </div>
      <div class="flex items-center justify-between gap-4">
        <p class="font-bold">Email</p>
        <p class="text-description">{{ currentUser?.email ?? '-' }}</p>
      </div>
    </div>
  </div>

  <ProfileEditForm v-model:open="showEditForm" />
</template>
