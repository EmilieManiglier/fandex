<script setup lang="ts">
import type { User } from '~/types/user';

// Compact: small avatar used as an icon (mobile tab bar)
const { user, compact = false } = defineProps<{ user: User; compact?: boolean }>();
</script>

<template>
  <div class="relative shrink-0">
    <UAvatar
      :alt="user.username"
      :src="user.avatar ?? undefined"
      size="lg"
      :ui="compact ? { root: 'size-7 min-w-0 min-h-0 text-xs border' } : undefined"
    />
    <div
      v-if="user.admin"
      class="bg-secondary flex-center-center absolute z-20 rounded-full"
      :class="compact ? '-right-1.5 -bottom-1 size-4' : '-right-1 -bottom-1 size-5'"
      title="Administrateur"
    >
      <UIcon name="lucide:shield-user" class="text-ink" :class="{ 'size-3': compact }" />
      <span class="sr-only">Administrateur</span>
    </div>
  </div>
</template>
