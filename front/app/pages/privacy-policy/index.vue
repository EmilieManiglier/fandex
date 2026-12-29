<script setup lang="ts">
import { LEGAL_INFO } from '~/constants/legal';
import { ROUTES } from '~/constants/routeNames';

useSeoMeta({
  title: 'Fandex - Politique de confidentialité',
  ogTitle: 'Fandex - Politique de confidentialité',
  description:
    'Politique de confidentialité de Fandex : données collectées, finalités, durées de conservation, sous-traitants et exercice de vos droits.',
  ogDescription:
    'Politique de confidentialité de Fandex : données collectées, finalités, durées de conservation, sous-traitants et exercice de vos droits.'
});

definePageMeta({ path: ROUTES.privacyPolicy });

const { contactEmail, privacyPolicyLastUpdate } = LEGAL_INFO;
</script>

<template>
  <LegalPage title="Politique de confidentialité" :last-update="privacyPolicyLastUpdate">
    <section>
      <p>
        Cette politique explique quelles données personnelles Fandex collecte, pourquoi, combien de
        temps elles sont conservées et comment exercer vos droits, conformément au Règlement général
        sur la protection des données (RGPD) et à la loi « Informatique et Libertés ».
      </p>
    </section>

    <section>
      <h2>Responsable du traitement</h2>
      <p>
        Les données sont traitées par l’éditeur de Fandex, particulier agissant à titre non
        professionnel (voir les <NuxtLink :to="ROUTES.legalNotice">mentions légales</NuxtLink>).
        Pour toute question relative à vos données :
        <a :href="`mailto:${contactEmail}`">{{ contactEmail }}</a>.
      </p>
    </section>

    <section>
      <h2>Données collectées</h2>

      <h3>Données de compte</h3>
      <ul>
        <li>
          adresse e-mail et mot de passe (stocké uniquement sous forme chiffrée irréversible) ;
        </li>
        <li>pseudo, prénom, nom et, si vous en ajoutez un, avatar ;</li>
        <li>
          préférences d’affichage (contenus masqués, affichage de votre nom réel), choix de recevoir
          ou non les sorties par e-mail et acceptation des
          <NuxtLink :to="ROUTES.terms">conditions générales d’utilisation</NuxtLink> (version et
          date).
        </li>
      </ul>

      <h3>Données d’utilisation du service</h3>
      <p>
        Vos listes, favoris, progressions, notes et commentaires, que vous renseignez vous-même.
        Pour chaque commentaire, sa visibilité (privé ou public), les passages ou le commentaire
        entier que vous signalez comme spoiler et, le cas échéant, la date à laquelle il a été
        masqué par la modération.
      </p>

      <h3>Notifications de sortie</h3>
      <p>
        Lorsqu’une œuvre de vos listes sort, une notification est enregistrée pour votre compte :
        l’œuvre concernée, sa date de sortie, la date à laquelle vous l’avez lue et, le cas échéant,
        la date à laquelle elle vous a été envoyée par e-mail. Si vous demandez une alerte de sortie
        sur une œuvre à venir, l’œuvre et la date de votre demande sont également enregistrées.
      </p>

      <h3>Signalements de commentaires</h3>
      <p>
        Si vous signalez le commentaire public d’un autre utilisateur, le motif choisi, les
        précisions que vous ajoutez éventuellement, la date du signalement et son statut de
        traitement sont enregistrés et rattachés à votre compte.
      </p>

      <h3>Données techniques</h3>
      <ul>
        <li>adresse IP et date de vos deux dernières connexions, ainsi que leur nombre ;</li>
        <li>
          date de votre dernière visite sur le site, à l’heure près, pour savoir s’il faut vous
          envoyer les sorties par e-mail ;
        </li>
        <li>
          adresse IP lors des inscriptions, des saisies de code de confirmation, des demandes de
          réinitialisation de mot de passe, des envois du formulaire de contact, des signalements de
          commentaires et des recherches, pour limiter les abus ;
        </li>
        <li>
          en cas d’erreur technique : adresse IP, pseudo et adresse e-mail du compte connecté,
          navigateur et page concernée, afin de corriger le problème.
        </li>
      </ul>

      <h3>Mesure d’audience</h3>
      <p>
        Pour savoir comment le site est utilisé et l’améliorer, des statistiques de fréquentation
        anonymes sont collectées sans cookie : pages consultées, site d’où vous venez, type
        d’appareil, taille d’écran, navigateur, système d’exploitation, langue, ainsi que pays,
        région et ville déduits de votre adresse IP, qui n’est pas conservée. Pour compter les
        visiteurs sans cookie, un identifiant anonyme est calculé à partir de votre adresse IP et de
        votre navigateur : il n’est pas réversible et change chaque mois. Certaines actions sont
        aussi comptées, sans leur contenu : inscription, ajout, copie ou déplacement vers une liste,
        ajout aux favoris, note, publication d’un commentaire (visibilité et présence de spoilers
        uniquement), activation d’une alerte de sortie, recherche (sans le texte saisi) et
        installation de l’application. Aucune donnée de votre compte (identifiant, pseudo, e-mail)
        n’est transmise et ces statistiques ne permettent pas de vous identifier ni de vous suivre
        sur d’autres sites.
      </p>

      <h3>Formulaire de contact et échanges par e-mail</h3>
      <p>
        Si vous nous contactez, votre nom, votre adresse e-mail, le sujet et le contenu de votre
        message sont transmis par e-mail à l’éditeur. Ils ne sont pas enregistrés sur le site.
      </p>
    </section>

    <section>
      <h2>Finalités et bases légales</h2>
      <ul>
        <li>
          <strong>Fournir le service</strong> (création et gestion du compte, listes, suivi,
          commentaires) : exécution des
          <NuxtLink :to="ROUTES.terms">conditions générales d’utilisation</NuxtLink> que vous avez
          acceptées.
        </li>
        <li>
          <strong>Envoyer les e-mails liés au compte</strong> (réinitialisation du mot de passe,
          notifications de service) : exécution des conditions d’utilisation.
        </li>
        <li>
          <strong>Vous prévenir des sorties des œuvres de vos listes</strong> : notification sur le
          site et, si vous ne vous êtes pas connecté depuis deux semaines, e-mail récapitulatif que
          vous pouvez désactiver dans
          <NuxtLink :to="ROUTES.profilePreferences">vos préférences</NuxtLink>, et e-mail dès la
          sortie des œuvres pour lesquelles vous avez demandé une alerte : exécution des conditions
          d’utilisation.
        </li>
        <li>
          <strong>Modérer les commentaires publics</strong> (traitement des signalements, masquage
          des commentaires contraires aux
          <NuxtLink :to="ROUTES.terms">conditions générales d’utilisation</NuxtLink>) : intérêt
          légitime de l’éditeur à préserver un espace d’échange respectueux.
        </li>
        <li>
          <strong>Sécuriser le site et prévenir les abus</strong> (limitation des tentatives, suivi
          des connexions) : intérêt légitime de l’éditeur.
        </li>
        <li>
          <strong>Détecter et corriger les erreurs techniques</strong> : intérêt légitime de
          l’éditeur.
        </li>
        <li>
          <strong>Mesurer l’audience du site</strong>, de façon anonyme et à des fins exclusivement
          statistiques : intérêt légitime de l’éditeur. Vous pouvez vous y opposer à tout moment
          (voir « <a href="#mesure-audience">Mesure d’audience</a> » ci-dessous).
        </li>
        <li>
          <strong>Répondre à vos demandes de contact</strong> : intérêt légitime de l’éditeur.
        </li>
      </ul>
      <p>
        Vos données ne sont ni vendues, ni cédées, ni utilisées à des fins publicitaires. Aucun
        suivi de l’ouverture ou des clics n’est effectué dans les e-mails envoyés.
      </p>
    </section>

    <section>
      <h2>Ce qui est visible par les autres utilisateurs</h2>
      <p>
        Les commentaires que vous publiez en visibilité publique, accompagnés de votre pseudo et de
        votre avatar, peuvent être lus par tous les visiteurs du site, connectés ou non. Vos
        commentaires privés ne sont visibles que par vous. Vos prénom et nom ne sont affichés que si
        vous activez l’option correspondante dans votre profil. Votre adresse e-mail n’est jamais
        affichée.
      </p>
      <p>
        Les signalements ne sont jamais communiqués à l’auteur du commentaire signalé ni aux autres
        utilisateurs : seul l’éditeur en a connaissance. Un commentaire masqué par la modération
        redevient privé et reste visible par son auteur.
      </p>
    </section>

    <section>
      <h2>Destinataires et sous-traitants</h2>
      <p>
        Les données sont accessibles uniquement à l’éditeur. Les prestataires suivants les traitent
        pour son compte, dans la limite de ce qui est nécessaire à leur mission :
      </p>
      <ul>
        <li>Vercel Inc. : hébergement et affichage du site ;</li>
        <li>Render Services, Inc. (serveurs à Francfort, Allemagne) : hébergement de l’API ;</li>
        <li>Neon, Inc. : hébergement de la base de données ;</li>
        <li>Cloudflare, Inc. : stockage des fichiers envoyés, dont les avatars ;</li>
        <li>
          Mailjet SAS (France, groupe Sinch) : envoi des e-mails, dont les alertes de signalement
          adressées à l’éditeur (motif, précisions, commentaire signalé et pseudos concernés) ;
        </li>
        <li>OVH SAS (France) : messagerie de l’adresse de contact ;</li>
        <li>Functional Software, Inc. (Sentry) : détection des erreurs techniques ;</li>
        <li>Umami Software, Inc. : mesure d’audience.</li>
      </ul>
      <p>
        Certains de ces prestataires sont établis aux États-Unis. Les éventuels transferts de
        données hors de l’Union européenne sont encadrés par le cadre de protection des données
        UE–États-Unis (Data Privacy Framework) ou par les clauses contractuelles types de la
        Commission européenne.
      </p>
      <p>
        La police de caractères du site est chargée depuis les serveurs de Google Fonts, et les
        affiches et visuels des œuvres directement depuis les serveurs de
        <a
          href="https://www.themoviedb.org/privacy-policy"
          target="_blank"
          rel="noopener noreferrer"
          >TMDB</a
        >
        et d’<a href="https://anilist.co/terms" target="_blank" rel="noopener noreferrer">AniList</a
        >. Ces services reçoivent à cette occasion votre adresse IP, comme pour tout site web
        consulté. Aucune donnée de votre compte ne leur est transmise.
      </p>
    </section>

    <section>
      <h2>Durées de conservation</h2>
      <ul>
        <li>
          données de compte et d’utilisation : tant que votre compte est actif, puis supprimées à sa
          clôture, y compris vos listes, notes et commentaires. Seule une trace anonyme de
          l’acceptation des conditions générales d’utilisation est conservée : la version et le jour
          d’acceptation, sans lien avec votre compte ;
        </li>
        <li>adresses IP utilisées pour limiter les abus : une heure au maximum ;</li>
        <li>notifications de sortie : 30 jours, qu’elles aient été lues ou non ;</li>
        <li>
          alertes de sortie : jusqu’à l’envoi de l’e-mail de sortie ou jusqu’à leur annulation, et
          au plus 30 jours après la date de sortie de l’œuvre ;
        </li>
        <li>rapports d’erreurs techniques : 90 jours au maximum ;</li>
        <li>statistiques de mesure d’audience : 6 mois ;</li>
        <li>code de confirmation de l’adresse e-mail : valable trente minutes ;</li>
        <li>lien de réinitialisation du mot de passe : valable six heures ;</li>
        <li>
          messages envoyés via le formulaire de contact : le temps de traiter la demande, puis un an
          au maximum dans la messagerie de l’éditeur ;
        </li>
        <li>
          signalements de commentaires : tant que le commentaire signalé et votre compte existent.
          Ils sont supprimés avec l’un ou l’autre. Les e-mails d’alerte reçus par l’éditeur sont
          conservés un an au maximum dans sa messagerie.
        </li>
      </ul>
    </section>

    <section>
      <h2>Cookies et stockage local</h2>
      <p>
        Fandex utilise uniquement des cookies et un stockage local strictement nécessaires au
        fonctionnement du site, qui ne nécessitent pas votre consentement :
      </p>
      <ul>
        <li>cookie de session, pour vous garder connecté ;</li>
        <li>cookie de protection contre les attaques CSRF, valable un jour ;</li>
        <li>
          cookie contenant votre adresse e-mail pendant l’inscription, le temps de saisir le code de
          confirmation (une heure au maximum) ;
        </li>
        <li>
          stockage local de votre navigateur : thème d’affichage (clair ou sombre), dernières
          recherches et, si vous vous y êtes opposé, refus de la mesure d’audience, qui ne quittent
          pas votre appareil.
        </li>
      </ul>
      <p>Aucun cookie publicitaire ou de mesure d’audience n’est déposé.</p>
    </section>

    <section id="mesure-audience">
      <h2>Mesure d’audience</h2>
      <p>
        La mesure d’audience décrite plus haut n’utilise aucun cookie et respecte les conditions
        fixées par la CNIL pour être dispensée de consentement : elle sert uniquement à produire des
        statistiques anonymes, n’est pas recoupée avec d’autres données et n’est pas transmise à des
        tiers. Elle est désactivée si votre navigateur envoie le signal « Ne pas me suivre » (Do Not
        Track).
      </p>
      <p>
        Vous pouvez aussi vous y opposer ici. Votre choix est enregistré dans le stockage local de
        ce navigateur : il est à refaire sur chacun de vos appareils et après l’effacement des
        données de navigation.
      </p>
      <div class="mt-4">
        <LegalAnalyticsOptOut />
      </div>
    </section>

    <section>
      <h2>Sécurité</h2>
      <p>
        Les échanges avec le site sont chiffrés (HTTPS), les mots de passe ne sont jamais stockés en
        clair et le nombre de tentatives sur les actions sensibles est limité.
      </p>
    </section>

    <section>
      <h2>Vos droits</h2>
      <p>Vous disposez des droits suivants sur vos données :</p>
      <ul>
        <li>
          accès et copie de vos données, directement depuis
          <NuxtLink :to="ROUTES.profileSecurity"
            >votre profil, dans « Sécurité et données »</NuxtLink
          >
          ou sur demande ;
        </li>
        <li>rectification, directement depuis votre profil ou sur demande ;</li>
        <li>
          effacement, notamment en supprimant votre compte depuis
          <NuxtLink :to="ROUTES.profileSecurity"
            >votre profil, dans « Sécurité et données »</NuxtLink
          >, ou sur demande ;
        </li>
        <li>
          portabilité, dans un format structuré et lisible par machine (fichier JSON téléchargeable
          depuis votre profil, qui comprend vos commentaires, les signalements que vous avez envoyés
          et vos notifications de sortie) ;
        </li>
        <li>
          opposition aux traitements fondés sur l’intérêt légitime, dont la
          <a href="#mesure-audience">mesure d’audience</a>, et limitation du traitement ;
        </li>
        <li>définition de directives sur le sort de vos données après votre décès.</li>
      </ul>
      <p>
        Pour les exercer, écrivez à
        <a :href="`mailto:${contactEmail}`">{{ contactEmail }}</a> depuis l’adresse associée à votre
        compte. Une réponse vous sera apportée dans un délai d’un mois.
      </p>
      <p>
        Si vous estimez que vos droits ne sont pas respectés, vous pouvez introduire une réclamation
        auprès de la
        <a href="https://www.cnil.fr/fr/plaintes" target="_blank" rel="noopener noreferrer">CNIL</a
        >.
      </p>
    </section>

    <section>
      <h2>Modifications</h2>
      <p>
        Cette politique peut évoluer, par exemple lors de l’ajout d’une nouvelle fonctionnalité. La
        date de dernière mise à jour figure en haut de cette page. En cas de changement important,
        vous en serez informé par e-mail ou lors de votre prochaine connexion.
      </p>
    </section>
  </LegalPage>
</template>
