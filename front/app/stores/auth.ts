import { defineStore } from 'pinia';
import type { User } from '~/types/user';

export const useAuthStore = defineStore('auth', () => {
  const currentUser = ref<User | null>(null);

  const userFullname = computed(() => {
    if (!currentUser.value || !currentUser.value.username) return '';
    if (!currentUser.value.firstname && !currentUser.value.lastname)
      return currentUser.value.username;
    return `${currentUser.value.firstname} ${currentUser.value.lastname}`;
  });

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
    avatarFile?: File | null;
  }) {
    const apiFetch = useApiFetchRaw();

    let body: FormData | Record<string, unknown>;

    if (profileData.avatarFile) {
      const formData = new FormData();
      formData.append('user[firstname]', profileData.firstname);
      formData.append('user[lastname]', profileData.lastname);
      formData.append('user[username]', profileData.username);
      formData.append('user[email]', profileData.email);
      formData.append('user[avatar_image]', profileData.avatarFile);
      body = formData;
    } else {
      body = {
        user: {
          firstname: profileData.firstname,
          lastname: profileData.lastname,
          username: profileData.username,
          email: profileData.email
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

  return {
    currentUser,
    setCurrentUser,
    getCurrentUser,
    updateProfile,
    userFullname
  };
});
