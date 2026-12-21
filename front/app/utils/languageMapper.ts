const languageDisplayNames = new Intl.DisplayNames(['fr'], {
  type: 'language',
  fallback: 'none'
});

// A malformed code (e.g. typed by hand) makes Intl throw a RangeError: it has no name
export const getLanguageName = (code: string): string => {
  try {
    return languageDisplayNames.of(code.toLowerCase()) ?? '';
  } catch {
    return '';
  }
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
