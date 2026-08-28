import DOMPurify from 'isomorphic-dompurify';

const defaultSanitizeOptions = {
  ALLOWED_TAGS: [
    'p',
    'br',
    'strong',
    'em',
    'ul',
    'ol',
    'li',
    'a',
    'span',
    'table',
    'thead',
    'tbody',
    'tr',
    'th',
    'td',
    'hr',
    'h1',
    'h2',
    'h3',
    'h4',
    'h5',
    'h6',
    'blockquote'
  ],
  ALLOWED_ATTR: ['href', 'target', 'rel', 'style']
};

const ALLOWED_CSS_PROPERTIES = [
  'color',
  'background-color',
  'background',
  'font-size',
  'font-weight',
  'font-style',
  'font-family',
  'text-align',
  'text-decoration',
  'text-transform',
  'line-height',
  'letter-spacing',
  'word-spacing',
  'display',
  'vertical-align',
  'opacity',
  'list-style',
  'list-style-type'
];

function sanitizeStyle(style: string): string {
  return style
    .split(';')
    .map((declaration) => declaration.trim())
    .filter((declaration) => {
      if (!declaration) return false;
      const [property] = declaration.split(':');
      if (!property) return false;
      const cleanProperty = property.trim().toLowerCase();
      return ALLOWED_CSS_PROPERTIES.includes(cleanProperty);
    })
    .join('; ');
}

type SanitizeHtmlOptions = Parameters<typeof DOMPurify.sanitize>[1];

export function sanitizeHtml(html: string, options?: SanitizeHtmlOptions): string {
  if (!html) return '';

  DOMPurify.addHook('uponSanitizeAttribute', (node, data) => {
    if (data.attrName === 'style') {
      data.attrValue = sanitizeStyle(data.attrValue);
    }
  });

  const clean = DOMPurify.sanitize(html, {
    ...defaultSanitizeOptions,
    ...options
  });

  DOMPurify.removeHook('uponSanitizeAttribute');

  return clean;
}

export function sanitizeTextContent(html?: string | null): string {
  return sanitizeHtml(html ?? '')
    .replace(/<[^>]*>/g, ' ')
    .trim();
}

export function sanitizeHeadingContent(html?: string | null): string {
  return sanitizeHtml(html ?? '')
    .replace(/<p>/g, '<span class="title-block">')
    .replace(/<\/p>/g, '</span>');
}
