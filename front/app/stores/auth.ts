import { toast } from '@yusufceng1z/ding-vue';
import { defineStore } from 'pinia';
import { ROUTES } from '~/constants/routeNames';
import type { AvatarOptions, HiddenContent, User } from '~/types/user';

// An image goes as multipart, DiceBear options as JSON
function avatarBody(avatar: AvatarOptions | File) {
  if (!(avatar instanceof File)) return { user: { avatar_options: avatar } };

  const formData = new FormData();
  formData.append('user[avatar_image]', avatar);
  return formData;
}

export const useAuthStore = defineStore('auth', () => {
  const currentUser = ref<User | null>(null);

  const userFullname = computed(() => (currentUser.value ? displayName(currentUser.value) : ''));

  async function getCurrentUser() {
    if (import.meta.server) {
      const { data } = await useApiFetch<User | null>('/users/me');
      currentUser.value = data.value ?? null;
      return;
    }

    try {
      currentUser.value = await useApiFetchRaw()<User>('/users/me');
    } catch {
      currentUser.value = null;
    }
  }

  function setCurrentUser(userData: User | null) {
    currentUser.value = userData;
  }

  async function updateProfile(profileData: {
    firstname: string;
    lastname: string;
    username: string;
    email: string;
    showRealName: boolean;
    avatarFile?: File | null;
    // DiceBear avatar newly chosen, replacing the uploaded image if any
    avatarOptions?: AvatarOptions | null;
    removeAvatar?: boolean;
  }) {
    const apiFetch = useApiFetchRaw();

    let body: FormData | Record<string, unknown>;

    if (profileData.avatarFile) {
      const formData = new FormData();
      formData.append('user[firstname]', profileData.firstname);
      formData.append('user[lastname]', profileData.lastname);
      formData.append('user[username]', profileData.username);
      formData.append('user[email]', profileData.email);
      formData.append('user[show_real_name]', String(profileData.showRealName));
      formData.append('user[avatar_image]', profileData.avatarFile);
      body = formData;
    } else {
      body = {
        user: {
          firstname: profileData.firstname,
          lastname: profileData.lastname,
          username: profileData.username,
          email: profileData.email,
          show_real_name: profileData.showRealName,
          // An empty string tells ActiveStorage to purge the attachment
          ...(profileData.removeAvatar ? { avatar_image: '', avatar_options: null } : {}),
          ...(profileData.avatarOptions ? { avatar_options: profileData.avatarOptions } : {})
        }
      };
    }

    try {
      await apiFetch<User>('/users/profile', { method: 'PUT', body });
      await getCurrentUser();
      return true;
    } catch {
      return false;
    }
  }

  async function updatePassword(passwordData: {
    currentPassword: string;
    password: string;
    passwordConfirmation: string;
  }) {
    const apiFetch = useApiFetchRaw();

    try {
      await apiFetch<User>('/users/profile', {
        method: 'PUT',
        body: {
          user: {
            current_password: passwordData.currentPassword,
            password: passwordData.password,
            password_confirmation: passwordData.passwordConfirmation
          }
        }
      });
      return true;
    } catch {
      return false;
    }
  }

  // Returns the error message of the API, or null when saved
  async function updateHiddenContent(hiddenContent: HiddenContent): Promise<string | null> {
    const apiFetch = useApiFetchRaw();

    try {
      await apiFetch<User>('/users/profile', {
        method: 'PUT',
        body: { user: { hidden_content: hiddenContent } }
      });
      await getCurrentUser();
      return null;
    } catch (error) {
      const errors = (error as { data?: { errors?: Record<string, string[]> } }).data?.errors;
      const message = errors?.hidden_content?.[0];
      return message
        ? `Préférences de contenu : ${message}`
        : 'Impossible d’enregistrer vos préférences de contenu';
    }
  }

  async function updateReleaseEmailNotifications(enabled: boolean): Promise<boolean> {
    try {
      await useApiFetchRaw()('/users/profile', {
        method: 'PUT',
        body: { user: { release_email_notifications: enabled } }
      });
      await getCurrentUser();
      return true;
    } catch {
      return false;
    }
  }

  async function updateAvatar(avatar: AvatarOptions | File): Promise<boolean> {
    try {
      await useApiFetchRaw()('/users/profile', { method: 'PUT', body: avatarBody(avatar) });
      await getCurrentUser();
      return true;
    } catch {
      return false;
    }
  }

  async function cancelEmailChange() {
    try {
      await useApiFetchRaw()('/users/confirmation', { method: 'DELETE' });
      await getCurrentUser();
      return true;
    } catch {
      return false;
    }
  }

  async function deleteAccount(currentPassword: string): Promise<string | null> {
    try {
      await useApiFetchRaw()('/users', {
        method: 'DELETE',
        body: { user: { current_password: currentPassword } }
      });
      currentUser.value = null;
      return null;
    } catch (error) {
      const { statusCode, data } = error as {
        statusCode?: number;
        data?: { errors?: Record<string, string[]> };
      };
      if (statusCode === 401)
        return 'Votre session a expiré. Reconnectez-vous pour supprimer votre compte.';
      if (statusCode === 422 && data?.errors?.current_password) return 'Mot de passe incorrect';
      if (statusCode === 429) return 'Trop de tentatives. Veuillez réessayer dans une heure.';
      return 'Impossible de supprimer votre compte. Veuillez réessayer plus tard.';
    }
  }

  async function logout() {
    try {
      await useApiFetchRaw()('/users/sign_out', { method: 'DELETE' });
      currentUser.value = null;
      window.location.assign(ROUTES.login);
    } catch {
      toast.error('La déconnexion a échoué. Veuillez réessayer.');
    }
  }

  return {
    currentUser,
    setCurrentUser,
    logout,
    getCurrentUser,
    updateProfile,
    updatePassword,
    updateHiddenContent,
    updateReleaseEmailNotifications,
    updateAvatar,
    cancelEmailChange,
    deleteAccount,
    userFullname
  };
});
