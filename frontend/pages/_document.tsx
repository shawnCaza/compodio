import { Html, Head, Main, NextScript } from 'next/document'
import { favouritesStorageKey } from '../stores/favouritesStore'

// Reserve the saved-shows row on the initial paint, before React hydrates.
const reserveFavouritesRow = `
  try {
    var saved = JSON.parse(localStorage.getItem(${JSON.stringify(favouritesStorageKey)}));
    if (Array.isArray(saved?.showIds) && saved.showIds.length) {
      document.documentElement.setAttribute('data-saved-shows', '');
    }
  } catch {}
`;

export default function Document() {
  return (
    <Html lang="en">
      <Head>
        <link rel="icon" href="/favicon.ico?v=2" />
        <script dangerouslySetInnerHTML={{ __html: reserveFavouritesRow }} />
      </Head>
      <body>
        <Main />
        <NextScript />
      </body>
    </Html>
  )
}
