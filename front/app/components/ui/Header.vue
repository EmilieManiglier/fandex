<script lang="ts" setup>
const colorMode = useColorMode();
const route = useRoute();
const router = useRouter();

const mobileMenuOpen = ref(false);
const scrolledPage = ref(false);
const searchTerm = ref('');

const isDark = computed({
  get: () => colorMode.value === 'dark',
  set: () => (colorMode.preference = colorMode.value === 'dark' ? 'light' : 'dark')
});

const toggleTheme = () => {
  isDark.value = !isDark.value;
  closeMenu();
};

const navLinks = [
  { to: '/films', label: 'Films', icon: 'arcticons:emoji-movie-camera' },
  { to: '/series', label: 'Séries', icon: 'arcticons:fiitjee-recorded-lectures' },
  { to: '/animes', label: 'Animés', icon: 'arcticons:japanese-tv' },
  { to: '/mangas', label: 'Mangas', icon: 'arcticons:pocketbook' }
];

onBeforeMount(() => {
  // Listen to scroll to add navbar effects
  window.addEventListener('scroll', setScrolledPage);
});

onBeforeUnmount(() => {
  window.removeEventListener('scroll', setScrolledPage);
});

const setScrolledPage = () => (scrolledPage.value = window.scrollY > 58);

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

  if (route.path !== '/recherche') {
    // Go to search page with query
    router.push({ path: '/recherche', query: { search } });
  } else {
    // Already on search page, just update query
    router.push({ query: { ...route.query, search }, replace: true });
  }

  searchTerm.value = '';
  closeMenu();
};
</script>

<template>
  <header class="fixed top-0 left-0 right-0 z-50" v-click-outside="closeMenu">
    <nav class="navbar" :class="{ scrolled: scrolledPage, 'nav-active': mobileMenuOpen }">
      <NuxtLink to="/" class="logo">Fandex</NuxtLink>

      <div class="nav-actions">
        <button type="button" class="theme-toggle hidden lg:flex" @click="toggleTheme">
          <UIcon v-if="isDark" name="material-symbols:sunny-rounded" class="size-5" />
          <UIcon v-else name="material-symbols:dark-mode-rounded" class="size-5" />
          <span class="sr-only">
            {{ isDark ? 'Activer le mode clair' : 'Activer le mode sombre' }}
          </span>
        </button>

        <UForm class="relative flex items-center" @submit.prevent="handleSearch">
          <UInput
            v-model="searchTerm"
            placeholder="Rechercher..."
            trailing-icon="lets-icons:search-alt-duotone-line"
            class="w-40 sm:w-60"
          />
        </UForm>

        <button type="button" class="nav-toggle" @click="handleMenuClick">
          <div class="hamburger">
            <span></span>
            <span></span>
            <span></span>
          </div>
        </button>

        <ul class="nav-menu">
          <li v-for="link in navLinks" :key="link.to" class="w-full">
            <NuxtLink
              :to="link.to"
              class="nav-link"
              :class="{ active: isLinkActive(link.to) }"
              @click="closeMenu"
            >
              <UIcon :name="link.icon" class="size-6" />
              {{ link.label }}
            </NuxtLink>
          </li>

          <button type="button" class="theme-toggle mobile lg:hidden" @click="toggleTheme">
            <UIcon v-if="isDark" name="material-symbols:sunny-rounded" class="size-5" />
            <UIcon v-else name="material-symbols:dark-mode-rounded" class="size-5" />
            <span>
              {{ isDark ? 'Activer le mode clair' : 'Activer le mode sombre' }}
            </span>
          </button>
        </ul>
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
.navbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 1rem 2rem;
  background: var(--color-surface-700);
  backdrop-filter: var(--glass-effect);
  border-bottom: 1px solid var(--color-border);
  box-shadow: 0 4px 30px var(--color-shadow);
  transition: var(--transition-medium);

  &.scrolled {
    padding: 0.7rem 2rem;
    box-shadow: 0 5px 20px rgba(0, 0, 0, 0.2);
  }
}

/* Logo */
.logo {
  font-size: 1.5rem;
  font-weight: 700;
  color: var(--color-primary);
  text-decoration: none;
  text-transform: uppercase;
  letter-spacing: 2px;
  text-shadow: var(--neon-glow);
  position: relative;
  display: inline-block;
  transition: var(--transition-medium);
}

.logo:hover {
  transform: translateY(-2px);
  text-shadow:
    0 0 15px var(--color-primary-glow),
    0 0 30px var(--color-primary-glow);

  &::after {
    transform: scaleX(1);
    transform-origin: left;
  }
}

.logo::after {
  content: '';
  position: absolute;
  width: 100%;
  height: 2px;
  background: var(--color-primary);
  bottom: -4px;
  left: 0;
  transform: scaleX(0);
  transform-origin: right;
  transition: transform var(--transition-medium);
  box-shadow: var(--neon-glow);
}

/* Theme toggle */
.theme-toggle {
  background: rgba(255, 255, 255, 0.08);
  border: 1px solid var(--color-border);
  color: var(--color-text);
  padding: 0.5rem;
  transition: all var(--transition-medium);
  border-radius: 50%;
  align-items: center;
  justify-content: center;
  gap: 0.5rem;

  &:hover {
    background: rgba(255, 255, 255, 0.15);
    color: var(--color-primary);

    .iconify {
      text-shadow: var(--neon-glow);
      transform: rotate(15deg);
    }
  }
}

/* Navigation Menu */
.nav-actions {
  display: flex;
  align-items: center;
  flex-direction: row-reverse;
  gap: 0.5rem;
}

.nav-link {
  color: var(--color-text);
  text-decoration: none;
  font-weight: 500;
  padding: 0.5rem 1rem;
  border-radius: 0.75rem;
  transition: all var(--transition-medium);
  display: flex;
  align-items: center;
  gap: 5px;
}

.nav-link:hover,
.nav-link.active {
  color: var(--color-primary);
  text-shadow: var(--neon-glow);
  background: rgba(255, 255, 255, 0.05);
  transform: translateY(-2px);
}

/* Hamburger Menu */
.nav-toggle {
  display: none;
  cursor: pointer;
  background: rgba(255, 255, 255, 0.08);
  border: 1px solid var(--color-border);
  border-radius: 0.75rem;
  padding: 0.6rem;
  transition: var(--transition-medium);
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
  background: var(--color-text);
  position: absolute;
  transition: all var(--transition-medium);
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
  gap: 1rem;
}

/* Responsive Design */
@media (max-width: 1023px) {
  .nav-actions {
    flex-direction: row;
  }

  .navbar.scrolled {
    padding: 0.5rem 1rem;

    .nav-menu {
      top: 3.6rem;
    }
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
    background-color: var(--color-surface-700);
    width: 60%;
    height: 100dvh;
    padding: 2rem;
    transition: right var(--transition-slow);
  }

  .nav-active .nav-menu {
    right: 0;
  }

  .nav-link {
    width: 100%;
    padding: 1rem;
    border-bottom: 1px solid var(--color-border);
  }

  .nav-link.active {
    background: rgba(33, 150, 243, 0.15);
  }

  .theme-toggle.mobile {
    padding: 0.5rem 1rem;
    margin: 0 auto;
    border-radius: 9999px;
    font-size: 0.9rem;
    display: flex;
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
