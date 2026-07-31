<script setup lang="ts">
definePageMeta({ path: '/profil/mes-favoris', layout: 'profile-layout' });

const {
  fetchFavorites,
  isAuthenticated,
  favoritesList,
  isLoading: favoritesLoading
} = useFavorites();

onMounted(() => {
  if (isAuthenticated.value) fetchFavorites();
});
</script>

<template>
  <h2 class="title-lg mt-10 mb-6">
    Mes favoris
    <span v-if="!favoritesLoading">({{ favoritesList?.works?.length ?? 0 }})</span>
  </h2>

  <div class="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-4 max-w-5xl">
    <WorkCard
      v-for="favorite in favoritesList?.works ?? []"
      :key="favorite.slug"
      :work="favorite"
    />
  </div>
</template>
