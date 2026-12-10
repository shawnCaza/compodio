import { useQueryClient } from 'react-query';
import { recordSearch } from '../../../functions/showInteractions';
import { useCallback, useState } from 'react';
import { useRouter } from 'next/router';
import { Show, useCatalog } from '../../../hooks/queries/shows';
import { getShowSearch } from '../../../hooks/useShowSearch';
import ComboBoxSearch from './ComboBox/ComboBox';
import { useMenuStore } from '../../../stores/menuStore';

interface FuseResult { item: Show; score?: number; refIndex: number }

export default function Search() {
  const [active, setActive] = useState(false);
  const { data: shows, isError, refetch } = useCatalog(active);
  const client = useQueryClient();
  const router = useRouter();
  const handleSearch = useCallback((input: string) => {
    if (!input || !shows) return [];
    return [...getShowSearch(shows).search(input).slice(0, 5), input];
  }, [shows]);
  function handleSelection(selected: FuseResult | string) {
    useMenuStore.getState().closeMenu();
    if (typeof selected === 'string') {
      recordSearch(selected, client);
      router.push({ pathname: '/search', query: { s: selected } });
    } else {
      router.push(`/shows/${selected.item.slug}`);
    }
  }
  return <>
    <ComboBoxSearch handleSearch={handleSearch} handleSelection={handleSelection} onFocus={() => setActive(true)} loading={active && !shows && !isError} />
    {active && isError && <span>Could not load shows. <button onClick={() => refetch()}>Retry</button></span>}
  </>;
}
