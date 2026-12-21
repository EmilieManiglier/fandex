<script setup lang="ts">
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Conditions générales d’utilisation',
  ogTitle: 'Fandex - Conditions générales d’utilisation',
  description:
    'Conditions générales d’utilisation de Fandex : règles d’inscription, de publication et de signalement des commentaires et d’utilisation du service.',
  ogDescription:
    'Conditions générales d’utilisation de Fandex : règles d’inscription, de publication et de signalement des commentaires et d’utilisation du service.'
});

definePageMeta({ path: ROUTES.terms });

const { data: term } = await useTerms();
</script>

<template>
  <LegalPage
    title="Conditions générales d’utilisation"
    :last-update="term ? formatTermsDate(term.effective_at) : '-'"
  >
    <section v-if="term">
      <p>
        Les conditions générales d’utilisation (CGU) fixent les règles d’accès et d’utilisation de
        Fandex : inscription, pseudo, commentaires privés ou publics, spoilers, signalement et
        modération des commentaires, suppression du compte.
      </p>
      <p>
        Version {{ term.version }}, en vigueur depuis le {{ formatTermsDate(term.effective_at) }}.
      </p>

      <UButton
        :to="term.document_url"
        target="_blank"
        external
        icon="lucide:file-text"
        class="mt-6 w-fit text-white! no-underline!"
      >
        Consulter les CGU (PDF)
      </UButton>
    </section>

    <section v-else>
      <p>Les conditions générales d’utilisation seront bientôt disponibles.</p>
    </section>

    <section>
      <p>
        Les données personnelles sont traitées comme décrit dans la
        <NuxtLink :to="ROUTES.privacyPolicy">politique de confidentialité</NuxtLink>. Pour toute
        question, utilisez le <NuxtLink :to="ROUTES.contact">formulaire de contact</NuxtLink>.
      </p>
    </section>
  </LegalPage>
</template>
