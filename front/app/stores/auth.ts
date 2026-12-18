import { toast } from '@yusufceng1z/ding-vue';
import { defineStore } from 'pinia';
import { ROUTES } from '~/constants/routeNames';
import type { HiddenContent, User } from '~/types/user';

export const useAuthStore = defineStore('auth', () => {
  const currentUser = ref<User | null>(null);

  const userFullname = computed(() => (currentUser.value ? displayName(currentUser.value) : ''));

  async function getCurrentUser() {
    const { data } = await useApiFetch<User | null>('/users/me');

    // Token is invalid or user is not authenticated
    if (!data.value) currentUser.value = null;

    // User is authenticated, set the user data in the store
    currentUser.value = data.value as User;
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
          ...(profileData.removeAvatar ? { avatar_image: '' } : {})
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

  // Keeps the current email: the code sent to the new one can no longer be used
  async function cancelEmailChange() {
    try {
      await useApiFetchRaw()('/users/confirmation', { method: 'DELETE' });
      await getCurrentUser();
      return true;
    } catch {
      return false;
    }
  }

  // Called from a click: $fetch, as useFetch must only be used during setup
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
    cancelEmailChange,
    userFullname
  };
});
