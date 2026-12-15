import { Show } from "../hooks/queries/shows"

interface ImgParams {
  baseUrl: string,
  defaultImage: string,
  imageSizes: Array<{ w: number; h: number }>,
  w2HRatio: number,
  needsPadding: boolean,
}

export type {ImgParams};

export default function showImgParams(show: Pick<Show, 'sizes' | 'slug'>): ImgParams | undefined {

    if (!show.sizes) {
      return undefined;
    }
 
    let parsedSizes: unknown;
    try {
      parsedSizes = JSON.parse(show.sizes);
    } catch {
      return undefined;
    }
    if (!Array.isArray(parsedSizes)) return undefined;

    const imageSizes: Array<{ w: number; h: number }> = parsedSizes
      .filter((size): size is { w: number; h: number } =>
        size != null && Number.isSafeInteger(size.w) && size.w > 0 &&
        Number.isSafeInteger(size.h) && size.h > 0)
      .sort((a, b) => b.w - a.w);
    if (imageSizes.length === 0) return undefined;

    const baseUrl: string = `${process.env.NEXT_PUBLIC_IMAGE_SERVER_URI}/shows/${show.slug}/${show.slug}`;
    const defaultImage: string = `${baseUrl}_${imageSizes[0].w}.jpg`;

    const w2HRatio: number = imageSizes[0]['w'] / imageSizes[0]['h'];

    const needsPadding: boolean = w2HRatio < 16 / 9 ? true : false;

    return{ baseUrl, defaultImage, imageSizes, w2HRatio, needsPadding};
};
    
