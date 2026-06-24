<script lang="ts" setup>
import type { CarouselItem } from '~/components/ui/Carousel.vue';
import type { PaginatedWorks } from '~/types/work';

useSeoMeta({
  title: 'Fandex - Votre bibliothèque multimédia ultime',
  ogTitle: 'Fandex - Votre bibliothèque multimédia ultime',
  description:
    'Découvrez une vaste collection de films, séries, animés et mangas avec Fandex. Suivez, notez et partagez vos avis sur vos médias préférés.',
  ogDescription:
    'Découvrez une vaste collection de films, séries, animés et mangas avec Fandex. Suivez, notez et partagez vos avis sur vos médias préférés.'
});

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
  <section class="relative pt-12 pb-24 overflow-hidden md:pb-12">
    <div class="hero-bg">
      <img src="~/assets/img/glow.webp" alt="" class="w-full h-full object-cover" />
    </div>

    <div class="relative h-160">
      <div
        class="hero-img h-69 rounded-3xl overflow-hidden absolute -right-24 top-55 md:max-w-125 md:h-150 md:top-0 lg:max-w-[50vw]"
      >
        <!-- TODO: Replace image -->
        <img
          src="https://images.unsplash.com/photo-1607419726991-5fc7e74cda67?q=80&w=2487&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
          alt="Aperçu du catalogue"
          class="w-full h-full object-cover object-left"
        />
      </div>

      <div
        class="h-full flex flex-col justify-between md:justify-center md:relative md:z-10 md:p-4 md:max-w-xl lg:max-w-3xl lg:items-center"
      >
        <h1 class="title-3xl text-center leading-tight md:mb-12">
          Tout votre univers
          <span class="block bg-text-gradient md:text-white lg:bg-text-gradient">Multimedia</span>
        </h1>

        <div>
          <h2
            class="title-sm mb-6 max-w-xl mx-auto text-pretty-center leading-relaxed italic md:title-lg"
          >
            Films, séries, animés, mangas
            <span class="md:block">Suivez, notez et découvrez vos prochains coups de cœur</span>
          </h2>
          <NuxtLink to="/recherche" class="btn-primary mx-auto block w-fit">
            Commencer à explorer
          </NuxtLink>
        </div>
      </div>
    </div>
  </section>

  <section class="latest-section pb-20">
    <h2 class="title-3xl text-balance-center">Découvrez les contenus récents</h2>
    <Carousel :items="carouselItems" />
  </section>

  <section>
    <div class="max-w-3xl mx-auto px-6 pb-20 lg:max-w-5xl">
      <h2 class="title-3xl text-balance-center mb-12">Les contenus les mieux notés</h2>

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

  <section class="relative">
    <div class="ring-bg">
      <img src="~/assets/img/ring.webp" alt="" class="w-full h-full object-cover" />
    </div>

    <div class="relative z-20 max-w-5xl mx-auto px-6 py-32">
      <h2 class="title-3xl text-balance-center mb-12">Pourquoi choisir Fandex ?</h2>

      <div
        class="relative z-20 grid grid-cols-1 md:grid-cols-2 gap-8 lg:gap-12 lg:max-w-5xl lg:mx-auto"
      >
        <TileCard
          v-for="feature in features"
          :key="`feature-card-${feature.title}`"
          :feature="feature"
        />
      </div>
    </div>
  </section>

  <section class="relative h-[75vh] overflow-hidden">
    <div class="join-bg">
      <img src="~/assets/img/glow.webp" alt="" class="w-full h-full object-cover" />
    </div>

    <div
      class="relative z-10 flex flex-col items-center p-6 text-pretty-center md:p-12 lg:max-w-3xl lg:mx-auto"
    >
      <h2 class="title-3xl text-balance-center mb-12">
        Rejoignez la communauté Fandex dès aujourd'hui !
      </h2>

      <p class="mb-12">
        Inscrivez-vous dès maintenant pour profiter de toutes les fonctionnalités et commencer à
        explorer notre vaste collection de contenus multimédias.
      </p>

      <NuxtLink to="/inscription" class="btn-primary">Créer mon compte</NuxtLink>
    </div>
  </section>
</template>

<style scoped>
section {
  background: var(--color-background);
}

.hero-bg {
  position: absolute;
  z-index: 0;
  width: 440px;
  height: 440px;
  top: -3rem;
  left: -10rem;
  animation: opacity 10s linear infinite;
  filter: blur(3px);

  @media (min-width: 768px) {
    zoom: 1.2;
    width: 667px;
    height: 667px;
    left: -16rem;
  }

  @media (min-width: 1400px) {
    zoom: 1.8;
  }
}

.hero-img {
  width: 100%;

  &::after {
    content: '';
    position: absolute;
    width: 100%;
    bottom: 0;
    left: 0;
    z-index: 10;
    height: 50%;
    background: linear-gradient(to top, var(--color-background) 0%, transparent 100%);
    pointer-events: none;
  }

  @media (min-width: 768px) {
    &::after {
      height: 80%;
    }
  }
}

.join-bg {
  position: absolute;
  z-index: 0;
  width: 667px;
  height: 667px;
  top: -0.25rem;
  right: -15rem;
  filter: blur(2px);
  zoom: 1.2;
  opacity: 0.7;

  img {
    transform: scale(-1, -1);
  }
}

.ring-bg {
  position: absolute;
  z-index: 1;
  width: 667px;
  height: 667px;
  left: -15.63rem;
  top: -6rem;
  opacity: 0.7;
  filter: blur(1px);

  @media (min-width: 768px) {
    zoom: 1.6;
  }
}

@keyframes opacity {
  0%,
  100% {
    opacity: 0.2;
  }
  50% {
    opacity: 0.8;
  }
}

.latest-section {
  position: relative;

  &::after {
    content: '';
    position: absolute;
    width: 80%;
    height: 80%;
    top: -3rem;
    right: 0;
    background: radial-gradient(ellipse at 80% 50%, rgba(37, 99, 235, 0.3) 0%, transparent 70%);
    filter: blur(30px);
  }
}
</style>
