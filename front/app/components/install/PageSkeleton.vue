<template>
  <div class="bg-surface flex min-h-0 flex-col gap-2 overflow-hidden p-2">
    <div class="flex items-center gap-1.5">
      <img src="/android-chrome-192x192.png" alt="" class="size-3.5 rounded-sm" />
      <span class="bg-primary/60 h-1.5 w-10 rounded-full" />
      <span class="ml-auto h-1.5 w-6 rounded-full bg-gray-600" />
    </div>
    <span class="h-2 w-3/4 rounded-full bg-gray-600" />
    <span class="h-1.5 w-1/2 rounded-full bg-gray-600/70" />
    <div class="grid grid-cols-3 gap-1.5">
      <span
        v-for="index in 6"
        :key="`poster-${index}`"
        class="from-primary-600 to-secondary-700 aspect-2/3 rounded bg-linear-to-br opacity-70"
      />
    </div>
  </div>
</template>
