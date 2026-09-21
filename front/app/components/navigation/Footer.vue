<template>
  <footer class="app-container flex flex-col justify-between gap-6 max-lg:pb-24 lg:flex-row">
    <div>
      <NuxtLink to="/" class="font-title text-lg font-bold lg:text-2xl">Fandex</NuxtLink>
      <p class="mt-2 text-sm text-gray-300">
        Votre catalogue multimédia à portée de main à tout moment.
      </p>
    </div>

    <div class="text-secondary flex items-center gap-1 text-sm font-bold uppercase">
      Films
      <UIcon name="lucide:dot" class="h-4 w-4" />
      Séries
      <UIcon name="lucide:dot" class="h-4 w-4" />
      Animés
      <UIcon name="lucide:dot" class="h-4 w-4" />
      Mangas
    </div>
  </footer>

  <p class="app-container border-t border-gray-600 py-6 text-xs text-gray-300">
    &copy; {{ new Date().getFullYear() }} Fandex. Tous droits réservés.
  </p>
</template>
