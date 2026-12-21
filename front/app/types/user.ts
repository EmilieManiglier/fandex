import type { WorkType } from './work';

// Language groups of the content: any other original language falls in 'other'
export type ContentLanguage = 'en' | 'fr' | 'ko' | 'ja' | 'other';

// Language groups the user does not want to see, by work type. A work type absent from it is fully visible
export type HiddenContent = Partial<Record<WorkType, ContentLanguage[]>>;

// DiceBear "initial-face" avatar chosen by the user, the initial being the one of the username
export type AvatarOptions = {
  eyes_variant: string;
  background_color: string;
};

export type User = {
  readonly email: string;
  readonly admin: boolean;
  avatar: string | null;
  // Set when the avatar is a DiceBear one, null when it is an uploaded image or none
  avatar_options: AvatarOptions | null;
  readonly created_at: string;
  firstname: string | null;
  hidden_content: HiddenContent;
  lastname: string | null;
  // Whether the firstname and lastname are published to the other users
  show_real_name: boolean;
  // Whether the releases of the listed works are sent by email after a while without visit
  release_email_notifications: boolean;
  username: string;
  // New email chosen on the profile, waiting for its confirmation code (empty when none)
  readonly unconfirmed_email: string;
  // When the last confirmation code was sent
  readonly confirmation_sent_at: string;
};

// Fields of another user exposed by the API (e.g. a comment author): the real name only if published
export type PublicUser = Pick<User, 'username' | 'avatar'> &
  Partial<Pick<User, 'firstname' | 'lastname'>>;
