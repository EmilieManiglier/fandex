// Colors
const black = '#000';
const canary = '#f7c643';
const canaryLight = '#fef8e7';
const danger = '#b00020';
const success = '#07641C';
const legend = '#6b6b6b';
const lightGrey = '#f2f2f2';
const seaSerpent = '#4bcbc9';
const seaSerpentMedium = '#9ce2e1';
const seaSerpentLight = '#c4eeed';
const text = '#363636';
const white = '#fff';
const woodpecker = '#ce0d00';
const woodpeckerLight = '#ffe7e5';
const grey98 = '#fbfbfb';
const grey92 = '#eaeaea';
const grey76 = '#c2c2c2';

// Shadows
const focusShadow = '0 0 .38rem rgba(54, 54, 54, 0.3)';
const cardShadow = '0 .25rem .38rem rgba(54, 54, 54, .15)';
const topNavShadow = `0 .5rem .5rem 0 ${canaryLight};`;
const shadowProfilePicture = `0 0 0 .25rem ${canaryLight};`;
const closeModalButtonShadow = '0 0 .875rem 0 rgba(54, 54, 54, .15)';
const upShadow = '0 -.25rem .4375rem 0 rgba(54, 54, 54, .08)';
const whiteShadow = '0 0 .38rem 0 rgba(255, 255, 255, .5)';

module.exports = {
  content: ['./index.html', './src/**/*.{vue,js,ts,jsx,tsx}'],
  theme: {
    colors: {
      white,
      'white-rgba-20': 'rgba(255, 255, 255, .20)',
      black,
      text,
      legend,
      lightGrey,
      danger,
      success,
      seaserpent: {
        default: seaSerpent,
        medium: seaSerpentMedium,
        light: seaSerpentLight
      },
      canary: {
        default: canary,
        light: canaryLight
      },
      woodpecker: {
        default: woodpecker,
        light: woodpeckerLight
      },
      grey: {
        76: grey76,
        92: grey92,
        98: grey98
      }
    },
    fontFamily: {
      sans: ['"Work Sans"', 'sans-serif']
    },
    extend: {
      screens: {
        xs: '560px'
      },
      height: {
        1.5: '.35rem',
        2.5: '.625rem',
        9: '2.25rem',
        160: '40rem',
        auto: 'auto',
        fit: 'fit-content',
        'screen-50': '50vh',
        'screen-75': '75vh'
      },
      width: {
        fit: 'fit-content',
        1.5: '.35rem',
        2.5: '.625rem',
        9: '2.25rem',
        160: '40rem'
      },
      maxWidth: {
        screen: '100vw'
      },
      backgroundColor: {
        transparent: 'transparent'
      },
      backgroundPosition: {
        'right-bottom-25': 'right 0% bottom 25%'
      },
      boxShadow: {
        focus: focusShadow,
        card: cardShadow,
        nav: topNavShadow,
        profile: shadowProfilePicture,
        closeModal: closeModalButtonShadow,
        up: upShadow,
        white: whiteShadow
      },
      gridTemplateRows: {
        'dashboard-layout': 'auto auto 1fr 2fr 1fr auto auto'
      },
      inset: {
        '-2.5': '-.65rem'
      },
      margin: {
        sm: '.35rem'
      },
      maxHeight: {
        90: '90%',
        '3xl': '48rem'
      },
      minHeight: {
        16: '16rem'
      },
      padding: {
        '1/4': '25%',
        2.5: '.625rem'
      },
      zIndex: {
        2: '2'
      }
    }
  }
};
