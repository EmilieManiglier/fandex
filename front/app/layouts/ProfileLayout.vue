<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Profil',
  ogTitle: 'Fandex - Profil',
  description:
    'Définissez vos préférences, retrouvez vos listes et suivez vos oeuvres préférées sur Fandex.',
  ogDescription:
    'Définissez vos préférences, retrouvez vos listes et suivez vos oeuvres préférées sur Fandex.'
});

const authStore = useAuthStore();
const { currentUser, userFullname } = storeToRefs(authStore);
const route = useRoute();
const router = useRouter();

const PROFILE_TABS = {
  info: 'info',
  favorites: 'favorites',
  lists: 'lists'
} as const;

const profileTabs = computed(() => [
  {
    label: 'Mes informations',
    icon: 'line-md:account-small',
    value: PROFILE_TABS.info
  },
  {
    label: 'Mes favoris',
    icon: 'lineicons:heart',
    value: PROFILE_TABS.favorites
  },
  {
    label: 'Mes listes',
    icon: 'lineicons:list',
    value: PROFILE_TABS.lists
  }
]);

const activeTab = computed(() => {
  switch (route.name) {
    case 'profile-Favorites':
      return PROFILE_TABS.favorites;
    case 'profile-lists':
    case 'profile-lists-listName':
      return PROFILE_TABS.lists;
    default:
      return PROFILE_TABS.info;
  }
});

const navigateToTab = (tabValue: string) => {
  switch (tabValue) {
    case PROFILE_TABS.favorites:
      router.push(ROUTES.profileFavorites);
      break;
    case PROFILE_TABS.lists:
      router.push(ROUTES.profileLists);
      break;
    default:
      router.push(ROUTES.profileIndex);
      break;
  }
};
</script>

<template>
  <div v-if="currentUser" class="p-6 lg:p-12">
    <div class="mb-12 flex items-center gap-4">
      <UAvatar :alt="userFullname" class="h-20 w-20 shrink-0 text-2xl" />

      <div>
        <h1 class="title-xl">{{ userFullname }}</h1>
        <p>@{{ currentUser.username }}</p>
      </div>
    </div>

    <div class="relative flex gap-4 border-b border-(--color-border)/80 pb-2">
      <UButton
        v-for="tab in profileTabs"
        variant="link"
        :key="tab.value"
        :class="[
          'hover:text-primary relative text-(--color-description) transition-colors',
          activeTab === tab.value && 'text-primary'
        ]"
        @click="navigateToTab(tab.value)"
      >
        <UIcon :name="tab.icon" class="hidden h-5 w-5 md:block" />
        {{ tab.label }}
        <div
          :class="[
            'bg-primary absolute -bottom-2 left-0 h-0.5 transition-all duration-300 ease-out',
            activeTab === tab.value ? 'w-full' : 'w-0'
          ]"
        />
      </UButton>
    </div>

    <slot />
  </div>
</template>
