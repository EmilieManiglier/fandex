// Mirror of the API SearchNormalizer (api/lib/search_normalizer.rb): both must stay identical, otherwise the
// dropdown highlights and match hints disagree with the results returned by the API.
//
// Steps, applied to each grapheme (base character + its combining marks):
//   NFKD -> remove accents of latin/greek/cyrillic letters -> NFC -> lowercase -> expand ligatures
//   -> "&" into " and " -> punctuation into spaces
// then whitespace runs are squished into one space and the result is trimmed.
//
// Working per grapheme keeps, for every normalized character, the range of the original text it comes from,
// so a match found in the normalized text can be highlighted in the original one even when normalization
// changes lengths ("Œ" => "oe", "ﬁ" => "fi", decomposed accents...). It also matches Ruby's `downcase`,
// which has no context rules (the Greek final sigma stays "σ", whereas JS lowercases a whole word "ΣΑΣ" to "σας").

const LIGATURES: Record<string, string> = { œ: 'oe', æ: 'ae', ß: 'ss', ø: 'o', đ: 'd', ł: 'l' };
const LIGATURES_REGEX = /[œæßøđł]/g;
const ACCENTS_REGEX = /(?<=[\p{Script=Latin}\p{Script=Greek}\p{Script=Cyrillic}])\p{Mn}+/gu;
const PUNCTUATION_REGEX = /\p{P}/gu;
// Ruby's \s only matches ASCII whitespace (NFKD already turns other Unicode spaces into " ")
const WHITESPACE_REGEX = /^[ \t\n\v\f\r]$/;
// Fallback when Intl.Segmenter is unavailable: a base character with what extends it, i.e. combining marks,
// Hangul vowel/final jamo (decomposed syllables) and halfwidth katakana voicing marks (ﾞ ﾟ)
const GRAPHEME_FALLBACK_REGEX =
  /[^\p{M}\u1160-\u11FF\uFF9E\uFF9F][\p{M}\u1160-\u11FF\uFF9E\uFF9F]*|[\p{M}\u1160-\u11FF\uFF9E\uFF9F]+/gu;

export type NormalizedText = {
  text: string;
  // For each UTF-16 index of `text`: start and end (exclusive) of the original grapheme it comes from
  starts: number[];
  ends: number[];
};

export type HighlightPart = { text: string; match: boolean };

let segmenter: Intl.Segmenter | null | undefined;

function graphemes(text: string): { segment: string; index: number }[] {
  if (segmenter === undefined) {
    segmenter =
      typeof Intl !== 'undefined' && 'Segmenter' in Intl
        ? new Intl.Segmenter(undefined, { granularity: 'grapheme' })
        : null;
  }

  if (segmenter)
    return Array.from(segmenter.segment(text), ({ segment, index }) => ({ segment, index }));

  return Array.from(text.matchAll(GRAPHEME_FALLBACK_REGEX), (match) => ({
    segment: match[0],
    index: match.index ?? 0
  }));
}

function normalizeGrapheme(grapheme: string): string {
  return grapheme
    .normalize('NFKD')
    .replace(ACCENTS_REGEX, '')
    .normalize('NFC')
    .toLowerCase()
    .replace(LIGATURES_REGEX, (ligature) => LIGATURES[ligature] ?? ligature)
    .replace(/&/g, ' and ')
    .replace(PUNCTUATION_REGEX, ' ');
}

export function normalizeForSearchWithOffsets(text: string): NormalizedText {
  const result: NormalizedText = { text: '', starts: [], ends: [] };
  let pendingSpace: { start: number; end: number } | null = null;

  for (const { segment, index } of graphemes(text)) {
    const start = index;
    const end = index + segment.length;

    for (const char of normalizeGrapheme(segment).split('')) {
      if (WHITESPACE_REGEX.test(char)) {
        // Squished into a single space, only emitted if followed by visible text (trim)
        pendingSpace ??= { start, end };
        continue;
      }

      if (pendingSpace && result.text) {
        result.text += ' ';
        result.starts.push(pendingSpace.start);
        result.ends.push(pendingSpace.end);
      }
      pendingSpace = null;

      result.text += char;
      result.starts.push(start);
      result.ends.push(end);
    }
  }

  return result;
}

export function normalizeForSearch(text: string): string {
  return normalizeForSearchWithOffsets(text).text;
}

// Like the API (SearchQuery::TRIGRAM_MIN_LENGTH), a shorter term only matches the start of a title
const SHORT_TERM_MAX_LENGTH = 2;

// Whether `text` matches `term` like the API search (both normalized): a short term starts the text,
// a longer one is in it, whole or as all its words in any order
export function matchesSearchTerm(text: string, term: string): boolean {
  const normalizedTerm = normalizeForSearch(term);
  const normalizedText = normalizeForSearch(text);
  if (!normalizedTerm) return false;
  if (normalizedTerm.length <= SHORT_TERM_MAX_LENGTH)
    return normalizedText.startsWith(normalizedTerm);

  return (
    normalizedText.includes(normalizedTerm) ||
    normalizedTerm.split(' ').every((word) => normalizedText.includes(word))
  );
}

// Splits `text` around the match of `term` (both normalized), on original grapheme boundaries: the whole term
// when found (only at the start for a short term), otherwise the first occurrence of each of its words
export function highlightSearchMatch(text: string, term: string): HighlightPart[] {
  const normalizedTerm = normalizeForSearch(term);
  const normalizedText = normalizeForSearchWithOffsets(text);
  if (!normalizedTerm) return [{ text, match: false }];
  if (
    normalizedTerm.length <= SHORT_TERM_MAX_LENGTH &&
    !normalizedText.text.startsWith(normalizedTerm)
  )
    return [{ text, match: false }];

  const searched = normalizedText.text.includes(normalizedTerm)
    ? [normalizedTerm]
    : [...new Set(normalizedTerm.split(' '))];

  const ranges = searched
    .map((part) => ({ index: normalizedText.text.indexOf(part), length: part.length }))
    .filter(({ index }) => index !== -1)
    .map(({ index, length }) => ({
      start: normalizedText.starts[index] ?? 0,
      end: normalizedText.ends[index + length - 1] ?? text.length
    }))
    .sort((a, b) => a.start - b.start)
    // Overlapping words (e.g. "hunt" and "hunter") are merged into one highlight
    .reduce<{ start: number; end: number }[]>((merged, range) => {
      const last = merged.at(-1);
      if (last && range.start <= last.end) last.end = Math.max(last.end, range.end);
      else merged.push({ ...range });
      return merged;
    }, []);

  if (!ranges.length) return [{ text, match: false }];

  const parts = ranges.flatMap((range, rangeIndex) => [
    { text: text.slice(ranges[rangeIndex - 1]?.end ?? 0, range.start), match: false },
    { text: text.slice(range.start, range.end), match: true }
  ]);
  parts.push({ text: text.slice(ranges.at(-1)!.end), match: false });

  return parts.filter((part) => part.text);
}
