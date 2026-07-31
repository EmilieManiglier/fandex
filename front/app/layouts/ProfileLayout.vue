<script setup lang="ts">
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
  switch (route.path) {
    case '/profil/mes-favoris':
      return PROFILE_TABS.favorites;
    case '/profil/mes-listes':
      return PROFILE_TABS.lists;
    default:
      return PROFILE_TABS.info;
  }
});

const navigateToTab = (tabValue: string) => {
  switch (tabValue) {
    case PROFILE_TABS.favorites:
      router.push('/profil/mes-favoris');
      break;
    case PROFILE_TABS.lists:
      router.push('/profil/mes-listes');
      break;
    default:
      router.push('/profil');
      break;
  }
};
</script>

<template>
  <div v-if="currentUser" class="p-6 lg:p-12">
    <div class="flex gap-4 items-center mb-12">
      <UAvatar :alt="userFullname" class="w-20 h-20 shrink-0 text-2xl" />

      <div>
        <h1 class="title-xl">{{ userFullname }}</h1>
        <p>@{{ currentUser.username }}</p>
      </div>
    </div>

    <div class="relative flex gap-4 pb-2 border-b border-(--color-border)/80">
      <UButton
        v-for="tab in profileTabs"
        variant="link"
        :key="tab.value"
        :class="[
          'text-(--color-description) hover:text-primary transition-colors relative',
          activeTab === tab.value && 'text-primary'
        ]"
        @click="navigateToTab(tab.value)"
      >
        <UIcon :name="tab.icon" class="w-5 h-5" />
        {{ tab.label }}
        <div
          :class="[
            'absolute -bottom-2 left-0 h-0.5 bg-primary transition-all duration-300 ease-out',
            activeTab === tab.value ? 'w-full' : 'w-0'
          ]"
        />
      </UButton>
    </div>

    <slot />
  </div>
</template>
