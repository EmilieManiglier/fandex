const languageDisplayNames = new Intl.DisplayNames(['fr'], {
  type: 'language',
  fallback: 'none'
});

export const getLanguageName = (code: string): string => {
  return languageDisplayNames.of(code.toLowerCase()) ?? '';
};

export const getLanguageOptions = () => {
  return [
    'ar',
    'da',
    'de',
    'el',
    'en',
    'es',
    'fi',
    'fr',
    'he',
    'hi',
    'id',
    'it',
    'ja',
    'ko',
    'my',
    'nl',
    'no',
    'pl',
    'pt',
    'ro',
    'ru',
    'sa',
    'se',
    'sv',
    'th',
    'tr',
    'zh'
  ].flatMap((code) => {
    const name = getLanguageName(code);
    return name ? [{ label: name, value: code }] : [];
  });
};
