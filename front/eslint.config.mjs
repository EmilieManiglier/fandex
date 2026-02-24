import eslint from '@eslint/js';
import pluginVue from 'eslint-plugin-vue';

const isDevMode = process.env.NODE_ENV !== 'production' && process.env.NODE_ENV !== 'staging';

export default [
  eslint.configs.recommended,
  ...pluginVue.configs['flat/recommended'],
  {
    rules: {
      'no-console': isDevMode ? 'off' : 'error',
      'no-debugger': isDevMode ? 'off' : 'error',
      'no-undef': 'off',
      'vue/no-v-html': 'error',
      'vue/component-name-in-template-casing': [
        'error',
        'PascalCase',
        {
          ignores: []
        }
      ],
      'vue/no-multiple-template-root': 'off',
      'vue/multi-word-component-names': 'off',
      'no-use-before-define': 'off',
      'prefer-const': 1,
      complexity: [1, 22],
      semi: ['error', 'always']
    }
  },
  {
    ignores: [
      '.yarn/*',
      '**/*.css',
      '**/*.json',
      '**/*.sass',
      '**/*.scss',
      '**/*.xml',
      '/*.config.cjs',
      '/*.config.js',
      'dist/*',
      'node_modules/*',
      'public/*'
    ]
  }
];
