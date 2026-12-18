<script lang="ts" setup>
import type { CarouselItem } from '~/components/ui/Carousel.vue';
import { ROUTES } from '~/constants/routeNames';
import type { PaginatedWorks } from '~/types/work';

useSeoMeta({
  title: 'Fandex - Votre bibliothèque multimédia ultime',
  ogTitle: 'Fandex - Votre bibliothèque multimédia ultime',
  description:
    'Découvrez une vaste collection de films, séries, animés et mangas avec Fandex. Suivez, notez et partagez vos avis sur vos médias préférés.',
  ogDescription:
    'Découvrez une vaste collection de films, séries, animés et mangas avec Fandex. Suivez, notez et partagez vos avis sur vos médias préférés.'
});

const authStore = useAuthStore();
const { currentUser } = toRefs(authStore);

const { data: worksData } = await useApiFetch<PaginatedWorks>('/works', {
  query: { limit: 10, with_poster: true, with_release_date: true, latest: true }
});

const { data: topWorksData } = await useApiFetch<PaginatedWorks>('/works', {
  query: { limit: 20, with_poster: true, with_top_rating: true, with_synopsis: true }
});

const carouselItems = computed<CarouselItem[]>(() => {
  return (
    worksData.value?.works?.map((work) => ({
      title: work.title,
      to: `${ROUTES.catalogue}/${work.slug}`,
      image: work.poster || '',
      releaseDate: work.release_date || ''
    })) ?? []
  );
});

const features: { icon: string; title: string; description: string }[] = [
  {
    icon: 'ion:library',
    title: 'Une bibliothèque multimédia complète',
    description:
      'Découvrez une vaste collection de films, séries, animés et mangas avec des informations détaillées'
  },
  {
    icon: 'iconoir:three-stars-solid',
    title: 'Évaluez et partagez',
    description: 'Notez les médias que vous avez vus ou lus et partagez vos avis avec la communauté'
  },
  {
    icon: 'ion:search',
    title: 'Recherche intelligente',
    description: 'Trouvez rapidement vos médias préférés grâce à notre moteur de recherche avancé'
  },
  {
    icon: 'material-symbols:bookmark-add-rounded',
    title: 'Gérez vos listes de visionnage',
    description: "Ajoutez des médias à votre liste d'attente pour ne rien manquer"
  }
];
</script>

<template>
  <section class="app-container relative mb-16 w-full overflow-hidden pt-32">
    <div class="relative mb-32 flex flex-col items-center justify-between gap-12 lg:flex-row">
      <div
        class="bg-primary-400/20 absolute -top-84 -right-54 hidden h-162 w-162 rounded-full blur-[5rem] lg:block"
      />

      <div
        class="bg-secondary-400/10 absolute -bottom-25 left-40 hidden h-162 w-162 rounded-full blur-[5rem] lg:block"
      />
      <div
        class="flex w-full shrink-0 flex-col items-center justify-center gap-6 lg:max-w-120 lg:items-start"
      >
        <div
          class="bg-secondary-800 border-secondary-500 text-secondary flex w-fit items-center gap-1 rounded-full border px-4 py-2 text-xs uppercase"
        >
          <UIcon name="lucide:sparkle" class="h-4 w-4" />
          Votre culture, réunie
        </div>
        <h1 class="heading-1 font-bold">Tout votre univers Multimedia</h1>
        <p class="max-w-md text-pretty">
          Films, séries, animés, mangas. Suivez, notez et découvrez vos prochains coups de cœur
        </p>

        <div class="flex flex-wrap items-center gap-4">
          <UButton :to="ROUTES.catalogue" trailing-icon="lucide:arrow-up-right">
            Commencer à explorer
          </UButton>

          <UButton v-if="!currentUser" :to="ROUTES.login" color="neutral" class="relative z-1">
            Se connecter
          </UButton>
        </div>

        <p class="text-sm text-gray-300">
          Gratuit · Sans publicité intrusive · Votre liste vous suit partout
        </p>
      </div>

      <div class="w-full">
        <AuthMobilePosters hide-headlines />
        <AuthDesktopPosters hide-headlines hide-gradient />
      </div>
    </div>

    <div class="pb-10">
      <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
        Tout ce qu'il faut pour gérer vos médias
      </p>

      <h2 class="heading-2 text-balance-center mb-12 font-bold">
        Moins de recherche. Plus de découvertes.
      </h2>

      <div class="relative z-20 grid grid-cols-1 gap-8 md:grid-cols-2 lg:gap-12">
        <TileCard
          v-for="feature in features"
          :key="`feature-card-${feature.title}`"
          :feature="feature"
        />

        <div
          class="bg-primary-400/10 absolute bottom-0 left-1/2 -z-1 w-64 -translate-x-1/2 rounded-full blur-[5rem] lg:h-116 lg:w-116"
        />
      </div>
    </div>
  </section>

  <section class="app-container mb-16">
    <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
      Découvrez les derniers ajouts à notre catalogue
    </p>
    <h2 class="heading-2 text-balance-center font-bold">Contenus les plus récents</h2>
    <Carousel :items="carouselItems" />
  </section>

  <section class="mb-16">
    <div class="mx-auto max-w-4xl px-6 pb-20 lg:max-w-5xl 2xl:max-w-7xl">
      <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
        Retrouvez les coups de cœur de la communauté
      </p>
      <h2 class="heading-2 text-balance-center mb-12 font-bold">Les contenus les mieux notés</h2>

      <UCarousel
        v-slot="{ item: work }"
        :items="topWorksData?.works"
        :ui="{ item: 'basis-1/2 sm:basis-1/3 md:basis-1/4 lg:basis-1/5' }"
        arrows
      >
        <WorkCard :work="work" />
      </UCarousel>
    </div>
  </section>

  <section class="bg-[linear-gradient(105deg,#2e2252_0%,#29234e_52%,#115e59_100%)] text-white">
    <div class="app-container flex flex-col items-center justify-center lg:justify-between gap-8 py-16 lg:flex-row">
      <div>
        <p class="mb-3 text-sm font-bold uppercase max-lg:text-center">
          Prêt à explorer tout votre univers multimédia ?
        </p>
        <h2 class="heading-2 font-bold max-lg:text-center text-pretty">Votre univers multimédia à portée de main.</h2>
      </div>

      <div class="rounded-lg bg-white p-4 md:max-w-md md:p-6">
        <p class="text-ink mb-6 text-lg font-bold">Rejoignez Fandex</p>
        <p class="text-ink-muted mb-6">
          Créez votre profil et commencez votre collection en moins d’une minute.
        </p>

        <UButton :to="ROUTES.register" trailing-icon="lucide:arrow-up-right" color="secondary">
          Créer mon compte
        </UButton>
      </div>
    </div>
  </section>
</template>
