<script lang="ts" setup>
const searchTerm = ref('');
</script>

<template>
  <section class="mb-12">
    <h2 class="heading-3 mb-12 font-bold">04. Éléments de catalogue (Recherche, Tags, Profil)</h2>

    <div class="bg-surface-elevated border-border rounded-lg border p-4">
      <p class="mb-6 text-sm font-bold text-gray-300 uppercase">Barre de recherche</p>

      <label>
        <span class="sr-only">Rechercher un film, une série, un animé ou un manga</span>
        <UInput
          v-model="searchTerm"
          placeholder="Rechercher un film, une série, un animé, un manga..."
          icon="lucide:search"
          name="search"
          class="w-full"
          :ui="{ base: 'pl-10!', leadingIcon: 'text-gray-300' }"
        />
      </label>

      <div class="flex flex-wrap items-center gap-12">
        <div class="flex flex-col">
          <p class="mt-12 mb-6 text-sm font-bold text-gray-300 uppercase">
            Avatar utilisateur . Fallback (Initials)
          </p>

          <div class="flex items-center gap-2">
            <UAvatar alt="Media Catalog" />
            <div class="flex flex-col">
              <span class="font-bold text-gray-200">Media Catalog</span>
              <span class="text-xs text-gray-300">Utilisateur standard</span>
            </div>
          </div>
        </div>

        <div class="flex flex-col">
          <p class="mt-12 mb-6 text-sm font-bold text-gray-300 uppercase">
            Avatar utilisateur . Image
          </p>

          <div class="flex items-center gap-2">
            <UAvatar alt="Media Catalog" src="https://i.pravatar.cc/300" />
            <div class="flex flex-col">
              <span class="font-bold text-gray-200">Media Catalog</span>
              <span class="text-xs text-gray-300">Admin</span>
            </div>
          </div>
        </div>
      </div>

      <p class="mt-12 mb-6 text-sm font-bold text-gray-300 uppercase">Tags</p>
      <div class="flex flex-wrap gap-4">
        <UBadge>Film</UBadge>
        <UBadge color="secondary">Série</UBadge>
        <UBadge color="warning">Animé</UBadge>
        <UBadge color="purple">Manga</UBadge>
      </div>
    </div>
  </section>
</template>
