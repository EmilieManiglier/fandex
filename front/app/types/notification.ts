import type { WorkType } from './work';

export type NotificationKind = 'release';

export type AppNotification = {
  readonly id: number;
  readonly kind: NotificationKind;
  // Day the work came out (YYYY-MM-DD)
  readonly released_on: string;
  readonly created_at: string;
  read: boolean;
  readonly work: {
    slug: string;
    title: string;
    work_type: WorkType;
    poster: string | null;
    season_number: number | null;
    // Title of the main work, when the released work is one of its seasons
    parent_title: string | null;
  };
};

export type NotificationsResponse = {
  notifications: AppNotification[];
  unread_count: number;
};
