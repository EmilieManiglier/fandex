<script lang="ts" setup>
// Date on which an admin checked the number of episodes or chapters, which changes for an ongoing work
const { date } = defineProps<{ date: string }>();

// A YYYY-MM-DD date, formatted in UTC so that the server and the browser render the same day
const formattedDate = computed(() =>
  new Date(date).toLocaleDateString('fr-FR', { timeZone: 'UTC' })
);
</script>

<template>
  <span class="inline-flex items-center gap-1 text-gray-400">
    (au {{ formattedDate }})
    <UPopover :content="{ side: 'top', sideOffset: 6 }">
      <UButton
        color="neutral"
        variant="ghost"
        size="xs"
        icon="lucide:info"
        class="-m-1 p-1 text-gray-400"
        aria-label="Pourquoi cette date ?"
      />

      <template #content>
        <p class="max-w-64 p-3 text-xs whitespace-normal text-gray-300">
          Ce nombre peut évoluer pour une œuvre en cours de diffusion ou de publication. Il était à
          jour à cette date.
        </p>
      </template>
    </UPopover>
  </span>
</template>
