import { useShowsQuery, type Show } from './queries/shows';
import { shuffleArray } from '../functions/utility/shuffleArray';

const recommendedShowIds = new Set([
  '99', '146', '200', '83', '112', '175', '206', '94', '90', '118', '150', '126',
  '270053', '270105', '270056', '270042', '270114', '269984', '270100', '159',
  '193', '1344', '3033', '270094',
  '178',    // EqualizingXDistort (CIUT)
  '1491',   // Industry Tactics (CFRU)
  '270039', // International Radio Report (CKUT)
  '111',    // Tales from the Bridge (CFRU)
  '219',    // Electric Sense (CIUT)
  '182',    // No Beat Radio (CIUT)
  '967602', // Radio Recall (CIUT)
  '270135', // Lesbo-sons (CKUT)
  '1638816', // The Gigi Brown Experience (CJLO)
]);

const recommendedArchiveShowSlugs = new Set([
  'cfro-accordion-noir',
  'wmbr-near-and-far',
  'wwoz-traditional-jazz-with-the-jazz-police',
]);

const dayInMilliseconds = 24 * 60 * 60 * 1000;
const recommendationAgeInDays = 90;
const torontoCalendar = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'America/Toronto',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
});

export function useRecommendedShows(): Show[] {
  const shows = useShowsQuery();
  if (!shows) return [];

  // Episode dates in the catalog use Toronto local time.
  const todayParts = Object.fromEntries(
    torontoCalendar.formatToParts(new Date()).map(({ type, value }) => [type, value]),
  );
  const today = Date.parse(`${todayParts.year}-${todayParts.month}-${todayParts.day}T00:00:00Z`);
  const cutoff = today - recommendationAgeInDays * dayInMilliseconds;

  const activeRecommendations = shows.filter(show => {
    const hasRecommendedRecording = show.mp3 && show.slug && recommendedArchiveShowSlugs.has(show.slug);
    if (!recommendedShowIds.has(show.id) && !hasRecommendedRecording) return false;

    const episodeDay = Date.parse(`${show.newestEpDate?.slice(0, 10)}T00:00:00Z`);
    return episodeDay >= cutoff && episodeDay <= today;
  });

  return shuffleArray(activeRecommendations).slice(0, 15);
}
