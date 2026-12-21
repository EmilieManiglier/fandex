<script lang="ts" setup>
import { ROUTES } from '~/constants/routeNames';
import type { AppNotification } from '~/types/notification';
import { workTypeLabels } from '~/types/work';

const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);
const route = useRoute();
const {
  notifications,
  unreadCount,
  fetchNotifications,
  clearNotifications,
  markAsRead,
  markAllAsRead
} = useNotifications();

const open = ref(false);

const badgeLabel = computed(() => (unreadCount.value > 9 ? '9+' : String(unreadCount.value)));
const buttonLabel = computed(() =>
  unreadCount.value
    ? `Notifications, ${unreadCount.value} non lue${unreadCount.value > 1 ? 's' : ''}`
    : 'Notifications'
);

function syncNotifications() {
  if (currentUser.value) fetchNotifications();
  else clearNotifications();
}

// Client side only: during SSR the request would not carry the session cookies
onMounted(syncNotifications);
// The user object is replaced on every profile update: only a sign in or a sign out matters here
watch(() => currentUser.value?.username, syncNotifications);
// Refreshed on opening, so that a tab left open shows the releases of the day
watch(open, (isOpen) => isOpen && fetchNotifications());
watch(
  () => route.fullPath,
  () => (open.value = false)
);

function workUrl(notification: AppNotification) {
  return `${ROUTES.catalogue}/${notification.work.slug}`;
}
</script>

<template>
  <UPopover
    v-if="currentUser"
    v-model:open="open"
    :content="{ align: 'end', sideOffset: 12, collisionPadding: 16 }"
    :ui="{
      content:
        'bg-surface-elevated border-border shadow-search max-h-(--reka-popover-content-available-height) w-88 max-w-[calc(100vw-2rem)] overflow-y-auto overscroll-contain rounded-xl border'
    }"
  >
    <UButton
      color="neutral"
      variant="ghost"
      icon="lucide:bell"
      class="relative shrink-0"
      :ui="{ base: 'rounded-full w-12 h-12' }"
      :aria-label="buttonLabel"
    >
      <span
        v-if="unreadCount"
        class="bg-secondary text-ink absolute top-1 right-1 min-w-5 rounded-full px-1 text-center text-xs leading-5 font-bold"
        aria-hidden="true"
      >
        {{ badgeLabel }}
      </span>
    </UButton>

    <template #content>
      <div class="border-border flex items-center justify-between gap-4 border-b px-4 py-3">
        <h2 class="font-bold">Notifications</h2>
        <UButton v-if="unreadCount" variant="link" size="sm" class="px-0" @click="markAllAsRead">
          Tout marquer comme lu
        </UButton>
      </div>

      <p v-if="!notifications.length" class="p-3 text-center text-sm text-pretty text-gray-300">
        Aucune nouvelle notification. Vous serez prévenu ici dès qu’une œuvre de vos listes sortira.
      </p>

      <ul v-else class="divide-border divide-y">
        <li v-for="notification in notifications" :key="notification.id">
          <NuxtLink
            :to="workUrl(notification)"
            class="hover:bg-surface-light focus-visible:bg-surface-light flex items-center gap-3 px-4 py-3 outline-none"
            @click="markAsRead(notification)"
          >
            <span class="h-15 w-10 shrink-0 overflow-hidden rounded-md">
              <WorkPoster
                :src="notification.work.poster"
                alt=""
                width="40"
                height="60"
                loading="lazy"
                class="h-full w-full object-cover"
              />
            </span>

            <span class="min-w-0 grow">
              <span class="block text-xs text-gray-300">
                {{ workTypeLabels[notification.work.work_type] }} ·
                {{ releaseDateLabel(notification.released_on) }}
              </span>
              <span class="block truncate text-sm font-bold">
                {{ notificationWorkTitle(notification) }}
              </span>
            </span>
            <span class="bg-primary size-2 shrink-0 rounded-full" aria-hidden="true" />
          </NuxtLink>
        </li>
      </ul>
    </template>
  </UPopover>
</template>
