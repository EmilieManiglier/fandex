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

  <div class="grid max-w-5xl grid-cols-2 gap-4 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5">
    <WorkCard
      v-for="favorite in favoritesList?.works ?? []"
      :key="favorite.slug"
      :work="favorite"
    />
  </div>
</template>
