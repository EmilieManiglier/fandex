import { workTypes, type WorkType } from '~/types/work';

export type HomeFeature = {
  icon: string;
  title: string;
  description: string;
  items: string[];
};

export type HomeFormat = {
  type: WorkType;
  icon: string;
  description: string;
};

export type HomeFaqItem = {
  question: string;
  answer: string;
};

export const homeFeatures: HomeFeature[] = [
  {
    icon: 'lucide:compass',
    title: 'Découvrir',
    description:
      'Un catalogue unique pour tous vos formats, avec une fiche complète pour chaque œuvre : synopsis, genres, saisons et note de la communauté.',
    items: ['Recherche avec suggestions', 'Filtres et tris', 'Franchises regroupées']
  },
  {
    icon: 'lucide:bookmark-check',
    title: 'Suivre',
    description:
      'Reprenez exactement là où vous vous êtes arrêté, que ce soit un épisode, un chapitre ou une saison.',
    items: ['Épisode, chapitre, saison', 'Notes de 0 à 10']
  },
  {
    icon: 'lucide:list-checks',
    title: 'Organiser',
    description:
      'Trois listes prêtes à l’emploi dès l’inscription, et autant de listes personnalisées que vous le souhaitez.',
    items: ['Favoris, À voir, Vu', 'Listes personnalisées']
  },
  {
    icon: 'lucide:message-circle',
    title: 'Partager',
    description:
      'Donnez votre avis à la communauté ou gardez vos impressions pour vous : chaque commentaire est public ou privé.',
    items: ['Commentaires publics', 'Notes privées']
  },
  {
    icon: 'lucide:sliders-horizontal',
    title: 'Personnaliser',
    description:
      'Choisissez les formats et les langues qui vous intéressent : le catalogue n’affiche que ce que vous voulez voir.',
    items: ['Avatar et profil', 'Formats et langues préférés']
  }
];

export const homeFormats: HomeFormat[] = [
  {
    type: workTypes.MOVIE,
    icon: 'lucide:clapperboard',
    description:
      'Des derniers blockbusters aux classiques, retrouvez chaque film avec son synopsis, sa date de sortie et la note de la communauté. Gardez-le pour plus tard dans « À voir » ou marquez-le « Vu ».'
  },
  {
    type: workTypes.SERIE,
    icon: 'lucide:tv',
    description:
      'Suivez vos séries saison par saison et épisode par épisode. Fandex se souvient de votre progression pour que vous sachiez toujours où reprendre.'
  },
  {
    type: workTypes.ANIME,
    icon: 'lucide:sparkles',
    description:
      'Shōnen, seinen, slice of life… Suivez vos animés épisode après épisode, filtrez par langue et retrouvez toutes les saisons d’une même franchise.'
  },
  {
    type: workTypes.MANGA,
    icon: 'lucide:book-open',
    description:
      'Notez le chapitre auquel vous vous êtes arrêté et reprenez votre lecture sans chercher. Vos mangas terminés rejoignent votre liste « Lu ».'
  },
  {
    type: workTypes.MANHWA,
    icon: 'lucide:smartphone',
    description:
      'Webtoons et manhwas coréens ont leur place à part entière : suivez vos chapitres, notez vos séries préférées et découvrez les plus appréciées.'
  }
];

export const homeFaq: HomeFaqItem[] = [
  {
    question: 'Qu’est-ce que Fandex ?',
    answer:
      'Fandex est une bibliothèque en ligne pour suivre tout ce que vous regardez et lisez : films, séries, animés, mangas et manhwas. Vous y notez vos œuvres, suivez votre progression et les rangez dans des listes.'
  },
  {
    question: 'Fandex est-il gratuit ?',
    answer:
      'Oui. La création d’un compte est gratuite et le catalogue est consultable sans être connecté.'
  },
  {
    question: 'Quels types de contenus puis-je suivre ?',
    answer:
      'Le catalogue regroupe des films, des séries, des animés, des mangas et des manhwas. Les œuvres d’une même franchise sont regroupées pour s’y retrouver facilement.'
  },
  {
    question: 'Comment suivre ma progression ?',
    answer:
      'Depuis la fiche d’une œuvre, indiquez l’épisode, le chapitre ou la saison où vous en êtes. Fandex le garde en mémoire pour que vous repreniez au bon endroit.'
  },
  {
    question: 'Mes commentaires sont-ils visibles par les autres ?',
    answer:
      'C’est vous qui choisissez : chaque commentaire peut être public, pour le partager avec la communauté, ou privé, pour garder une note personnelle.'
  },
  {
    question: 'Puis-je masquer les formats qui ne m’intéressent pas ?',
    answer:
      'Oui. Depuis votre profil, dans « Mes préférences », vous choisissez les formats et les langues à afficher dans le catalogue.'
  },
  {
    question: 'Existe-t-il une application Fandex ?',
    answer:
      'Oui. Fandex est une application web (PWA) : elle s’installe depuis votre navigateur, sans passer par un store, sur iPhone, iPad, Android et ordinateur. Le tutoriel « Installer l’application », accessible en bas de chaque page, détaille la marche à suivre pour chaque navigateur.'
  }
];
