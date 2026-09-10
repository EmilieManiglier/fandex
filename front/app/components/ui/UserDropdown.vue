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
      onSelect: () => navigateTo(ROUTES.adminWorks)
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
    v-if="currentUser"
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
      <UAvatar
        :alt="userFullname"
        :src="currentUser?.avatar ?? undefined"
        size="lg"
        class="uppercase"
      />
    </UButton>
  </UDropdownMenu>
</template>
