<script setup lang="ts">
import type { DropdownMenuItem } from '@nuxt/ui';
import { ROUTES } from '~/constants/routeNames';

const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);
const config = useRuntimeConfig();

const items = computed<DropdownMenuItem[]>(() => [
  {
    label: 'Profil',
    icon: 'material-symbols-light:account-box',
    onSelect: () => navigateTo(ROUTES.profileIndex)
  },
  ...((currentUser.value?.admin && [
    {
      label: 'Dashboard Admin',
      icon: 'material-symbols-light:admin-panel-settings',
      onSelect: () => navigateTo(ROUTES.adminDashboard)
    },
    {
      label: 'Active Admin',
      icon: 'material-symbols-light:admin-panel-settings',
      onSelect: () => window.open(`${config.public.apiBaseUrl}/admin`, '_blank')
    }
  ]) ||
    []),
  {
    type: 'separator',
    color: 'primary'
  },
  {
    label: 'Déconnexion',
    icon: 'material-symbols-light:logout',
    color: 'error',
    onSelect: () => logoutUser()
  }
]);

async function logoutUser() {
  const { error } = await useApiFetch('/users/sign_out', { method: 'DELETE' });

  if (!error.value) {
    authStore.setCurrentUser(null);
    window.location.assign(ROUTES.login);
  }
}
</script>

<template>
  <UDropdownMenu
    :items="items"
    :content="{
      align: 'end',
      side: 'bottom',
      sideOffset: 8
    }"
    :ui="{
      content: 'w-48'
    }"
  >
    <UButton variant="link">
      <div class="flex shrink-0 items-center justify-start gap-2">
        <UAvatar :alt="userFullname" :src="currentUser?.avatar ?? undefined" size="lg" />

        <div class="flex flex-col items-start">
          <span class="max-w-14 truncate text-xs font-bold text-gray-200 md:max-w-full md:text-sm">
            {{ userFullname }}
          </span>
          <span class="text-xs text-gray-300">
            {{ currentUser?.admin ? 'Admin' : 'Utilisateur standard' }}
          </span>
        </div>
      </div>
    </UButton>
  </UDropdownMenu>
</template>
