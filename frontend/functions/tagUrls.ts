import type { Tag, TagMap } from '../hooks/queries/tags';

function tagSlug(name: string) {
  return name.replace(/ +/g, '-');
}

export function resolveTag(tags: TagMap, segment: string): Tag | undefined {
  const catalog = Object.values(tags);
  const exactMatch = catalog.find(tag => tag.tag === segment);
  if (exactMatch) return exactMatch;

  const slugMatches = catalog.filter(tag => tagSlug(tag.tag) === segment);
  return slugMatches.length === 1 ? slugMatches[0] : undefined;
}

export function tagHref(tags: TagMap, tag: Tag) {
  const slug = tagSlug(tag.tag);
  const segment = slug === tag.tag || resolveTag(tags, slug)?.id === tag.id ? slug : tag.tag;
  return `/tags/${encodeURIComponent(segment)}`;
}
