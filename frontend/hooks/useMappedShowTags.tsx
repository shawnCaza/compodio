import { Tag } from "./queries/tags"
import { useTagsQuery } from "./queries/tags"
import { tagHref } from "../functions/tagUrls"


export function useMappedShowTags( showTagIds: Array<number>, maxTags:number|null=null) {
    const allTags =  useTagsQuery() ?? null;
    if(allTags){
        const showTags= showTagIds.reduce((tags:Tag[], tagId, idx) => {
                // if tagId is not in allTags, return tags
            if(!allTags[tagId]){
                return tags;
            }
            tags.push(allTags[tagId])
            
            return tags;
        },[])

        // sort tags by frequency

        showTags.sort((a:Tag, b:Tag) => a.freq - b.freq);
        
        let visibleTags = showTags;
        if(maxTags && maxTags < showTags.length){
            const leastFrequentTags = showTags.slice(0, maxTags-1)
            
            const mostCommonTag = showTags[showTags.length-1]
            
            visibleTags = [...leastFrequentTags, mostCommonTag];
        }

        return visibleTags.map(tag => ({ ...tag, href: tagHref(allTags, tag) }));
    } else {
        return [];
    }
  }
