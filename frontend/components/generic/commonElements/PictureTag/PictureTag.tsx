import { useCallback } from 'react';
import styles from './PictureTag.module.scss'

interface PictureTagProps{
    loading: 'eager' | 'lazy' | undefined,
    alt: string,
    imageSizes: Array<{'w':number,'h':number}>,
    baseUrl: string,
    displaySizes: string,
    defaultImage: string,
    defaultWidth: number,
    defaultHeight: number,
    onError?: () => void,
  }


function PictureTag({loading, alt, imageSizes, baseUrl, displaySizes, defaultImage, defaultWidth, defaultHeight, onError}:PictureTagProps) {
        const checkImage = useCallback((image: HTMLImageElement | null) => {
            // The request can fail before React hydrates a server-rendered card.
            if (image?.complete && image.currentSrc && image.naturalWidth === 0) onError?.();
        }, [onError]);


        let webpSrcSetArray = [];
        let jpgSrcSetArray = [];
        for (const size of imageSizes) {
            webpSrcSetArray.push(`${baseUrl}_${size['w']}.webp ${size['w']}w`);
            jpgSrcSetArray.push(`${baseUrl}_${size['w']}.jpg ${size['w']}w`);
        }

        return (
            <>
                <picture >
                    <source srcSet={webpSrcSetArray.toString()} sizes={displaySizes} type="image/webp"/>
                    <source srcSet={jpgSrcSetArray.toString()} sizes={displaySizes} type="image/jpeg"/>
                    <img ref={onError ? checkImage : undefined} onError={onError} className={styles.cardImg} src={defaultImage} alt={alt} loading={loading}  width={`${defaultWidth}px`} height={`${defaultHeight}px`} />
                </picture>
            </>
        )
    }


export default PictureTag;
