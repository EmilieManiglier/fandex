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
  <section class="p-6 h-screen flex flex-col items-center justify-center md:p-12">
    <h1 class="title-4xl text-center leading-snug mb-12">
      Tout votre univers
      <span class="block bg-text-gradient">Multimedia</span>
    </h1>

    <p class="title-md mb-12 max-w-xl mx-auto text-pretty-center leading-relaxed italic">
      Films, séries, animés, mangas - Suivez, notez et découvrez vos prochains coups de cœur
    </p>
    <NuxtLink to="/recherche" class="btn-primary"> Commencer à explorer </NuxtLink>
  </section>

  <section>
    <h2 class="title-3xl mb-12 text-balance-center max-w-xl mx-auto">
      Découvrez les contenus récents
    </h2>
    <Carousel :items="carouselItems" />
  </section>

  <section class="max-w-7xl mx-auto px-6 py-32">
    <h2 class="title-3xl text-balance-center mb-12">Les contenus les mieux notés</h2>

    <UCarousel
      v-slot="{ item: work }"
      :items="topWorksData?.works"
      :ui="{ item: 'basis-1/2 sm:basis-1/3 md:basis-1/4 lg:basis-1/5' }"
      arrows
    >
      <WorkCard :work="work" poster-class="h-92" />
    </UCarousel>
  </section>

  <section class="min-h-screen max-w-5xl mx-auto px-6 py-32">
    <h2 class="title-3xl mb-12 text-balance-center">Pourquoi choisir Fandex ?</h2>

    <div class="grid grid-cols-1 md:grid-cols-2 gap-8 items-center">
      <div
        v-for="(feature, index) in features"
        :key="`feature-${index}`"
        class="bg-(--color-description)/10 rounded-xl px-6 py-12 gap-4 flex flex-col items-center text-balance-center"
      >
        <div class="rounded-full w-12 h-12 gradient-colors flex-center-center">
          <UIcon :name="feature.icon" class="size-7 text-white" />
        </div>
        <h3 class="title-lg min-h-14 mb-3">{{ feature.title }}</h3>
        <p class="text-description grow">{{ feature.description }}</p>
      </div>
    </div>
  </section>

  <section class="min-h-screen p-6 text-pretty-center md:p-12 lg:max-w-3xl lg:mx-auto">
    <h2 class="title-3xl text-balance-center mb-12">
      Rejoignez la communauté Fandex dès aujourd'hui !
    </h2>

    <p class="mb-12">
      Inscrivez-vous dès maintenant pour profiter de toutes les fonctionnalités et commencer à
      explorer notre vaste collection de contenus multimédias.
    </p>

    <UButton class="btn-primary">Créer mon compte</UButton>
  </section>
</template>
