<script setup lang="ts">
import { LEGAL_INFO } from '~/constants/legal';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Mentions légales',
  ogTitle: 'Fandex - Mentions légales',
  description:
    'Mentions légales de Fandex : éditeur, hébergement, propriété intellectuelle et crédits des sources de données (TMDB, AniList).',
  ogDescription:
    'Mentions légales de Fandex : éditeur, hébergement, propriété intellectuelle et crédits des sources de données (TMDB, AniList).'
});

definePageMeta({ path: ROUTES.legalNotice });

const { contactEmail, hosts, lastUpdate } = LEGAL_INFO;
</script>

<template>
  <LegalPage title="Mentions légales" :last-update="lastUpdate">
    <section>
      <h2>Éditeur du site</h2>
      <p>
        Fandex est un site personnel édité par un particulier, à titre non professionnel et sans but
        lucratif.
      </p>
      <p>
        Conformément à l’article 6-III-2 de la loi n° 2004-575 du 21 juin 2004 pour la confiance
        dans l’économie numérique (LCEN), l’éditeur a choisi de préserver son anonymat. Ses éléments
        d’identification ont été communiqués à l’hébergeur mentionné ci-dessous.
      </p>
      <p>
        Contact :
        <a :href="`mailto:${contactEmail}`">{{ contactEmail }}</a>
      </p>
    </section>

    <section>
      <h2>Hébergement</h2>
      <template v-for="host in hosts" :key="host.name">
        <h3>{{ host.name }}</h3>
        <ul>
          <li>Rôle : {{ host.role }}</li>
          <li>Adresse : {{ host.address }}</li>
          <li>
            Site web :
            <a :href="host.website" target="_blank" rel="noopener noreferrer">{{ host.website }}</a>
          </li>
        </ul>
      </template>
    </section>

    <section>
      <h2>Sources des données et crédits</h2>
      <p>
        Les informations sur les œuvres (titres, synopsis, affiches, genres, dates de sortie,
        notes…) proviennent de services tiers. Fandex n’est affilié à aucun de ces services.
      </p>

      <h3>The Movie Database (TMDB)</h3>
      <p>
        Les données relatives aux films, séries et animés sont fournies par
        <a href="https://www.themoviedb.org" target="_blank" rel="noopener noreferrer"
          >The Movie Database (TMDB)</a
        >.
      </p>
      <p class="italic">This product uses the TMDB API but is not endorsed or certified by TMDB.</p>

      <h3>AniList</h3>
      <p>
        Les données relatives aux mangas et manhwas sont fournies par l’API de
        <a href="https://anilist.co" target="_blank" rel="noopener noreferrer">AniList</a>. Fandex
        n’est ni approuvé ni certifié par AniList.
      </p>

      <p>
        Les visuels (affiches, couvertures, images) restent la propriété de leurs ayants droit
        respectifs et sont utilisés à titre informatif.
      </p>
    </section>

    <section>
      <h2>Propriété intellectuelle</h2>
      <p>
        La structure du site, son design, ses textes et son code source sont la propriété de
        l’éditeur, sauf mention contraire. Toute reproduction ou représentation, totale ou
        partielle, sans autorisation préalable est interdite, conformément aux articles L.335-2 et
        suivants du Code de la propriété intellectuelle.
      </p>
      <p>
        Les marques, noms et contenus des œuvres référencées appartiennent à leurs propriétaires
        respectifs.
      </p>
    </section>

    <section>
      <h2>Contenus publiés par les utilisateurs</h2>
      <p>
        Les commentaires et avis publiés sur Fandex relèvent de la seule responsabilité de leurs
        auteurs. L’éditeur se réserve le droit de supprimer tout contenu illicite, injurieux ou
        contraire à l’objet du site ou aux
        <NuxtLink :to="ROUTES.terms">conditions générales d’utilisation</NuxtLink>. Tout contenu
        manifestement illicite peut être signalé à l’adresse de contact ci-dessus.
      </p>
    </section>

    <section>
      <h2>Données personnelles</h2>
      <p>
        Les données collectées, leurs finalités, leurs durées de conservation, l’usage des cookies
        et la manière d’exercer vos droits sont détaillés dans la
        <NuxtLink :to="ROUTES.privacyPolicy">politique de confidentialité</NuxtLink>.
      </p>
    </section>

    <section>
      <h2>Responsabilité</h2>
      <p>
        L’éditeur s’efforce de fournir des informations exactes et à jour, sans pouvoir en garantir
        l’exhaustivité. Les données issues de services tiers sont fournies telles quelles. Fandex ne
        saurait être tenu responsable du contenu des sites externes vers lesquels il renvoie.
      </p>
    </section>

    <section>
      <h2>Droit applicable</h2>
      <p>
        Les présentes mentions légales sont régies par le droit français. En cas de litige, et à
        défaut de résolution amiable, les tribunaux français seront seuls compétents.
      </p>
    </section>
  </LegalPage>
</template>
