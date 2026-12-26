<script lang="ts" setup>
import type { CarouselItem } from '~/components/ui/Carousel.vue';
import { toast } from '@yusufceng1z/ding-vue';
import { ACCOUNT_DELETED_QUERY, ROUTES } from '~/constants/routeNames';
import type { PaginatedWorks } from '~/types/work';
import HomeFaq from './-components/HomeFaq.vue';
import HomeFormats from './-components/HomeFormats.vue';
import HomeHero from './-components/HomeHero.vue';
import HomeInstallBanner from './-components/HomeInstallBanner.vue';
import HomeSignupCta from './-components/HomeSignupCta.vue';
import { homeFeatures } from './-components/homeContent';

const SEO_TITLE = 'Fandex – Votre bibliothèque films, séries, animés, mangas et manhwas';
const SEO_DESCRIPTION =
  'Suivez vos films, séries, animés, mangas et manhwas au même endroit : notez-les de 0 à 10, reprenez au bon épisode ou chapitre et organisez-les dans vos listes. Gratuit.';

useSeoMeta({
  title: SEO_TITLE,
  ogTitle: SEO_TITLE,
  description: SEO_DESCRIPTION,
  ogDescription: SEO_DESCRIPTION,
  ogType: 'website',
  twitterCard: 'summary_large_image'
});

const route = useRoute();

// The query is removed once shown, so that reloading the page does not confirm the deletion again
onMounted(() => {
  if (route.query.compte !== ACCOUNT_DELETED_QUERY.compte) return;

  toast.success('Votre compte a été supprimé');
  navigateTo({ query: {} }, { replace: true });
});

// Lets search engines show a search box for the site in their results
const requestUrl = useRequestURL();
useHead({
  script: [
    {
      type: 'application/ld+json',
      innerHTML: JSON.stringify({
        '@context': 'https://schema.org',
        '@type': 'WebSite',
        name: 'Fandex',
        url: requestUrl.origin,
        potentialAction: {
          '@type': 'SearchAction',
          target: `${requestUrl.origin}${ROUTES.catalogue}?search={search_term_string}`,
          'query-input': 'required name=search_term_string'
        }
      })
    }
  ]
});

// Fetched in parallel: during SSR each API call is a round trip that delays the first paint
const [{ data: worksData }, { data: topWorksData }] = await Promise.all([
  useApiFetch<PaginatedWorks>('/works', {
    query: { limit: 10, with_poster: true, with_release_date: true, latest: true }
  }),
  useApiFetch<PaginatedWorks>('/works', {
    query: { limit: 20, with_poster: true, with_top_rating: true, with_synopsis: true }
  })
]);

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
</script>

<template>
  <HomeHero />

  <HomeInstallBanner />

  <section class="app-container mb-16" aria-labelledby="home-latest-title">
    <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
      Derniers ajouts au catalogue
    </p>
    <h2 id="home-latest-title" class="heading-2 text-balance-center font-bold">
      Contenus les plus récents
    </h2>
    <Carousel :items="carouselItems" />
    <div class="mt-6 flex justify-center">
      <UButton :to="ROUTES.catalogue" variant="ghost" trailing-icon="lucide:arrow-right">
        Tout voir
      </UButton>
    </div>
  </section>

  <section class="app-container relative mb-24" aria-labelledby="home-features-title">
    <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
      Découvrir, suivre, organiser, partager, personnaliser
    </p>
    <h2 id="home-features-title" class="heading-2 text-balance-center mb-12 font-bold">
      Ce que Fandex fait pour vous
    </h2>

    <div class="relative z-20 grid grid-cols-1 gap-6 md:grid-cols-2 lg:grid-cols-6 lg:gap-8">
      <TileCard
        v-for="(feature, index) in homeFeatures"
        :key="`feature-card-${feature.title}`"
        :feature="feature"
        :class="[
          index < 3 ? 'lg:col-span-2' : 'lg:col-span-3',
          { 'md:col-span-2 lg:col-span-3': index === homeFeatures.length - 1 }
        ]"
      />

      <div
        class="bg-primary-400/10 pointer-events-none absolute bottom-0 left-1/2 -z-1 w-64 -translate-x-1/2 rounded-full blur-[5rem] lg:h-116 lg:w-116"
      />
    </div>
  </section>

  <section class="mb-24" aria-labelledby="home-top-title">
    <div class="mx-auto max-w-4xl px-6 lg:max-w-5xl 2xl:max-w-7xl">
      <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
        Les coups de cœur de la communauté
      </p>
      <h2 id="home-top-title" class="heading-2 text-balance-center mb-12 font-bold">
        Les contenus les mieux notés
      </h2>

      <UCarousel
        v-slot="{ item: work }"
        :items="topWorksData?.works"
        :ui="{ item: 'basis-1/2 sm:basis-1/3 md:basis-1/4 lg:basis-1/5' }"
        arrows
      >
        <WorkCard :work="work" />
      </UCarousel>

      <div class="mt-10 flex justify-center">
        <UButton
          :to="{ path: ROUTES.catalogue, query: { sort: 'best_rated' } }"
          variant="ghost"
          trailing-icon="lucide:arrow-right"
        >
          Tout voir
        </UButton>
      </div>
    </div>
  </section>

  <HomeFormats />

  <HomeFaq />

  <HomeSignupCta />
</template>
