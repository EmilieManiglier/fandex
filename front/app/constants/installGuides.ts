import {
  installBrowsers,
  installDevices,
  type InstallDevice,
  type InstallGuide,
  type InstallStep
} from '~/types/installGuide';

export const installDeviceTabs: { value: InstallDevice; label: string; icon: string }[] = [
  { value: installDevices.IOS, label: 'iPhone / iPad', icon: 'mdi:apple' },
  { value: installDevices.ANDROID, label: 'Android', icon: 'mdi:android' },
  { value: installDevices.DESKTOP, label: 'Ordinateur', icon: 'lucide:monitor' }
];

const phoneHomeStep: InstallStep = {
  title: 'Ouvrez Fandex depuis l’écran d’accueil',
  description:
    'L’icône Fandex rejoint vos applications. Elle ouvre le site en plein écran, sans la barre du navigateur.',
  screen: { home: true }
};

const desktopHomeStep: InstallStep = {
  title: 'Retrouvez Fandex comme une application',
  description:
    'Fandex s’ouvre dans sa propre fenêtre. Vous le retrouvez dans le menu Démarrer, le Launchpad ou épinglé à la barre des tâches.',
  screen: { home: true }
};

export const installGuides: InstallGuide[] = [
  {
    device: installDevices.IOS,
    browser: installBrowsers.SAFARI,
    label: 'Safari',
    icon: 'mdi:apple-safari',
    steps: [
      {
        title: 'Touchez le bouton Partager',
        description:
          'C’est le carré avec une flèche vers le haut, dans la barre d’outils. Sur iOS 26, touchez d’abord « ••• » à droite de la barre d’adresse, puis « Partager ».',
        screen: {
          addressBar: 'bottom',
          bottomBar: [
            { icon: 'lucide:chevron-left', label: 'Précédent' },
            { icon: 'lucide:chevron-right', label: 'Suivant' },
            { icon: 'lucide:share', label: 'Partager', highlighted: true },
            { icon: 'lucide:book-open', label: 'Signets' },
            { icon: 'lucide:copy', label: 'Onglets' }
          ]
        }
      },
      {
        title: 'Choisissez « Sur l’écran d’accueil »',
        description:
          'Faites défiler la liste des actions vers le bas. Selon la version d’iOS, l’option peut se trouver derrière « Plus ».',
        screen: {
          addressBar: 'bottom',
          menu: {
            placement: 'sheet',
            items: [
              { icon: 'lucide:copy', label: 'Copier' },
              { icon: 'lucide:glasses', label: 'Ajouter à la liste de lecture' },
              { icon: 'lucide:book-open', label: 'Ajouter un signet' },
              { icon: 'lucide:star', label: 'Ajouter aux favoris' },
              { icon: 'lucide:square-plus', label: 'Sur l’écran d’accueil', highlighted: true }
            ]
          }
        }
      },
      {
        title: 'Touchez « Ajouter »',
        description:
          'Laissez l’option « Ouvrir en tant qu’app web » activée si elle est proposée, puis validez en haut à droite.',
        screen: {
          dialog: {
            variant: 'ios',
            title: 'Sur l’écran d’accueil',
            description: 'Fandex',
            toggle: 'Ouvrir en tant qu’app web',
            confirm: 'Ajouter',
            cancel: 'Annuler'
          }
        }
      },
      phoneHomeStep
    ],
    note: 'Vous utilisez Chrome, Edge ou Firefox sur votre iPhone ou votre iPad ? Touchez le bouton Partager dans la barre d’adresse : les étapes suivantes sont les mêmes.'
  },
  {
    device: installDevices.ANDROID,
    browser: installBrowsers.CHROME,
    label: 'Chrome',
    icon: 'mdi:google-chrome',
    steps: [
      {
        title: 'Ouvrez le menu ⋮',
        description: 'Touchez les trois points en haut à droite de l’écran.',
        screen: {
          addressBar: 'top',
          barControls: [
            { icon: 'lucide:plus', label: 'Nouvel onglet' },
            { icon: 'lucide:square', label: 'Onglets' },
            { icon: 'lucide:ellipsis-vertical', label: 'Menu', highlighted: true }
          ]
        }
      },
      {
        title: 'Touchez « Installer l’application »',
        description:
          'Selon la version de Chrome, l’option s’appelle aussi « Ajouter à l’écran d’accueil ».',
        screen: {
          addressBar: 'top',
          menu: {
            placement: 'top-right',
            items: [
              { icon: 'lucide:plus', label: 'Nouvel onglet' },
              { icon: 'lucide:history', label: 'Historique' },
              { icon: 'lucide:download', label: 'Téléchargements' },
              { icon: 'lucide:star', label: 'Favoris' },
              { icon: 'lucide:smartphone', label: 'Installer l’application', highlighted: true },
              { icon: 'lucide:settings', label: 'Paramètres' }
            ]
          }
        }
      },
      {
        title: 'Confirmez avec « Installer »',
        description: 'Chrome ajoute l’icône Fandex à votre écran d’accueil en quelques secondes.',
        screen: {
          addressBar: 'top',
          dialog: {
            variant: 'card',
            title: 'Installer l’application ?',
            description: 'Fandex',
            confirm: 'Installer',
            cancel: 'Annuler'
          }
        }
      },
      phoneHomeStep
    ]
  },
  {
    device: installDevices.ANDROID,
    browser: installBrowsers.SAMSUNG,
    label: 'Samsung Internet',
    icon: 'lucide:globe',
    steps: [
      {
        title: 'Ouvrez le menu ≡',
        description: 'Touchez les trois traits en bas à droite de l’écran.',
        screen: {
          addressBar: 'top',
          bottomBar: [
            { icon: 'lucide:chevron-left', label: 'Précédent' },
            { icon: 'lucide:chevron-right', label: 'Suivant' },
            { icon: 'lucide:house', label: 'Accueil' },
            { icon: 'lucide:star', label: 'Favoris' },
            { icon: 'lucide:copy', label: 'Onglets' },
            { icon: 'lucide:menu', label: 'Menu', highlighted: true }
          ]
        }
      },
      {
        title: 'Touchez « Ajouter la page à »',
        description: 'L’option se trouve parmi les raccourcis du menu.',
        screen: {
          addressBar: 'top',
          menu: {
            placement: 'sheet',
            items: [
              { icon: 'lucide:star', label: 'Favoris' },
              { icon: 'lucide:square-plus', label: 'Ajouter la page à', highlighted: true },
              { icon: 'lucide:download', label: 'Téléchargements' },
              { icon: 'lucide:history', label: 'Historique' },
              { icon: 'lucide:settings', label: 'Paramètres' }
            ]
          }
        }
      },
      {
        title: 'Choisissez « Écran d’accueil »',
        description: 'Samsung Internet vous demande où ajouter la page.',
        screen: {
          addressBar: 'top',
          menu: {
            placement: 'sheet',
            title: 'Ajouter la page à',
            items: [
              { icon: 'lucide:star', label: 'Favoris' },
              { icon: 'lucide:layout-grid', label: 'Accès rapide' },
              { icon: 'lucide:smartphone', label: 'Écran d’accueil', highlighted: true }
            ]
          }
        }
      },
      {
        title: 'Confirmez avec « Ajouter »',
        description: 'L’icône Fandex est ajoutée à votre écran d’accueil.',
        screen: {
          addressBar: 'top',
          dialog: {
            variant: 'card',
            title: 'Ajouter à l’écran d’accueil',
            description: 'Fandex',
            confirm: 'Ajouter',
            cancel: 'Annuler'
          }
        }
      },
      phoneHomeStep
    ],
    note: 'Une icône d’installation peut aussi apparaître directement dans la barre d’adresse : touchez-la puis confirmez avec « Installer ».'
  },
  {
    device: installDevices.ANDROID,
    browser: installBrowsers.FIREFOX,
    label: 'Firefox',
    icon: 'mdi:firefox',
    steps: [
      {
        title: 'Ouvrez le menu ⋮',
        description:
          'Touchez les trois points, en haut ou en bas de l’écran selon la position de votre barre d’adresse.',
        screen: {
          addressBar: 'top',
          barControls: [
            { icon: 'lucide:square', label: 'Onglets' },
            { icon: 'lucide:ellipsis-vertical', label: 'Menu', highlighted: true }
          ]
        }
      },
      {
        title: 'Touchez « Ajouter à l’écran d’accueil »',
        description:
          'Selon la version de Firefox, l’option s’appelle « Installer » ou se trouve dans le sous-menu « Plus ».',
        screen: {
          addressBar: 'top',
          menu: {
            placement: 'top-right',
            items: [
              { icon: 'lucide:plus', label: 'Nouvel onglet' },
              { icon: 'lucide:bookmark', label: 'Marque-pages' },
              { icon: 'lucide:history', label: 'Historique' },
              {
                icon: 'lucide:square-plus',
                label: 'Ajouter à l’écran d’accueil',
                highlighted: true
              },
              { icon: 'lucide:settings', label: 'Paramètres' }
            ]
          }
        }
      },
      {
        title: 'Confirmez avec « Ajouter »',
        description: 'Android vous demande de valider l’ajout de l’icône.',
        screen: {
          addressBar: 'top',
          dialog: {
            variant: 'card',
            title: 'Ajouter à l’écran d’accueil',
            description: 'Fandex',
            confirm: 'Ajouter',
            cancel: 'Annuler'
          }
        }
      },
      phoneHomeStep
    ]
  },
  {
    device: installDevices.DESKTOP,
    browser: installBrowsers.CHROME,
    label: 'Chrome',
    icon: 'mdi:google-chrome',
    steps: [
      {
        title: 'Cliquez sur l’icône d’installation',
        description:
          'Elle apparaît à droite de la barre d’adresse. Pas d’icône ? Ouvrez le menu ⋮, puis « Caster, enregistrer et partager » et « Installer la page en tant qu’application ».',
        screen: {
          addressBar: 'top',
          addressControls: [
            { icon: 'lucide:monitor-down', label: 'Installer Fandex', highlighted: true },
            { icon: 'lucide:star', label: 'Ajouter aux favoris' }
          ],
          barControls: [{ icon: 'lucide:ellipsis-vertical', label: 'Menu' }]
        }
      },
      {
        title: 'Cliquez sur « Installer »',
        description: 'Chrome vous demande de confirmer l’installation.',
        screen: {
          addressBar: 'top',
          addressControls: [
            { icon: 'lucide:monitor-down', label: 'Installer Fandex' },
            { icon: 'lucide:star', label: 'Ajouter aux favoris' }
          ],
          barControls: [{ icon: 'lucide:ellipsis-vertical', label: 'Menu' }],
          dialog: {
            variant: 'popover',
            title: 'Installer l’application ?',
            description: 'Fandex',
            confirm: 'Installer',
            cancel: 'Annuler'
          }
        }
      },
      desktopHomeStep
    ]
  },
  {
    device: installDevices.DESKTOP,
    browser: installBrowsers.EDGE,
    label: 'Edge',
    icon: 'mdi:microsoft-edge',
    steps: [
      {
        title: 'Cliquez sur l’icône « Application disponible »',
        description:
          'Elle apparaît à droite de la barre d’adresse. Pas d’icône ? Ouvrez le menu …, puis « Applications » et « Installer ce site en tant qu’application ».',
        screen: {
          addressBar: 'top',
          addressControls: [
            { icon: 'lucide:app-window', label: 'Application disponible', highlighted: true },
            { icon: 'lucide:star', label: 'Ajouter aux favoris' }
          ],
          barControls: [{ icon: 'lucide:ellipsis', label: 'Paramètres et plus' }]
        }
      },
      {
        title: 'Cliquez sur « Installer »',
        description: 'Edge vous demande de confirmer l’installation.',
        screen: {
          addressBar: 'top',
          addressControls: [
            { icon: 'lucide:app-window', label: 'Application disponible' },
            { icon: 'lucide:star', label: 'Ajouter aux favoris' }
          ],
          barControls: [{ icon: 'lucide:ellipsis', label: 'Paramètres et plus' }],
          dialog: {
            variant: 'popover',
            title: 'Installer l’application Fandex',
            description: 'Fandex',
            confirm: 'Installer',
            cancel: 'Pas maintenant'
          }
        }
      },
      desktopHomeStep
    ]
  },
  {
    device: installDevices.DESKTOP,
    browser: installBrowsers.SAFARI,
    label: 'Safari (Mac)',
    icon: 'mdi:apple-safari',
    steps: [
      {
        title: 'Ouvrez le menu « Fichier »',
        description: 'Il se trouve dans la barre des menus, en haut de l’écran.',
        screen: {
          addressBar: 'top',
          menuBar: [
            { icon: 'mdi:apple', label: 'Safari' },
            { icon: '', label: 'Fichier', highlighted: true },
            { icon: '', label: 'Édition' },
            { icon: '', label: 'Présentation' }
          ]
        }
      },
      {
        title: 'Choisissez « Ajouter au Dock… »',
        description:
          'Vous pouvez aussi passer par le bouton Partager de la barre d’outils, puis « Ajouter au Dock ».',
        screen: {
          addressBar: 'top',
          menuBar: [
            { icon: 'mdi:apple', label: 'Safari' },
            { icon: '', label: 'Fichier' },
            { icon: '', label: 'Édition' },
            { icon: '', label: 'Présentation' }
          ],
          menu: {
            placement: 'top-left',
            items: [
              { icon: '', label: 'Nouvelle fenêtre' },
              { icon: '', label: 'Nouvel onglet' },
              { icon: '', label: 'Ouvrir un fichier…' },
              { icon: '', label: 'Ajouter au Dock…', highlighted: true },
              { icon: '', label: 'Exporter au format PDF…' }
            ]
          }
        }
      },
      {
        title: 'Cliquez sur « Ajouter »',
        description: 'Fandex est ajouté au Dock et dans le dossier Applications.',
        screen: {
          addressBar: 'top',
          dialog: {
            variant: 'card',
            title: 'Ajouter au Dock',
            description: 'Fandex',
            confirm: 'Ajouter',
            cancel: 'Annuler'
          }
        }
      },
      desktopHomeStep
    ],
    note: 'L’ajout au Dock nécessite macOS Sonoma (14) ou une version plus récente.'
  },
  {
    device: installDevices.DESKTOP,
    browser: installBrowsers.FIREFOX,
    label: 'Firefox',
    icon: 'mdi:firefox',
    steps: [],
    unsupported:
      'Firefox sur ordinateur ne permet pas encore d’installer une application web sur la plupart des systèmes. Pour installer Fandex, ouvrez le site avec Chrome, Edge ou Safari sur Mac : vos listes et votre compte restent les mêmes.'
  }
];
