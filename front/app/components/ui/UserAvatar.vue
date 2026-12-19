<script setup lang="ts">
import type { User } from '~/types/user';

const {
  user,
  compact = false,
  small = false
} = defineProps<{ user: User; compact?: boolean; small?: boolean }>();

const avatarUi = computed(() => {
  if (compact) return { root: 'size-7 min-w-0 min-h-0 text-xs border' };
  if (small) return { root: 'size-10 min-w-10 min-h-10' };

  return undefined;
});
</script>

<template>
  <div class="relative shrink-0">
    <UAvatar
      :alt="user.username"
      :text="nameInitials(user.username)"
      :src="user.avatar ?? undefined"
      size="lg"
      :ui="avatarUi"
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
