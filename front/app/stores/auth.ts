import { defineStore } from 'pinia';
import type { User } from '~/types/user';

export const useAuthStore = defineStore('auth', () => {
  const currentUser = ref<User | null>(null);

  const userFullname = computed(() => {
    if (!currentUser.value) return '';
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

  return {
    currentUser,
    setCurrentUser,
    getCurrentUser,
    userFullname
  };
});
