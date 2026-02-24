/** @type {import('stylelint').Config} */

const ignoreAtRules = [
  'tailwind',
  'apply',
  'variants',
  'responsive',
  'screen',
  'layer',
  'mixin',
  'include',
  'each',
  'theme'
];

export default {
  extends: [
    'stylelint-config-standard',
    'stylelint-config-sass-guidelines'
  ],
  plugins: ['stylelint-scss'],
  customSyntax: 'postcss-html',
  rules: {
    'at-rule-no-unknown': [true, { ignoreAtRules }],
    'scss/at-rule-no-unknown': [true, { ignoreAtRules }],
    'color-function-notation': 'modern',
    'alpha-value-notation': 'percentage',
    'declaration-block-no-duplicate-properties': true,
    'max-nesting-depth': 5,
    'selector-max-compound-selectors': 5,
    'no-descending-specificity': null,
    'order/properties-alphabetical-order': null,
    'selector-no-qualifying-type': null,
    'selector-max-id': 1,
    'selector-type-no-unknown': null,
    'selector-pseudo-element-no-unknown': [
      true,
      {
        ignorePseudoElements: ['/ng.*/']
      }
    ],
    'selector-pseudo-class-no-unknown': [
      true,
      {
        ignorePseudoClasses: ['deep']
      }
    ]
  }
};