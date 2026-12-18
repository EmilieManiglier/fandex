import type { WorkType } from './work';

// Language groups of the content: any other original language falls in 'other'
export type ContentLanguage = 'en' | 'fr' | 'ko' | 'ja' | 'other';

// Language groups the user does not want to see, by work type. A work type absent from it is fully visible
export type HiddenContent = Partial<Record<WorkType, ContentLanguage[]>>;

export type User = {
  readonly email: string;
  readonly admin: boolean;
  avatar: string | null;
  readonly created_at: string;
  firstname: string;
  hidden_content: HiddenContent;
  lastname: string;
  username: string;
};

// Fields of another user exposed by the API (e.g. a comment author)
export type PublicUser = Pick<User, 'username' | 'avatar'>;
