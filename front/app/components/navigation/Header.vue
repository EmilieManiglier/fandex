<script lang="ts" setup>
import { storeToRefs } from 'pinia';
import { ROUTES } from '~/constants/routeNames';
import { useAuthStore } from '~/stores/auth';

const route = useRoute();
const router = useRouter();
const authStore = useAuthStore();
const { currentUser } = storeToRefs(authStore);

const mobileMenuOpen = ref(false);
const searchTerm = ref('');

const navLinks = [
  { to: ROUTES.catalogue, label: 'Catalogue', icon: 'arcticons:emoji-movie-camera' },
  { to: ROUTES.profileLists, label: 'Mes listes', icon: 'arcticons:fiitjee-recorded-lectures' }
];

const homeLinks = [
  { to: ROUTES.catalogue, label: 'Découvrir' },
  { to: ROUTES.login, label: 'Se connecter' }
];

const links = computed(() => (currentUser.value ? navLinks : homeLinks));

const handleMenuClick = () => {
  mobileMenuOpen.value = !mobileMenuOpen.value;

  // Prevent scrolling inside page when menu is open
  document.body.style.overflow = mobileMenuOpen.value ? 'hidden' : 'auto';
};

const closeMenu = () => {
  if (mobileMenuOpen.value) {
    mobileMenuOpen.value = false;
    document.body.style.overflow = 'auto';
  }
};

const isLinkActive = (path: string) => route.path.startsWith(path);

const handleSearch = () => {
  const search = searchTerm.value.trim();

  if (!search) return;

  if (route.path !== ROUTES.catalogue) {
    // Go to cata page with query
    router.push({ path: ROUTES.catalogue, query: { search } });
  } else {
    // Already on search page, just update query
    router.push({ query: { ...route.query, search }, replace: true });
  }

  searchTerm.value = '';
  closeMenu();
};
</script>

<template>
  <header class="bg-surface-elevated fixed top-0 right-0 left-0 z-50" v-click-outside="closeMenu">
    <nav class="navbar max-w-screen" :class="{ 'nav-active': mobileMenuOpen }">
      <NuxtLink :to="ROUTES.home" class="logo font-title"> Fandex </NuxtLink>

      <div class="nav-actions">
        <UForm class="hidden w-full grow items-center lg:flex" @submit.prevent="handleSearch">
          <UInput
            v-model="searchTerm"
            placeholder="Rechercher un film, une série, un animé..."
            trailing-icon="lets-icons:search-alt-duotone-line"
            class="w-full"
          />
        </UForm>

        <ul class="nav-menu lg:pr-4">
          <li v-for="link in links" :key="link.to" class="w-full lg:w-fit">
            <NuxtLink
              :to="link.to"
              class="nav-link"
              :class="{ active: isLinkActive(link.to) }"
              @click="closeMenu"
            >
              {{ link.label }}
            </NuxtLink>
          </li>
          <li v-if="!currentUser">
            <UButton :to="ROUTES.register" trailing-icon="lucide:arrow-up-right">
              Créer un compte
            </UButton>
          </li>
        </ul>

        <UserDropdown v-if="currentUser" />

        <button type="button" class="nav-toggle" @click="handleMenuClick">
          <div class="hamburger">
            <span></span>
            <span></span>
            <span></span>
          </div>
        </button>
      </div>
    </nav>
  </header>
</template>

<style>
/* Blur main content when mobile menu is open to enhance focus */
header:has(.nav-active) + main {
  filter: blur(0.25rem);
  pointer-events: none; /* Prevent interaction with main content when menu is open */
}
</style>

<style scoped>
.logo {
  font-size: 1.1rem;
  font-weight: 700;
  color: var(--color-gray-200);
  text-decoration: none;
  text-transform: uppercase;
  letter-spacing: 2px;
  position: relative;
  display: block;
  transition: all 0.2s ease-in-out;

  @media (min-width: 768px) {
    font-size: 1.5rem;
  }

  &:hover {
    transform: translateY(-2px);

    &::after {
      transform: scaleX(1);
      transform-origin: left;
    }
  }

  &::after {
    content: '';
    position: absolute;
    width: 100%;
    height: 2px;
    background: var(--color-gray-200);
    bottom: -4px;
    left: 0;
    transform: scaleX(0);
    transform-origin: right;
    transition: transform 0.2s ease-in-out;
  }
}

.navbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 1rem;
  padding: 1rem 2rem;
  backdrop-filter: var(--glass-effect);
  border-bottom: 1px solid var(--color-border);
}

/* Navigation Menu */
.nav-actions {
  display: flex;
  align-items: center;
  justify-content: flex-end;
  gap: 1rem;
  width: 100%;
}

.nav-link {
  color: var(--color-text);
  text-decoration: none;
  font-weight: 500;
  font-size: 0.9rem;
  padding: 0.25rem;
  border-radius: 0.75rem;
  position: relative;
  width: 100%;
  display: block;

  &:hover {
    &::after {
      content: '';
      position: absolute;
      bottom: 0;
      left: 0;
      width: 100%;
      border-bottom: 1px dotted currentColor;
    }
  }

  &.active {
    color: var(--color-primary-350);
    font-weight: 700;
  }
}

/* Hamburger Menu */
.nav-toggle {
  display: none;
  cursor: pointer;
  background: rgba(255, 255, 255, 0.08);
  border: 1px solid var(--color-border);
  border-radius: 0.75rem;
  padding: 0.6rem;
  transition: all 0.2s ease-in-out;
}

.hamburger {
  width: 1rem;
  height: 1rem;
  position: relative;
}

.hamburger span {
  display: block;
  width: 100%;
  height: 2px;
  background: var(--color-gray-200);
  position: absolute;
  transition: all 0.2s ease-in-out;
  border-radius: 0.63rem;
}

.hamburger span:first-child {
  top: 0;
}

.hamburger span:nth-child(2) {
  top: 0.5rem;
  width: 70%;
}

.hamburger span:last-child {
  top: 1rem;
}

/* Mobile Menu Active State */
.nav-active .hamburger span:first-child {
  transform: rotate(45deg);
  top: 0.5rem;
}

.nav-active .hamburger span:nth-child(2) {
  opacity: 0;
  width: 0;
}

.nav-active .hamburger span:last-child {
  transform: rotate(-45deg);
  top: 0.5rem;
}

.nav-menu {
  display: flex;
  flex-direction: row;
  align-items: center;
  flex-shrink: 0;
  gap: 0.25rem;
}

/* Responsive Design */
@media (max-width: 1023px) {
  .nav-actions {
    flex-direction: row;
  }

  .nav-toggle {
    display: flex;
  }

  .nav-menu {
    position: fixed;
    top: 4.6rem;
    right: -100%;
    z-index: 10;
    flex-direction: column;
    align-items: flex-start;
    gap: 1.5rem;
    backdrop-filter: blur(3rem);
    background-color: var(--color-surface-elevated);
    width: 60%;
    height: 100dvh;
    padding: 2rem;
    transition: right 0.3s ease-in-out;
  }

  .nav-active .nav-menu {
    right: 0;
  }

  .nav-link {
    width: 100%;
    padding: 1rem;
    font-size: 1.25rem;
    border-bottom: 1px solid var(--color-border);
  }

  .nav-link.active {
    background: rgba(33, 150, 243, 0.15);
  }
}

@media (max-width: 576px) {
  .navbar {
    padding: 1rem;
  }

  .nav-menu {
    width: 100%;
  }
}
</style>
