<script setup lang="ts">
import { homeFaq } from './homeContent';

const items = homeFaq.map((item, index) => ({
  label: item.question,
  content: item.answer,
  value: String(index)
}));

// Exposes the questions to search engines as rich results
useHead({
  script: [
    {
      type: 'application/ld+json',
      innerHTML: JSON.stringify({
        '@context': 'https://schema.org',
        '@type': 'FAQPage',
        mainEntity: homeFaq.map((item) => ({
          '@type': 'Question',
          name: item.question,
          acceptedAnswer: { '@type': 'Answer', text: item.answer }
        }))
      })
    }
  ]
});
</script>

<template>
  <section class="app-container mb-24" aria-labelledby="home-faq-title">
    <div class="mx-auto max-w-3xl">
      <p class="text-secondary text-balance-center mb-3 text-sm font-bold uppercase">
        Questions fréquentes
      </p>
      <h2 id="home-faq-title" class="heading-2 text-balance-center mb-12 font-bold">
        Tout savoir sur Fandex
      </h2>

      <UAccordion
        :items="items"
        :unmount-on-hide="false"
        :ui="{
          item: 'border-border',
          trigger: 'py-5 text-base font-semibold',
          body: 'text-gray-300 text-pretty'
        }"
      />
    </div>
  </section>
</template>
