<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';

// Account menu content, shared by the mobile bottom sheet and the desktop avatar dropdown

const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);
const colorMode = useColorMode();

const adminLinks = [
  {
    to: ROUTES.adminWorksNew,
    label: 'Ajouter un média',
    description: 'Film, série, animé, manga…',
    icon: 'lucide:plus'
  },
  { to: ROUTES.adminDashboard, label: 'Tableau de bord', icon: 'lucide:layout-dashboard' },
  { to: ROUTES.adminWorks, label: 'Gérer les médias', icon: 'lucide:clapperboard' }
];

const personalLinks = [
  { to: ROUTES.profileFavorites, label: 'Mes favoris', icon: 'lucide:heart' },
  { to: ROUTES.profileStatistics, label: 'Mes statistiques', icon: 'lucide:chart-pie' },
  { to: ROUTES.profilePreferences, label: 'Mes préférences', icon: 'lucide:settings' },
  { to: ROUTES.profileSecurity, label: 'Sécurité et données', icon: 'lucide:shield-check' }
];

const themeOptions = [
  { value: 'light', label: 'Clair', icon: 'lucide:sun' },
  { value: 'dark', label: 'Sombre', icon: 'lucide:moon' },
  { value: 'system', label: 'Auto', icon: 'lucide:monitor-smartphone' }
];
</script>

<template>
  <div v-if="currentUser" class="flex flex-col gap-6 xl:gap-4">
    <NuxtLink
      :to="ROUTES.profileIndex"
      class="border-border bg-surface-light flex items-center gap-3 rounded-xl border p-3"
    >
      <UserAvatar :user="currentUser" />

      <div class="min-w-0 grow">
        <p class="truncate font-bold">{{ userFullname }}</p>
        <p class="text-sm text-gray-300">
          {{ currentUser.admin ? 'Administrateur' : `@${currentUser.username}` }}
        </p>
      </div>

      <span class="text-primary flex shrink-0 items-center gap-1 text-sm font-semibold">
        Mon profil
        <UIcon name="lucide:chevron-right" class="size-4" />
      </span>
    </NuxtLink>

    <section v-if="currentUser.admin" aria-labelledby="account-sheet-admin">
      <h2
        id="account-sheet-admin"
        class="mb-2 text-xs font-bold tracking-wider text-gray-300 uppercase"
      >
        Administration
      </h2>

      <NuxtLink
        :to="adminLinks[0]!.to"
        class="bg-primary-strong hover:bg-primary-strong-hover mb-2 flex items-center gap-3 rounded-xl p-3 text-white"
      >
        <span class="flex-center-center size-10 shrink-0 rounded-full bg-white/15">
          <UIcon :name="adminLinks[0]!.icon" class="size-5" />
        </span>
        <span>
          <span class="block font-bold">{{ adminLinks[0]!.label }}</span>
          <span class="block text-sm text-white/80">{{ adminLinks[0]!.description }}</span>
        </span>
      </NuxtLink>

      <ul class="grid grid-cols-2 gap-2">
        <li v-for="link in adminLinks.slice(1)" :key="link.to">
          <NuxtLink
            :to="link.to"
            class="border-border bg-surface-light flex h-full items-center gap-2 rounded-xl border p-3 text-sm font-semibold"
          >
            <UIcon :name="link.icon" class="size-5 shrink-0 text-gray-300" />
            {{ link.label }}
          </NuxtLink>
        </li>
      </ul>
    </section>

    <section aria-labelledby="account-sheet-personal">
      <h2
        id="account-sheet-personal"
        class="mb-2 text-xs font-bold tracking-wider text-gray-300 uppercase"
      >
        Mon espace
      </h2>

      <ul class="border-border bg-surface-light divide-border divide-y rounded-xl border">
        <li v-for="link in personalLinks" :key="link.to">
          <NuxtLink :to="link.to" class="flex items-center gap-3 p-3 text-sm">
            <UIcon :name="link.icon" class="size-5 shrink-0 text-gray-300" />
            <span class="grow">{{ link.label }}</span>
            <UIcon name="lucide:chevron-right" class="size-4 text-gray-400" />
          </NuxtLink>
        </li>
      </ul>
    </section>

    <section aria-labelledby="account-sheet-theme">
      <h2
        id="account-sheet-theme"
        class="mb-2 text-xs font-bold tracking-wider text-gray-300 uppercase"
      >
        Apparence
      </h2>

      <!-- The stored theme is only known client side -->
      <ClientOnly>
        <div
          class="border-border bg-surface-light grid grid-cols-3 gap-1 rounded-xl border p-1"
          role="group"
          aria-labelledby="account-sheet-theme"
        >
          <button
            v-for="option in themeOptions"
            :key="option.value"
            type="button"
            :aria-pressed="colorMode.preference === option.value"
            class="flex items-center justify-center gap-2 rounded-lg py-2 text-sm transition-colors"
            :class="
              colorMode.preference === option.value
                ? 'bg-primary-strong font-bold text-white'
                : 'text-gray-300'
            "
            @click="colorMode.preference = option.value"
          >
            <UIcon :name="option.icon" class="size-4" />
            {{ option.label }}
          </button>
        </div>
      </ClientOnly>
    </section>

    <!-- Kept apart at the bottom to avoid accidental taps -->
    <UButton
      color="error"
      variant="outline"
      icon="lucide:log-out"
      block
      class="mt-2 w-full"
      @click="authStore.logout"
    >
      Se déconnecter
    </UButton>
  </div>
</template>
