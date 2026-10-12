<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

definePageMeta({ path: '/profil/mes-favoris', layout: 'profile-layout' });

const { favoritesList, isLoading: favoritesLoading } = useFavorites();
</script>

<template>
  <div class="max-lg:p-4">
    <div class="mt-10 mb-6 flex items-center justify-between gap-4">
      <h2 class="heading-3 font-bold">Mes favoris</h2>
      <span v-if="!favoritesLoading" class="text-sm text-gray-400">
        {{ favoritesList?.works?.length ?? 0 }}
        favori{{ (favoritesList?.works?.length ?? 0) > 1 ? 's' : '' }}
      </span>
    </div>

    <div
      v-if="favoritesList?.works && favoritesList.works.length"
      class="grid grid-cols-2 gap-x-4 gap-y-8 sm:grid-cols-3 md:grid-cols-4"
    >
      <WorkCard
        v-for="favorite in favoritesList?.works ?? []"
        :key="favorite.slug"
        :work="favorite"
      />
    </div>

    <div v-else class="border-border rounded-xl border border-dashed p-5 text-sm text-gray-300">
      <p>Ajoutez des œuvres à vos favoris pour les retrouver ici.</p>
      <UButton class="mt-4" :to="ROUTES.catalogue" trailing-icon="lucide:arrow-right">
        Voir le catalogue
      </UButton>
    </div>
  </div>
</template>
