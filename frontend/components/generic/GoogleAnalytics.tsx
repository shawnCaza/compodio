import React from 'react';
import Script from 'next/script';
import { gaMeasurementId } from '../../functions/googleAnalytics';

const GoogleAnalytics = () => {
  if (!gaMeasurementId) return null;

  return (
    <>
      <Script id="google-analytics">
        {`
          window.dataLayer = window.dataLayer || [];
          function gtag(){window.dataLayer.push(arguments);}
          gtag('js', new Date());
          gtag('config', ${JSON.stringify(gaMeasurementId)});
        `}
      </Script>
      <Script src={`https://www.googletagmanager.com/gtag/js?id=${gaMeasurementId}`} />
    </>
  );
};

export default GoogleAnalytics;
