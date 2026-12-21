import type { AppNotification, NotificationsResponse } from '~/types/notification';

// Unread notifications of the current user (e.g. releases of the works of their lists), shared by the whole
// app: a notification leaves the list once read
export const useNotifications = () => {
  const notifications = useState<AppNotification[]>('notifications', () => []);
  const unreadCount = useState<number>('notificationsUnreadCount', () => 0);
  // Incremented on every change, so that a fetch answered after a newer change (another fetch, a notification
  // read meanwhile) is ignored. Shared by the whole app, client side only (never during SSR)
  const version = useState<number>('notificationsVersion', () => 0);
  const apiFetch = useApiFetchRaw();

  async function fetchNotifications() {
    const fetchVersion = ++version.value;

    try {
      const data = await apiFetch<NotificationsResponse>('/notifications');
      if (fetchVersion !== version.value) return;

      notifications.value = data.notifications;
      unreadCount.value = data.unread_count;
    } catch {
      // The bell stays as it was: notifications are not worth an error message
    }
  }

  function clearNotifications() {
    version.value += 1;
    notifications.value = [];
    unreadCount.value = 0;
  }

  // Optimistic: the user is already leaving for the page of the work. Put back as it was if the API fails
  async function markAsRead(notification: AppNotification) {
    const previous = { notifications: notifications.value, unreadCount: unreadCount.value };
    version.value += 1;
    notifications.value = notifications.value.filter(({ id }) => id !== notification.id);
    unreadCount.value = Math.max(unreadCount.value - 1, 0);

    try {
      await apiFetch(`/notifications/${notification.id}`, { method: 'PATCH' });
    } catch {
      notifications.value = previous.notifications;
      unreadCount.value = previous.unreadCount;
    }
  }

  async function markAllAsRead() {
    const previous = { notifications: notifications.value, unreadCount: unreadCount.value };
    clearNotifications();

    try {
      await apiFetch('/notifications/read_all', { method: 'POST' });
    } catch {
      notifications.value = previous.notifications;
      unreadCount.value = previous.unreadCount;
    }
  }

  return {
    notifications,
    unreadCount,
    fetchNotifications,
    clearNotifications,
    markAsRead,
    markAllAsRead
  };
};
