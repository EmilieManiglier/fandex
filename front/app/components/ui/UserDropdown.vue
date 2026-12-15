<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);

async function logoutUser() {
  const { error } = await useApiFetch('/users/sign_out', { method: 'DELETE' });

  if (!error.value) {
    authStore.setCurrentUser(null);
    window.location.assign(ROUTES.login);
  }
}
</script>

<template>
  <div v-if="currentUser" class="flex shrink-0 items-center justify-start gap-2">
    <div class="relative">
      <UAvatar :alt="currentUser.username" :src="currentUser?.avatar ?? undefined" size="lg" />
      <div
        v-if="currentUser.admin"
        class="bg-secondary flex-center-center absolute -right-1 -bottom-1 z-20 h-5 w-5 rounded-full"
      >
        <UIcon name="lucide:shield-user" class="text-ink" />
      </div>
    </div>

    <div class="flex flex-col items-start">
      <span class="max-w-14 truncate text-xs font-bold text-gray-200 md:max-w-full md:text-sm">
        {{ currentUser.username }}
      </span>

      <UButton color="error" variant="ghost" size="xs" @click="logoutUser" :ui="{ base: 'px-0' }">
        Se déconnecter
      </UButton>
    </div>
  </div>
</template>
