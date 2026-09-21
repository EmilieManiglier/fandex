export type User = {
  readonly email: string;
  readonly admin: boolean;
  avatar: string | null;
  readonly created_at: string;
  firstname: string;
  lastname: string;
  username: string;
};
